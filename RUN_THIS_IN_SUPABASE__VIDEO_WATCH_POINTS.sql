-- Video watch credit + points for the immersive "ريلز صدى" feed.
--
-- Why this exists: the catalogue has verified public YouTube videos that do
-- not have a Sada audio episode row. Before this migration they could be
-- watched/listened to, but those minutes never counted toward progress. The
-- browser is still not allowed to award XP: it reports measured playback
-- seconds, and PostgreSQL validates elapsed wall-clock time, stores the event
-- idempotently and pays 1 XP for every full minute.
--
-- Rules (shown to the user in the UI):
--   * 1 point per full minute of real video playback.
--   * Seeking, repeating a clip, a hidden tab or a forged burst cannot mint
--     time: the server compares the claimed seconds with the elapsed time
--     since the previous accepted batch.
--   * Video minutes are NOT added to audio listening seconds, episode counts
--     or episode completion. They are a separate ledger with their own source.
--
-- The tables are write-only from the trusted RPC (SECURITY DEFINER). The
-- browser may read only its own totals and per-video history.

-- The provenance ledger only knew audio/gamification sources. Video minutes are
-- their own source, so the allowed values are widened before the RPC writes a
-- 'video_watch' row. Without this the credit transaction would abort.
alter table public.xp_ledger
  drop constraint if exists xp_ledger_source_type_check;
alter table public.xp_ledger
  add constraint xp_ledger_source_type_check check (source_type in (
    'mission', 'learning_step', 'wheel', 'listening_hour',
    'admin_adjustment', 'legacy_balance', 'other', 'video_watch'
  ));

create table if not exists public.video_watch_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  event_key text not null,
  video_key text not null,
  seconds integer not null check (seconds between 1 and 60),
  created_at timestamptz not null default now(),
  unique (user_id, event_key)
);

create table if not exists public.video_watch_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  seconds_remainder integer not null default 0
    check (seconds_remainder between 0 and 59),
  credited_minutes integer not null default 0 check (credited_minutes >= 0),
  total_seconds bigint not null default 0 check (total_seconds >= 0),
  -- Wall clock of the last accepted batch. Used to reject bursts that claim
  -- more seconds than the time the server has actually seen pass.
  last_credit_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists public.video_watch_history (
  user_id uuid not null references auth.users(id) on delete cascade,
  video_key text not null,
  title text,
  channel_slug text,
  watched_seconds integer not null default 0,
  duration_seconds integer,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, video_key)
);

alter table public.video_watch_events enable row level security;
alter table public.video_watch_state enable row level security;
alter table public.video_watch_history enable row level security;

drop policy if exists "Users read own video watch state" on public.video_watch_state;
create policy "Users read own video watch state"
  on public.video_watch_state for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Users read own video watch history" on public.video_watch_history;
create policy "Users read own video watch history"
  on public.video_watch_history for select
  to authenticated
  using (auth.uid() = user_id);

-- No browser role may write these tables or the raw event ledger.
revoke all on table public.video_watch_events from public, anon, authenticated;
revoke all on table public.video_watch_state from public, anon, authenticated;
revoke all on table public.video_watch_history from public, anon, authenticated;

grant select on table public.video_watch_state, public.video_watch_history to authenticated;

create or replace function public.record_video_watch(
  p_video_key text,
  p_channel_slug text default null,
  p_title text default null,
  p_seconds integer default 0,
  p_duration integer default 0,
  p_event_key text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_now timestamptz := clock_timestamp();
  v_video text := left(btrim(coalesce(p_video_key, '')), 32);
  v_slug text := left(btrim(coalesce(p_channel_slug, '')), 80);
  v_title text := left(btrim(coalesce(p_title, '')), 240);
  v_key text := nullif(left(btrim(coalesce(p_event_key, '')), 120), '');
  v_seconds integer := greatest(0, least(coalesce(p_seconds, 0), 60));
  v_duration integer := greatest(0, least(coalesce(p_duration, 0), 21600));
  v_remainder integer;
  v_credited integer;
  v_total_before bigint;
  v_last timestamptz;
  v_created integer := 0;
  v_elapsed integer;
  v_accumulated integer;
  v_minutes integer;
  v_total_after bigint;
  v_xp jsonb;
  v_awarded integer := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if v_video !~ '^[A-Za-z0-9_-]{6,15}$' then
    raise exception 'Invalid video key' using errcode = '22023';
  end if;

  -- One state row per user, created on the first played second. The row lock
  -- serializes concurrent tabs so the elapsed check cannot be raced.
  insert into public.video_watch_state (user_id)
  values (v_user)
  on conflict (user_id) do nothing;
  get diagnostics v_created = row_count;

  select seconds_remainder, credited_minutes, total_seconds, last_credit_at
  into v_remainder, v_credited, v_total_before, v_last
  from public.video_watch_state
  where user_id = v_user
  for update;

  -- Retries reuse the same key. The first response may have been lost after
  -- the server already credited; report a duplicate instead of paying twice.
  if v_key is not null and exists (
    select 1 from public.video_watch_events
    where user_id = v_user and event_key = v_key
  ) then
    return jsonb_build_object(
      'success', true,
      'creditedSeconds', 0,
      'xpAwarded', 0,
      'totalMinutes', v_credited,
      'totalSeconds', v_total_before,
      'duplicate', true
    );
  end if;

  if v_seconds <= 0 then
    return jsonb_build_object(
      'success', true,
      'creditedSeconds', 0,
      'xpAwarded', 0,
      'totalMinutes', v_credited,
      'totalSeconds', v_total_before,
      'duplicate', false
    );
  end if;

  -- A hidden tab, a seek or a forged burst cannot claim more seconds than the
  -- wall clock since the previous accepted batch (with a small network grace).
  -- This is per user, not per video, so switching videos cannot reset it.
  if v_created = 0 and v_last is not null then
    v_elapsed := greatest(0, floor(extract(epoch from (v_now - v_last)))::integer);
    -- Two seconds of grace absorb request/rounding jitter; anything beyond that
    -- is time the server did not see pass, so it is not paid.
    if v_elapsed + 2 < v_seconds then
      raise exception 'Video credit rejected: elapsed time on server is too short'
        using errcode = 'P0001';
    end if;
  end if;

  if v_key is not null then
    insert into public.video_watch_events (user_id, event_key, video_key, seconds)
    values (v_user, v_key, v_video, v_seconds)
    on conflict (user_id, event_key) do nothing;
  end if;

  v_accumulated := coalesce(v_remainder, 0) + v_seconds;
  v_minutes := floor(v_accumulated::numeric / 60.0)::integer;
  v_total_after := coalesce(v_total_before, 0) + v_seconds;

  update public.video_watch_state
  set seconds_remainder = v_accumulated % 60,
      credited_minutes = credited_minutes + v_minutes,
      total_seconds = v_total_after,
      last_credit_at = v_now,
      updated_at = v_now
  where user_id = v_user;

  if v_minutes > 0 then
    v_awarded := v_minutes;
    v_xp := public.award_xp_trusted(
      v_user,
      v_minutes,
      'video_watch',
      null,
      null,
      'نقاط مشاهدة الفيديو',
      format('%s دقيقة فيديو · نقطة لكل دقيقة مشاهدة', v_credited + v_minutes),
      'video-minute:' || v_user::text || ':' || (v_credited + v_minutes)::text
    );
  end if;

  insert into public.video_watch_history (
    user_id, video_key, title, channel_slug, watched_seconds, duration_seconds, updated_at
  )
  values (
    v_user, v_video, nullif(v_title, ''), nullif(v_slug, ''),
    v_seconds, nullif(v_duration, 0), v_now
  )
  on conflict (user_id, video_key) do update
    set watched_seconds = public.video_watch_history.watched_seconds + excluded.watched_seconds,
        title = coalesce(excluded.title, public.video_watch_history.title),
        channel_slug = coalesce(excluded.channel_slug, public.video_watch_history.channel_slug),
        duration_seconds = coalesce(excluded.duration_seconds, public.video_watch_history.duration_seconds),
        updated_at = v_now;

  if v_duration > 0 then
    update public.video_watch_history
    set completed = watched_seconds >= greatest(60, floor(v_duration * 0.9)::integer)
    where user_id = v_user and video_key = v_video;
  end if;

  return jsonb_build_object(
    'success', true,
    'creditedSeconds', v_seconds,
    'xpAwarded', v_awarded,
    'totalMinutes', v_credited + v_minutes,
    'totalSeconds', v_total_after,
    'xp', case when v_xp is null then null else (v_xp->>'xp')::integer end,
    'level', case when v_xp is null then null else (v_xp->>'level')::integer end,
    'duplicate', false
  );
end;
$fn$;

revoke all on function public.record_video_watch(text, text, text, integer, integer, text)
  from public, anon;
grant execute on function public.record_video_watch(text, text, text, integer, integer, text)
  to authenticated;

-- One read for the feed header: totals plus the recently watched videos the
-- user already started, so the UI can mark them.
create or replace function public.get_my_video_watch(p_limit integer default 60)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_limit integer := greatest(1, least(coalesce(p_limit, 60), 200));
  v_minutes integer := 0;
  v_seconds bigint := 0;
  v_history jsonb := '[]'::jsonb;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select credited_minutes, total_seconds
  into v_minutes, v_seconds
  from public.video_watch_state
  where user_id = v_user;
  v_minutes := coalesce(v_minutes, 0);
  v_seconds := coalesce(v_seconds, 0);

  select coalesce(jsonb_agg(item order by item->>'updatedAt' desc), '[]'::jsonb)
  into v_history
  from (
    select jsonb_build_object(
      'videoKey', h.video_key,
      'watchedSeconds', h.watched_seconds,
      'completed', h.completed,
      'updatedAt', h.updated_at
    ) as item
    from public.video_watch_history h
    where h.user_id = v_user
    order by h.updated_at desc
    limit v_limit
  ) recent;

  return jsonb_build_object(
    'success', true,
    'totalMinutes', v_minutes,
    'totalSeconds', v_seconds,
    'history', v_history
  );
end;
$fn$;

revoke all on function public.get_my_video_watch(integer) from public, anon;
grant execute on function public.get_my_video_watch(integer) to authenticated;

-- ---------------------------------------------------------------------------
-- Also keep the landing/hosts count aligned with curated video-only presenters
-- (The Immigrant + Abdulhamid Al-Muhajir). Safe to run more than once.
-- ---------------------------------------------------------------------------
create or replace function public.visible_host_count()
returns integer
language sql
stable
security definer
set search_path to 'public'
as $function$
  with catalog_slugs as (
    select value->>'slug' as slug
    from jsonb_array_elements(public.host_catalog()) as value
    where value->>'slug' is not null
  ), curated(slug) as (
    values
      ('ahmed-arabi'),
      ('basel-mounes'),
      ('ibrahim-hegazy'),
      ('hesham-esmat'),
      ('the-immigrant'),
      ('abdulhamid-almuhajir')
  ), all_slugs as (
    select slug from catalog_slugs
    union
    select slug from curated
  )
  select count(*)::integer from all_slugs;
$function$;

grant execute on function public.visible_host_count() to anon, authenticated;
