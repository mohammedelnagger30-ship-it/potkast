-- Browser listening precision hardening.
--
-- 1. A hidden mobile tab can advance the audio clock without firing
--    `timeupdate`. The player now samples at visibility boundaries and sends
--    the accumulated seconds in one call. The old server cap of 15 seconds per
--    call and 65 seconds per 60-second window rejected that honest catch-up.
--    Credit is now bounded by the server's own elapsed clock (plus a small
--    per-window tolerance), so a 5-minute hidden session can be credited in one
--    call while a forged 86400-second claim is still rejected.
--
-- 2. An ambiguous network timeout used to return `duplicate` before persisting
--    the final playback position/completion. History is now written first; the
--    duplicate response also reports the already credited seconds.
--
-- 3. `get_my_progress` now returns credited seconds per category from the
--    listening ledger, so the UI stops deriving "listening time" from furthest
--    playback position.
--
-- Safe to re-run: only CREATE OR REPLACE plus fixed grants.

begin;

create or replace function public.record_listening_progress(
  p_episode_id uuid,
  p_position_seconds integer,
  p_listened_seconds integer,
  p_completed boolean default false,
  p_event_key text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_position int := greatest(coalesce(p_position_seconds, 0), 0);
  v_seconds int := greatest(coalesce(p_listened_seconds, 0), 0);
  v_done boolean := coalesce(p_completed, false);
  v_key text := nullif(btrim(coalesce(p_event_key, '')), '');
  v_now timestamptz := clock_timestamp();
  v_last timestamptz;
  v_window_start timestamptz;
  v_window_seconds int;
  v_elapsed numeric;
  v_allowance int := 15;
  v_credit int := 0;
  v_rows int := 0;
  v_event_seconds int := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if not exists (select 1 from public.episodes where id = p_episode_id) then
    return jsonb_build_object('success', false, 'reason', 'unknown episode');
  end if;

  insert into public.listening_credit_state (user_id, episode_id)
  values (v_user, p_episode_id)
  on conflict (user_id, episode_id) do nothing;

  select last_credit_at, window_started_at, window_seconds
  into v_last, v_window_start, v_window_seconds
  from public.listening_credit_state
  where user_id = v_user and episode_id = p_episode_id
  for update;

  -- The legacy delta trigger must skip this write: exact seconds are credited
  -- explicitly below. This must happen before the history upsert below.
  perform set_config('app.listening_rpc', 'on', true);

  -- Persist resume/completion state BEFORE the idempotency check. A duplicate
  -- retry after a lost response must still carry the newest position and flag.
  insert into public.listening_history (user_id, episode_id, progress_seconds, completed, updated_at)
  values (v_user, p_episode_id, v_position, v_done, now())
  on conflict (user_id, episode_id) do update
    set progress_seconds = greatest(public.listening_history.progress_seconds, excluded.progress_seconds),
        completed = public.listening_history.completed or excluded.completed,
        updated_at = now();

  if v_seconds > 0 then
    if v_last is null then
      -- First-ever save has no elapsed reference; keep the old conservative cap.
      v_seconds := least(v_seconds, 15);
      v_window_start := coalesce(v_window_start, v_now);
      v_allowance := 15;
    else
      -- A hidden tab can legitimately report many seconds after a long gap.
      -- The server clock, not the device clock, is the authority.
      v_elapsed := extract(epoch from v_now - v_last);
      v_seconds := least(v_seconds, floor(v_elapsed)::int + 1);
      if v_window_start is null or v_now - v_window_start > interval '60 seconds' then
        v_window_start := v_last;
        v_window_seconds := 0;
      end if;
      v_allowance := floor(extract(epoch from v_now - v_window_start))::int + 2;
      v_seconds := greatest(v_seconds, 0);
    end if;

    if v_seconds > 0 and v_window_seconds + v_seconds > v_allowance then
      raise exception 'Listening credit rate limit reached' using errcode = 'P0001';
    end if;
  end if;

  if v_key is not null then
    insert into public.listening_credit_events (user_id, event_key, episode_id, seconds)
    values (v_user, v_key, p_episode_id, v_seconds)
    on conflict (user_id, event_key) do nothing;
    get diagnostics v_rows = row_count;
    if v_rows = 0 then
      select coalesce(seconds, 0) into v_event_seconds
      from public.listening_credit_events
      where user_id = v_user and event_key = v_key;
      return jsonb_build_object(
        'success', true,
        'creditedSeconds', 0,
        'alreadyCreditedSeconds', v_event_seconds,
        'duplicate', true
      );
    end if;
  end if;

  if v_seconds > 0 then
    v_credit := v_seconds;

    insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
    select v_user, p_episode_id, v_credit, p.category_id, false
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id;

    insert into public.user_stats (user_id, total_listening_seconds, updated_at)
    values (v_user, v_credit, now())
    on conflict (user_id) do update
      set total_listening_seconds = greatest(coalesce(public.user_stats.total_listening_seconds, 0), 0) + v_credit,
          updated_at = now();

    update public.listening_credit_state
    set last_credit_at = v_now,
        window_started_at = v_window_start,
        window_seconds = v_window_seconds + v_credit,
        total_credited = total_credited + v_credit
    where user_id = v_user and episode_id = p_episode_id;

    -- Minute rollup with the whole remainder computed in memory first, so a
    -- 55 + 30 save cannot violate CHECK (remainder < 60).
    insert into public.listening_minute_remainder (user_id, category_id, remainder)
    select v_user, p.category_id, 0
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id
      and p.category_id is not null
    on conflict (user_id, category_id) do nothing;

    declare
      v_category uuid;
      v_remainder int;
      v_total int;
      v_minutes int;
    begin
      select p.category_id into v_category
      from public.episodes e
      join public.podcasts p on p.id = e.podcast_id
      where e.id = p_episode_id;

      if v_category is not null then
        insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
        values (v_user, v_category, 0, 0, 0)
        on conflict (user_id, category_id) do nothing;

        select remainder into v_remainder
        from public.listening_minute_remainder
        where user_id = v_user and category_id = v_category
        for update;

        v_total := coalesce(v_remainder, 0) + v_credit;
        v_minutes := floor(v_total::numeric / 60.0)::int;

        update public.listening_minute_remainder
        set remainder = v_total % 60
        where user_id = v_user and category_id = v_category;

        if v_minutes > 0 then
          update public.category_progress
          set minutes_listened = coalesce(minutes_listened, 0) + v_minutes,
              updated_at = now()
          where user_id = v_user and category_id = v_category;
        end if;
      end if;
    end;
  else
    -- Position-only and completion-only saves still move the server clock, so a
    -- replay cannot immediately claim a large elapsed window. This also gives
    -- the first real credit an elapsed reference instead of the conservative
    -- first-save cap.
    update public.listening_credit_state
    set last_credit_at = v_now
    where user_id = v_user and episode_id = p_episode_id;
  end if;

  return jsonb_build_object('success', true, 'creditedSeconds', v_credit);
end;
$fn$;

revoke all on function public.record_listening_progress(uuid, integer, integer, boolean, text) from public, anon;
grant execute on function public.record_listening_progress(uuid, integer, integer, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- get_my_progress: add credited seconds per category.
-- ---------------------------------------------------------------------------
create or replace function public.get_my_progress(p_days integer default 84)
returns jsonb language plpgsql stable security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_tz text := 'UTC';
  v_today date;
  v_start timestamptz;
  v_days int := greatest(least(coalesce(p_days, 84), 365), 1);
  v_history jsonb;
  v_missions jsonb;
  v_daily jsonb;
  v_category_seconds jsonb;
  v_categories jsonb;
  v_stats jsonb;
  v_activity jsonb;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select coalesce(nullif(btrim(timezone), ''), 'UTC')
  into v_tz
  from public.notification_settings
  where user_id = v_user;
  if not exists (select 1 from pg_timezone_names where name = v_tz) then
    v_tz := 'UTC';
  end if;

  v_today := (now() at time zone v_tz)::date;
  v_start := ((v_today - (v_days - 1))::timestamp at time zone v_tz);

  select coalesce(jsonb_agg(item order by item->>'updated_at' desc), '[]'::jsonb)
  into v_history
  from (
    select jsonb_build_object(
      'episode_id', lh.episode_id,
      'progress_seconds', coalesce(lh.progress_seconds, 0),
      'completed', coalesce(lh.completed, false),
      'updated_at', lh.updated_at,
      'episode', case when e.id is null then null else jsonb_build_object(
        'id', e.id,
        'title', e.title,
        'duration_seconds', coalesce(e.duration_seconds, 0),
        'podcast', case when p.id is null then null else jsonb_build_object(
          'id', p.id,
          'title', p.title,
          'category_id', p.category_id,
          'host', case when h.id is null then null else jsonb_build_object(
            'id', h.id, 'name_ar', h.name_ar, 'slug', h.slug
          ) end,
          'category', case when c.id is null then null else jsonb_build_object(
            'id', c.id, 'name_ar', c.name_ar, 'color', c.color, 'icon', c.icon
          ) end
        ) end
      ) end
    ) as item
    from public.listening_history lh
    left join public.episodes e on e.id = lh.episode_id
    left join public.podcasts p on p.id = e.podcast_id
    left join public.hosts h on h.id = p.host_id
    left join public.categories c on c.id = p.category_id
    where lh.user_id = v_user
  ) h;

  select coalesce(jsonb_agg(item order by item->>'completed_at' desc), '[]'::jsonb)
  into v_missions
  from (
    select jsonb_build_object(
      'id', um.id,
      'completed_at', um.completed_at,
      'assigned_date', um.assigned_date,
      'status', um.status,
      'mission', case when m.id is null then null else jsonb_build_object(
        'id', m.id, 'title', m.title, 'xp_reward', coalesce(m.xp_reward, 0),
        'category_id', m.category_id,
        'category', case when c.id is null then null else jsonb_build_object(
          'id', c.id, 'name_ar', c.name_ar, 'color', c.color, 'icon', c.icon
        ) end
      ) end
    ) as item
    from public.user_missions um
    left join public.missions m on m.id = um.mission_id
    left join public.categories c on c.id = m.category_id
    where um.user_id = v_user and um.status = 'completed'
  ) m;

  select coalesce(jsonb_object_agg(d.day::text, d.seconds), '{}'::jsonb)
  into v_daily
  from (
    select (s.created_at at time zone v_tz)::date as day,
           sum(greatest(coalesce(s.seconds, 0), 0))::integer as seconds
    from public.listening_sessions s
    where s.user_id = v_user and s.created_at >= v_start
    group by 1
  ) d;

  -- Lifetime credited seconds by category; this is the same ledger as the
  -- global total, not furthest playback position.
  select coalesce(jsonb_object_agg(
           coalesce(c.category_id::text, 'uncategorized'), c.seconds), '{}'::jsonb)
  into v_category_seconds
  from (
    select s.category_id, sum(greatest(coalesce(s.seconds, 0), 0))::integer as seconds
    from public.listening_sessions s
    where s.user_id = v_user
    group by s.category_id
  ) c;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', c.id, 'name_ar', c.name_ar, 'icon', c.icon, 'color', c.color
  ) order by c.name_ar), '[]'::jsonb)
  into v_categories
  from public.categories c;

  select jsonb_build_object(
    'xp', coalesce(pr.xp, 0),
    'totalListeningSeconds', greatest(coalesce(st.total_listening_seconds, 0), 0),
    'missionsCompleted', greatest(coalesce(st.missions_completed, 0), 0),
    'currentStreak', greatest(coalesce(st.current_streak, 0), 0),
    'longestStreak', greatest(coalesce(st.longest_streak, 0), 0),
    'lastActiveDate', st.last_active_date
  )
  into v_stats
  from public.profiles pr
  left join public.user_stats st on st.user_id = v_user
  where pr.id = v_user;

  v_activity := public.get_user_activity_feed(v_user, 20);

  return jsonb_build_object(
    'success', true,
    'timezone', v_tz,
    'today', v_today::text,
    'stats', coalesce(v_stats, '{}'::jsonb),
    'history', v_history,
    'completedMissions', v_missions,
    'dailyListening', v_daily,
    'categoryListeningSeconds', coalesce(v_category_seconds, '{}'::jsonb),
    'categories', v_categories,
    'activity', coalesce(v_activity, '[]'::jsonb)
  );
end;
$fn$;

revoke all on function public.get_my_progress(integer) from public, anon;
grant execute on function public.get_my_progress(integer) to authenticated;

commit;
