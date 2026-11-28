-- Progress reads and client-writable counters/spins had three production bugs:
--   1. /progress selected a non-existent listening_history.id and read the
--      owner-only listening_sessions table directly, so failed reads were
--      rendered as real zeros.
--   2. XP, missions, wheel spins, listening counters and category progress were
--      writable from the client, so "real" numbers could be fabricated.
--   3. UTC day keys made streaks/missions/tips/wheel flip at the wrong time.
--
-- This migration makes one owner-only progress read and routes every rewarded
-- action through one atomic SECURITY DEFINER RPC with a user-local day.

-- ---------------------------------------------------------------------------
-- 1) Shared local day + level helpers
-- ---------------------------------------------------------------------------
create or replace function public.level_for_xp(p_xp integer)
returns integer language sql immutable
set search_path = public, pg_temp
as $$
  select least(20, greatest(1, floor(sqrt(greatest(coalesce(p_xp, 0), 0)::numeric / 50.0))::int + 1));
$$;

create or replace function public.user_local_date(p_user uuid default auth.uid())
returns date language plpgsql stable security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_tz text := 'UTC';
begin
  if p_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select coalesce(nullif(btrim(timezone), ''), 'UTC')
  into v_tz
  from public.notification_settings
  where user_id = p_user;

  if not exists (select 1 from pg_timezone_names where name = v_tz) then
    v_tz := 'UTC';
  end if;

  return (now() at time zone v_tz)::date;
end;
$fn$;

create or replace function public.sync_my_timezone(p_timezone text)
returns boolean language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_tz text := nullif(btrim(coalesce(p_timezone, '')), '');
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;
  if v_tz is null or not exists (select 1 from pg_timezone_names where name = v_tz) then
    raise exception 'Invalid timezone' using errcode = '22023';
  end if;

  insert into public.notification_settings (user_id, timezone, updated_at)
  values (v_user, v_tz, now())
  on conflict (user_id) do update
    set timezone = excluded.timezone,
        updated_at = now();

  return true;
end;
$fn$;

revoke all on function public.level_for_xp(integer) from public, anon;
grant execute on function public.level_for_xp(integer) to authenticated, service_role;
revoke all on function public.user_local_date(uuid) from public, anon;
grant execute on function public.user_local_date(uuid) to authenticated, service_role;
revoke all on function public.sync_my_timezone(text) from public, anon;
grant execute on function public.sync_my_timezone(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 2) Server-authoritative XP. Only trusted SECURITY DEFINER actions and admin
--    RPCs may award points; the browser can no longer call add_xp itself.
-- ---------------------------------------------------------------------------
create or replace function public.award_xp_trusted(
  p_user_id uuid,
  p_amount integer,
  p_source_type text default 'other',
  p_source_id uuid default null,
  p_source_ref text default null,
  p_title text default null,
  p_details text default null,
  p_event_key text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_amount int := greatest(coalesce(p_amount, 0), 0);
  v_xp int;
  v_level int;
  v_key text := nullif(btrim(coalesce(p_event_key, '')), '');
  v_ledger_id uuid;
begin

  -- Lock the profile before reserving the event so a concurrent replay waits,
  -- then sees the already-credited balance instead of paying twice.
  select greatest(coalesce(xp, 0), 0) into v_xp
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'Profile not found' using errcode = 'P0002';
  end if;

  if v_amount = 0 then
    return jsonb_build_object('success', true, 'xp', v_xp, 'level', public.level_for_xp(v_xp));
  end if;

  if v_key is not null then
    insert into public.xp_ledger (
      user_id, amount, source_type, source_id, source_ref, title, details, event_key
    )
    values (
      p_user_id, v_amount,
      coalesce(nullif(btrim(coalesce(p_source_type, '')), ''), 'other'),
      p_source_id,
      nullif(btrim(coalesce(p_source_ref, '')), ''),
      coalesce(nullif(btrim(coalesce(p_title, '')), ''), 'نقاط مكتسبة'),
      coalesce(p_details, ''),
      v_key
    )
    on conflict (event_key) do nothing
    returning id into v_ledger_id;

    if v_ledger_id is null then
      return jsonb_build_object('success', true, 'xp', v_xp, 'level', public.level_for_xp(v_xp), 'duplicate', true);
    end if;
  else
    insert into public.xp_ledger (
      user_id, amount, source_type, source_id, source_ref, title, details, event_key
    )
    values (
      p_user_id, v_amount,
      coalesce(nullif(btrim(coalesce(p_source_type, '')), ''), 'other'),
      p_source_id,
      nullif(btrim(coalesce(p_source_ref, '')), ''),
      coalesce(nullif(btrim(coalesce(p_title, '')), ''), 'نقاط مكتسبة'),
      coalesce(p_details, ''),
      'auto:' || gen_random_uuid()::text
    )
    returning id into v_ledger_id;
  end if;

  v_xp := v_xp + v_amount;
  v_level := public.level_for_xp(v_xp);

  update public.profiles
  set xp = v_xp, updated_at = now()
  where id = p_user_id;

  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, v_xp, v_level, now())
  on conflict (user_id) do update
    set total_xp = greatest(coalesce(public.user_stats.total_xp, 0), excluded.total_xp),
        level = greatest(coalesce(public.user_stats.level, 1), excluded.level),
        updated_at = now();

  return jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
end;
$fn$;

create or replace function public.add_xp(
  p_user_id uuid,
  p_amount integer,
  p_source_type text default 'other',
  p_source_id uuid default null,
  p_source_ref text default null,
  p_title text default null,
  p_details text default null,
  p_event_key text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
begin
  if coalesce(auth.jwt() ->> 'role', '') <> 'service_role'
     and coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'XP can only be awarded by a trusted server action' using errcode = '42501';
  end if;

  return public.award_xp_trusted(
    p_user_id, p_amount, p_source_type, p_source_id, p_source_ref,
    p_title, p_details, p_event_key
  );
end;
$fn$;

revoke all on function public.award_xp_trusted(uuid, integer, text, uuid, text, text, text, text) from public, anon, authenticated;
grant execute on function public.award_xp_trusted(uuid, integer, text, uuid, text, text, text, text) to service_role;
revoke all on function public.add_xp(uuid, integer, text, uuid, text, text, text, text) from public, anon, authenticated;
grant execute on function public.add_xp(uuid, integer, text, uuid, text, text, text, text) to service_role;

-- The listening-hour trigger runs inside record_listening_progress() for an
-- authenticated caller, so add_xp()'s admin/service gate would reject it. It
-- is a trusted trigger owned by postgres: call the trusted award primitive
-- directly, with its session id as the idempotency key.
create or replace function public.listening_sessions_hour_xp()
returns trigger language plpgsql security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_user uuid := new.user_id;
  v_remainder integer;
  v_accumulated integer;
  v_hours integer;
begin
  if coalesce(new.is_legacy, false) or coalesce(new.seconds, 0) <= 0 then
    return new;
  end if;

  insert into public.listening_xp_state (user_id, credited_hours, seconds_remainder, updated_at)
  values (v_user, 0, 0, now())
  on conflict (user_id) do nothing;

  select seconds_remainder into v_remainder
  from public.listening_xp_state
  where user_id = v_user
  for update;

  v_accumulated := v_remainder + new.seconds;
  v_hours := floor(v_accumulated::numeric / 3600.0)::int;

  update public.listening_xp_state
  set seconds_remainder = v_accumulated % 3600,
      credited_hours = credited_hours + v_hours,
      updated_at = now()
  where user_id = v_user;

  if v_hours > 0 then
    perform public.award_xp_trusted(
      v_user,
      50 * v_hours,
      'listening_hour',
      null,
      new.id::text,
      'نقاط الاستماع',
      format('%s ساعة استماع كاملة · 50 نقطة لكل ساعة', v_hours),
      'listening:' || v_user::text || ':' || new.id::text
    );
  end if;

  return new;
end;
$$;

revoke all on function public.listening_sessions_hour_xp() from public, anon;
grant execute on function public.listening_sessions_hour_xp() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3) One read for /progress. It never exposes the ledger table to the client
--    and returns all sections together, so a failed RPC cannot become zeros.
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
    'categories', v_categories,
    'activity', coalesce(v_activity, '[]'::jsonb)
  );
end;
$fn$;

revoke all on function public.get_my_progress(integer) from public, anon;
grant execute on function public.get_my_progress(integer) to authenticated;

-- ---------------------------------------------------------------------------
-- 4) Mission assignment, wheel and learning steps: server picks the reward and
--    the client cannot write user_missions/wheel_spins/category_progress.
-- ---------------------------------------------------------------------------
create or replace function public.assign_my_daily_missions()
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_day date;
  v_level text;
  v_interests text[] := '{}'::text[];
  v_mission uuid;
  v_count int := 0;
  v_rows int := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  v_day := public.user_local_date(v_user);
  select coalesce(interests, '{}'::text[]) into v_interests from public.profiles where id = v_user;

  foreach v_level in array array['easy', 'medium', 'hard'] loop
    if not exists (
      select 1
      from public.user_missions um
      join public.missions m on m.id = um.mission_id
      where um.user_id = v_user
        and um.assigned_date = v_day
        and m.type = 'daily'
        and m.difficulty = v_level
    ) then
      select m.id into v_mission
      from public.missions m
      left join public.categories c on c.id = m.category_id
      where m.type = 'daily'
        and m.difficulty = v_level
        and not exists (
          select 1 from public.user_missions um
          where um.user_id = v_user
            and um.assigned_date = v_day
            and um.mission_id = m.id
        )
      order by
        coalesce((
          select bool_or(
            case lower(x.val)
              when 'spiritual' then 'روحاني / ديني'
              when 'science' then 'العلوم'
              when 'culture' then 'ثقافة وأدب'
              when 'health' then 'الصحة واللياقة'
              when 'career' then 'المسيرة المهنية'
              when 'finance' then 'المال والاستثمار'
              when 'relationships' then 'العلاقات والأسرة'
              when 'mental' then 'الصحة النفسية'
              when 'leadership' then 'القيادة'
              when 'technology' then 'التقنية'
              else null
            end = c.name_ar
          )
          from unnest(v_interests) as x(val)
        ), false) desc,
        random()
      limit 1;

      if v_mission is not null then
        insert into public.user_missions (user_id, mission_id, status, assigned_date)
        values (v_user, v_mission, 'pending', v_day)
        on conflict (user_id, mission_id, assigned_date) do nothing;
        get diagnostics v_rows = row_count;
        if v_rows > 0 then v_count := v_count + 1; end if;
        v_mission := null;
      end if;
    end if;
  end loop;

  return jsonb_build_object(
    'success', true,
    'assigned', v_count,
    'missions', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', um.id,
        'user_id', um.user_id,
        'mission_id', um.mission_id,
        'status', um.status,
        'assigned_date', um.assigned_date,
        'created_at', um.created_at
      ) order by um.created_at)
      from public.user_missions um
      where um.user_id = v_user and um.assigned_date = v_day
    ), '[]'::jsonb)
  );
end;
$fn$;

create or replace function public.spin_daily_wheel(p_reward_type text, p_reward_amount integer)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_day date;
  v_type text := lower(btrim(coalesce(p_reward_type, '')));
  v_amount int := greatest(coalesce(p_reward_amount, 0), 0);
  v_detail text := '';
  v_spin public.wheel_spins;
  v_existing jsonb;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;
  if v_type not in ('xp', 'tip', 'mission', 'shield') then
    raise exception 'Invalid wheel reward' using errcode = '22023';
  end if;
  if (v_type = 'xp' and v_amount not in (25, 50, 75, 100, 200))
     or (v_type <> 'xp' and v_amount <> 0) then
    raise exception 'Invalid wheel reward amount' using errcode = '22023';
  end if;

  v_day := public.user_local_date(v_user);

  select to_jsonb(w) into v_existing
  from public.wheel_spins w
  where w.user_id = v_user and w.spin_date = v_day
  limit 1;
  if v_existing is not null then
    return jsonb_build_object('success', false, 'reason', 'already_spun', 'spin', v_existing);
  end if;

  if v_type = 'tip' then
    select t.text_ar || case when nullif(btrim(t.author_or_source), '') is null then '' else ' — ' || t.author_or_source end
    into v_detail
    from public.tips t
    order by random()
    limit 1;
    v_detail := coalesce(v_detail, '');
  elsif v_type = 'mission' then
    select m.title into v_detail
    from public.missions m
    where m.type = 'daily'
      and not exists (
        select 1 from public.user_missions um
        where um.user_id = v_user and um.assigned_date = v_day and um.mission_id = m.id
      )
    order by random()
    limit 1;

    if v_detail is not null then
      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      select v_user, m.id, 'pending', v_day
      from public.missions m
      where m.title = v_detail and m.type = 'daily'
      limit 1
      on conflict (user_id, mission_id, assigned_date) do nothing;
    end if;
    v_detail := coalesce(v_detail, '');
  end if;

  insert into public.wheel_spins (user_id, spin_date, reward_type, reward_amount, reward_detail)
  values (v_user, v_day, v_type, v_amount, v_detail)
  returning * into v_spin;

  if v_type = 'xp' and v_amount > 0 then
    perform public.award_xp_trusted(
      v_user, v_amount, 'wheel', v_spin.id, v_spin.id::text,
      'عجلة الجوائز اليومية', v_spin.reward_detail,
      'wheel:' || v_user::text || ':' || v_spin.id::text
    );
  end if;

  return jsonb_build_object('success', true, 'spin', to_jsonb(v_spin));
end;
$fn$;

create or replace function public.complete_learning_step(p_step_id uuid, p_completed boolean)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_step public.learning_path_steps;
  v_rows int := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select * into v_step from public.learning_path_steps where id = p_step_id;
  if not found then
    raise exception 'الخطوة غير موجودة' using errcode = 'P0002';
  end if;

  if coalesce(p_completed, false) then
    insert into public.user_path_step_progress (user_id, step_id, completed_at)
    values (v_user, p_step_id, now())
    on conflict (user_id, step_id) do nothing;
    get diagnostics v_rows = row_count;

    if v_rows > 0 and coalesce(v_step.xp_reward, 0) > 0 then
      perform public.award_xp_trusted(
        v_user, v_step.xp_reward, 'learning_step', p_step_id, p_step_id::text,
        coalesce(v_step.title, 'خطوة تعليمية'), 'إكمال خطوة في مسار تعلّمي',
        'learning_step:' || v_user::text || ':' || p_step_id::text
      );
    end if;
  else
    delete from public.user_path_step_progress
    where user_id = v_user and step_id = p_step_id;
  end if;

  return jsonb_build_object('success', true, 'completed', coalesce(p_completed, false));
end;
$fn$;

revoke all on function public.assign_my_daily_missions() from public, anon;
grant execute on function public.assign_my_daily_missions() to authenticated;
revoke all on function public.spin_daily_wheel(text, integer) from public, anon;
grant execute on function public.spin_daily_wheel(text, integer) to authenticated;
revoke all on function public.complete_learning_step(uuid, boolean) from public, anon;
grant execute on function public.complete_learning_step(uuid, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- 5) Hardened listening credit. The client reports measured playback seconds,
--    but the server caps the delta, rate-limits it against its own clock and
--    deduplicates retries with an event key.
-- ---------------------------------------------------------------------------
create table if not exists public.listening_credit_state (
  user_id uuid not null references auth.users(id) on delete cascade,
  episode_id uuid not null references public.episodes(id) on delete cascade,
  last_credit_at timestamptz not null default now(),
  window_started_at timestamptz not null default now(),
  window_seconds integer not null default 0,
  total_credited integer not null default 0,
  primary key (user_id, episode_id)
);

create table if not exists public.listening_credit_events (
  user_id uuid not null references auth.users(id) on delete cascade,
  event_key text not null,
  episode_id uuid references public.episodes(id) on delete set null,
  seconds integer not null check (seconds >= 0),
  created_at timestamptz not null default now(),
  primary key (user_id, event_key)
);

alter table public.listening_credit_state enable row level security;
alter table public.listening_credit_events enable row level security;
revoke all on public.listening_credit_state from anon, authenticated;
revoke all on public.listening_credit_events from anon, authenticated;
grant select on public.listening_credit_state to service_role;
grant select on public.listening_credit_events to service_role;

drop function if exists public.record_listening_progress(uuid, integer, integer, boolean);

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
  v_category uuid;
  v_last timestamptz;
  v_window_start timestamptz;
  v_window_seconds int;
  v_elapsed numeric;
  v_now timestamptz := clock_timestamp();
  v_credit int := 0;
  v_rows int := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if not exists (select 1 from public.episodes where id = p_episode_id) then
    return jsonb_build_object('success', false, 'reason', 'unknown episode');
  end if;

  -- The player saves once per second. No honest client can report more than
  -- this much in one call; a forged 86400-second credit is rejected here.
  v_seconds := least(v_seconds, 15);

  insert into public.listening_credit_state (user_id, episode_id)
  values (v_user, p_episode_id)
  on conflict (user_id, episode_id) do nothing;

  select last_credit_at, window_started_at, window_seconds
  into v_last, v_window_start, v_window_seconds
  from public.listening_credit_state
  where user_id = v_user and episode_id = p_episode_id
  for update;

  if v_last is not null and v_seconds > 0 then
    v_elapsed := extract(epoch from v_now - v_last);
    if v_elapsed + 3 < v_seconds then
      raise exception 'Listening credit rejected: elapsed time on server is too short' using errcode = 'P0001';
    end if;
  end if;

  if v_window_start is null or v_now - v_window_start > interval '60 seconds' then
    v_window_start := v_now;
    v_window_seconds := 0;
  end if;
  if v_window_seconds + v_seconds > 65 then
    raise exception 'Listening credit rate limit reached' using errcode = 'P0001';
  end if;

  if v_key is not null then
    insert into public.listening_credit_events (user_id, event_key, episode_id, seconds)
    values (v_user, v_key, p_episode_id, v_seconds)
    on conflict (user_id, event_key) do nothing;
    get diagnostics v_rows = row_count;
    if v_rows = 0 then
      return jsonb_build_object(
        'success', true, 'creditedSeconds', 0, 'duplicate', true
      );
    end if;
  end if;

  -- The legacy delta trigger must skip this write: the exact seconds are
  -- credited explicitly below.
  perform set_config('app.listening_rpc', 'on', true);

  insert into public.listening_history (user_id, episode_id, progress_seconds, completed, updated_at)
  values (v_user, p_episode_id, v_position, v_done, now())
  on conflict (user_id, episode_id) do update
    set progress_seconds = greatest(public.listening_history.progress_seconds, excluded.progress_seconds),
        completed = public.listening_history.completed or excluded.completed,
        updated_at = now();

  if v_seconds > 0 then
    v_credit := v_seconds;

    select p.category_id into v_category
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id;

    insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
    values (v_user, p_episode_id, v_credit, v_category, false);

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

    if v_category is not null then
      insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
      values (v_user, v_category, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      insert into public.listening_minute_remainder (user_id, category_id, remainder)
      values (v_user, v_category, 0)
      on conflict (user_id, category_id) do nothing;

      declare
        v_remainder int;
        v_total int;
        v_minutes int;
      begin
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
      end;
    end if;
  elsif v_key is not null then
    -- Completion-only saves still need to advance the server clock so a replay
    -- cannot immediately claim a large elapsed window.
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
-- 6) Least privilege. RLS alone is not enough: remove DML grants from the
--    browser role so no bypass can mint credit, XP, missions or notifications.
-- ---------------------------------------------------------------------------
revoke insert, update, delete on public.listening_history from authenticated;
revoke insert, update, delete on public.listening_sessions from authenticated;
revoke insert, update, delete on public.user_stats from authenticated;
revoke insert, update, delete on public.category_progress from authenticated;
revoke insert, update, delete on public.user_missions from authenticated;
revoke insert, update, delete on public.wheel_spins from authenticated;
revoke insert, update, delete on public.user_path_step_progress from authenticated;
revoke insert on public.notifications from authenticated;
revoke update on public.notifications from authenticated;
-- A user may dismiss their own notifications; RLS still scopes the row. They
-- cannot insert or rewrite titles/bodies, only mark read and delete.
grant update (read), delete on table public.notifications to authenticated;
grant select on table public.listening_history, public.user_stats, public.category_progress,
  public.user_missions, public.wheel_spins, public.user_path_step_progress to authenticated;
