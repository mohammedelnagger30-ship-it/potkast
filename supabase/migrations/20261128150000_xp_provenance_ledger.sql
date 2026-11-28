-- XP provenance ledger: every point must say where it came from.
--
-- Safe to re-run. No temp tables and no DO blocks (pooled SQL-runner friendly).
--
-- What this migration adds:
--   1. public.xp_ledger: an append-only, admin-only ledger of XP awards/adjustments.
--   2. add_xp(): writes a ledger row with source metadata and is idempotent per event_key.
--   3. All award paths now use add_xp(): learning steps, daily wheel, listening hours,
--      approved missions and manual admin adjustments.
--   4. A one-time backfill from existing event tables plus a clearly labelled residual
--      row so the ledger always adds up to profiles.xp (no invented provenance).
--   5. admin_get_user_xp_report(): admin-only per-user total + full breakdown.

-- ---------------------------------------------------------------------------
-- 1) The ledger
-- ---------------------------------------------------------------------------
create table if not exists public.xp_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  amount int not null check (amount <> 0),
  source_type text not null check (source_type in (
    'mission', 'learning_step', 'wheel', 'listening_hour',
    'admin_adjustment', 'legacy_balance', 'other'
  )),
  source_id uuid,
  source_ref text,
  title text not null,
  details text not null default '',
  created_at timestamptz not null default now(),
  event_key text unique
);

create index if not exists xp_ledger_user_created_idx
  on public.xp_ledger (user_id, created_at desc, id desc);

alter table public.xp_ledger enable row level security;
revoke all on table public.xp_ledger from anon, authenticated;
grant all on table public.xp_ledger to service_role;

-- Marks users whose pre-ledger balance has already been reconciled.
create table if not exists public.xp_ledger_bootstrap (
  user_id uuid primary key references auth.users(id) on delete cascade,
  bootstrapped_at timestamptz not null default now()
);

alter table public.xp_ledger_bootstrap enable row level security;
revoke all on table public.xp_ledger_bootstrap from anon, authenticated;
grant all on table public.xp_ledger_bootstrap to service_role;

-- ---------------------------------------------------------------------------
-- 2) Atomic award with provenance
-- ---------------------------------------------------------------------------
drop function if exists public.add_xp(uuid, integer);
drop function if exists public.add_xp(uuid, integer, text, uuid, text, text, text, text);

create or replace function public.add_xp(
  p_user_id uuid,
  p_amount int,
  p_source_type text default 'other',
  p_source_id uuid default null,
  p_source_ref text default null,
  p_title text default null,
  p_details text default null,
  p_event_key text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_amount int;
  v_xp int;
  v_level int;
  v_key text;
begin
  -- A user may award their own points. Admin and service_role may award on
  -- behalf of another user (mission approval, background jobs).
  if auth.uid() is null and coalesce(auth.jwt() ->> 'role', '') <> 'service_role' then
    raise exception 'Not allowed to change this user XP' using errcode = '42501';
  end if;
  if auth.uid() is distinct from p_user_id
     and coalesce(auth.jwt() ->> 'role', '') <> 'service_role'
     and coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'Not allowed to change this user XP' using errcode = '42501';
  end if;

  v_amount := greatest(coalesce(p_amount, 0), 0);
  v_key := nullif(btrim(coalesce(p_event_key, '')), '');

  -- Lock the profile row so concurrent awards cannot pay from the same stale xp.
  select greatest(coalesce(xp, 0), 0) into v_xp
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'Profile not found' using errcode = 'P0002';
  end if;

  -- Replaying the same event (retry, double click, re-run) never pays twice.
  if v_key is not null and exists (
    select 1 from public.xp_ledger l where l.event_key = v_key
  ) then
    return jsonb_build_object(
      'success', true,
      'xp', v_xp,
      'level', least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1))
    );
  end if;

  if v_amount = 0 then
    return jsonb_build_object(
      'success', true,
      'xp', v_xp,
      'level', least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1))
    );
  end if;

  v_xp := v_xp + v_amount;
  v_level := least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1));

  update public.profiles
  set xp = v_xp, updated_at = now()
  where id = p_user_id;

  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, v_xp, v_level, now())
  on conflict (user_id) do update
    set total_xp = greatest(coalesce(public.user_stats.total_xp, 0), excluded.total_xp),
        level = greatest(coalesce(public.user_stats.level, 1), excluded.level),
        updated_at = now();

  insert into public.xp_ledger (
    user_id, amount, source_type, source_id, source_ref, title, details, event_key
  )
  values (
    p_user_id,
    v_amount,
    coalesce(nullif(btrim(coalesce(p_source_type, '')), ''), 'other'),
    p_source_id,
    nullif(btrim(coalesce(p_source_ref, '')), ''),
    coalesce(nullif(btrim(coalesce(p_title, '')), ''), 'نقاط مكتسبة'),
    coalesce(p_details, ''),
    v_key
  )
  on conflict (event_key) do nothing;

  return jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
end;
$$;

revoke all on function public.add_xp(uuid, integer, text, uuid, text, text, text, text) from public, anon;
grant execute on function public.add_xp(uuid, integer, text, uuid, text, text, text, text) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3) Manual admin XP edits are ledger adjustments (can be negative)
-- ---------------------------------------------------------------------------
create or replace function public.admin_set_user_xp(p_user_id uuid, p_xp int)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_xp int;
  v_old int;
  v_delta int;
  v_level int;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  select greatest(coalesce(xp, 0), 0) into v_old
  from public.profiles where id = p_user_id
  for update;
  if not found then
    raise exception 'Profile not found' using errcode = 'P0002';
  end if;

  v_xp := greatest(coalesce(p_xp, 0), 0);
  v_delta := v_xp - v_old;
  v_level := least(20, greatest(1, floor(sqrt(v_xp::numeric / 50.0))::int + 1));

  update public.profiles set xp = v_xp, updated_at = now() where id = p_user_id;
  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, v_xp, v_level, now())
  on conflict (user_id) do update
    set total_xp = excluded.total_xp, level = excluded.level, updated_at = now();

  if v_delta <> 0 then
    insert into public.xp_ledger (
      user_id, amount, source_type, title, details, event_key
    )
    values (
      p_user_id,
      v_delta,
      'admin_adjustment',
      'تعديل يدوي من الأدمن',
      format('تم تعديل الرصيد من %s إلى %s نقطة', v_old, v_xp),
      'admin_adjust:' || p_user_id::text || ':' || gen_random_uuid()::text
    );
  end if;

  return jsonb_build_object('success', true, 'xp', v_xp, 'level', v_level);
end;
$fn$;

revoke all on function public.admin_set_user_xp(uuid, integer) from public, anon;
grant execute on function public.admin_set_user_xp(uuid, integer) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 4) Listening hours: provenance on the trigger
-- ---------------------------------------------------------------------------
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
    perform public.add_xp(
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

drop trigger if exists listening_sessions_hour_xp_trigger on public.listening_sessions;
create trigger listening_sessions_hour_xp_trigger
after insert on public.listening_sessions
for each row execute function public.listening_sessions_hour_xp();

-- ---------------------------------------------------------------------------
-- 5) Approved missions: pay through the same ledger-backed award function
-- ---------------------------------------------------------------------------
create or replace function public.admin_review_mission_completion(
  p_user_mission_id uuid,
  p_approve boolean,
  p_reason text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_row public.user_missions;
  v_xp int;
  v_category uuid;
  v_today date := current_date;
  v_yesterday date := current_date - 1;
  v_streak int;
  v_longest int;
begin
  if coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'Admin only' using errcode = '42501';
  end if;

  select * into v_row from public.user_missions where id = p_user_mission_id;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;
  if v_row.review_status <> 'pending' then raise exception 'تم مراجعة هذا الإثبات بالفعل'; end if;

  if coalesce(p_approve, false) then
    select xp_reward, category_id into v_xp, v_category
    from public.missions where id = v_row.mission_id;

    update public.user_missions
    set status = 'completed',
        completed_at = now(),
        review_status = 'approved',
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        review_notes = null
    where id = p_user_mission_id;

    -- XP + level atomically, with provenance, from one source of truth.
    if coalesce(v_xp, 0) > 0 then
      perform public.add_xp(
        v_row.user_id,
        v_xp,
        'mission',
        v_row.mission_id,
        v_row.id::text,
        coalesce((select title from public.missions where id = v_row.mission_id), 'مهمة مكتملة'),
        'اعتماد إثبات مهمة من الأدمن',
        'mission:' || v_row.user_id::text || ':' || v_row.id::text
      );
    end if;

    -- Streak + mission counter.
    insert into public.user_stats (user_id, current_streak, longest_streak, last_active_date, missions_completed, updated_at)
    values (v_row.user_id, 1, 1, v_today, 1, now())
    on conflict (user_id) do nothing;

    select current_streak, longest_streak into v_streak, v_longest
    from public.user_stats where user_id = v_row.user_id;

    if (select last_active_date from public.user_stats where user_id = v_row.user_id) = v_yesterday then
      v_streak := coalesce(v_streak, 0) + 1;
    elsif (select last_active_date from public.user_stats where user_id = v_row.user_id) is distinct from v_today then
      v_streak := 1;
    end if;
    v_longest := greatest(coalesce(v_longest, 0), v_streak);

    update public.user_stats
    set current_streak = v_streak,
        longest_streak = v_longest,
        last_active_date = v_today,
        missions_completed = coalesce(missions_completed, 0) + 1,
        updated_at = now()
    where user_id = v_row.user_id;

    if v_category is not null then
      insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
      values (v_row.user_id, v_category, greatest(coalesce(v_xp, 0), 0), 1, 0)
      on conflict (user_id, category_id) do update
        set xp = coalesce(public.category_progress.xp, 0) + greatest(coalesce(v_xp, 0), 0),
            missions_completed = coalesce(public.category_progress.missions_completed, 0) + 1,
            updated_at = now();
    end if;
  else
    update public.user_missions
    set review_status = 'rejected',
        status = 'in_progress',
        review_notes = nullif(btrim(coalesce(p_reason, '')), ''),
        proof_submitted_at = null
    where id = p_user_mission_id;
  end if;

  return jsonb_build_object('success', true, 'approved', coalesce(p_approve, false), 'xp', v_xp);
end;
$fn$;

revoke all on function public.admin_review_mission_completion(uuid, boolean, text) from public, anon;
grant execute on function public.admin_review_mission_completion(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 6) Backfill existing, identifiable awards. Event keys make re-runs safe.
-- ---------------------------------------------------------------------------

-- Missions completed before the ledger existed.
insert into public.xp_ledger (
  user_id, amount, source_type, source_id, source_ref, title, details, created_at, event_key
)
select
  um.user_id,
  m.xp_reward,
  'mission',
  m.id,
  um.id::text,
  coalesce(m.title, 'مهمة مكتملة'),
  coalesce(left(nullif(btrim(m.description), ''), 160), 'مهمة مكتملة'),
  coalesce(um.completed_at, um.created_at, now()),
  'mission:' || um.user_id::text || ':' || um.id::text
from public.user_missions um
join public.missions m on m.id = um.mission_id
where um.status = 'completed'
  and coalesce(m.xp_reward, 0) > 0
on conflict (event_key) do nothing;

-- Learning-path steps completed before the ledger existed.
insert into public.xp_ledger (
  user_id, amount, source_type, source_id, source_ref, title, details, created_at, event_key
)
select
  pps.user_id,
  s.xp_reward,
  'learning_step',
  s.id,
  pps.id::text,
  coalesce(s.title, 'خطوة في مسار تعليمي'),
  coalesce(nullif(btrim(lp.title), ''), 'مسار تعليمي'),
  coalesce(pps.completed_at, now()),
  'learning_step:' || pps.user_id::text || ':' || pps.step_id::text
from public.user_path_step_progress pps
join public.learning_path_steps s on s.id = pps.step_id
left join public.learning_paths lp on lp.id = s.path_id
where coalesce(s.xp_reward, 0) > 0
on conflict (event_key) do nothing;

-- Wheel prizes awarded before the ledger existed.
insert into public.xp_ledger (
  user_id, amount, source_type, source_ref, title, details, created_at, event_key
)
select
  w.user_id,
  w.reward_amount,
  'wheel',
  w.id::text,
  'عجلة الجوائز اليومية',
  coalesce(nullif(btrim(w.reward_detail), ''), 'جائزة نقاط من العجلة'),
  coalesce(w.created_at, w.spin_date::timestamptz, now()),
  'wheel:' || w.user_id::text || ':' || w.id::text
from public.wheel_spins w
where w.reward_type = 'xp' and coalesce(w.reward_amount, 0) > 0
on conflict (event_key) do nothing;

-- Listening hours that crossed an hour boundary on real (non-legacy) sessions.
-- The key is per listening session, matching the live trigger, so a re-run can
-- never duplicate an hour that was already credited.
with ordered as (
  select
    s.user_id,
    s.id,
    s.created_at,
    s.seconds,
    sum(s.seconds) over (
      partition by s.user_id
      order by s.created_at, s.id
      rows between unbounded preceding and current row
    ) as cumulative
  from public.listening_sessions s
  where coalesce(s.is_legacy, false) = false and s.seconds > 0
), thresholds as (
  select
    user_id,
    id,
    created_at,
    floor(cumulative::numeric / 3600.0)::int
      - floor((cumulative - seconds)::numeric / 3600.0)::int as new_hours
  from ordered
)
insert into public.xp_ledger (
  user_id, amount, source_type, source_ref, title, details, created_at, event_key
)
select
  t.user_id,
  50 * t.new_hours,
  'listening_hour',
  t.id::text,
  'نقاط الاستماع',
  format('%s ساعة استماع كاملة · 50 نقطة لكل ساعة', t.new_hours),
  t.created_at,
  'listening:' || t.user_id::text || ':' || t.id::text
from thresholds t
where t.new_hours > 0
on conflict (event_key) do nothing;

-- One explicit residual per user makes the ledger total equal profiles.xp.
-- It is labelled honestly: old points whose detailed source is no longer
-- recoverable are NOT attributed to a guessed source.
with newly_bootstrapped as (
  insert into public.xp_ledger_bootstrap (user_id)
  select p.id
  from public.profiles p
  where not exists (
    select 1 from public.xp_ledger_bootstrap b where b.user_id = p.id
  )
  returning user_id
), residuals as (
  select
    n.user_id,
    greatest(coalesce(p.xp, 0), 0) - coalesce(sum(l.amount), 0) as delta
  from newly_bootstrapped n
  join public.profiles p on p.id = n.user_id
  left join public.xp_ledger l on l.user_id = n.user_id
  group by n.user_id, p.xp
)
insert into public.xp_ledger (
  user_id, amount, source_type, title, details, event_key
)
select
  r.user_id,
  r.delta,
  'legacy_balance',
  'رصيد نقاط سابق',
  case
    when r.delta > 0 then 'نقاط سابقة لم تتوفر لها تفاصيل المصدر داخل النظام'
    else 'تسويّة لتطابق الرصيد الظاهر مع سجل المصادر'
  end,
  'bootstrap:' || r.user_id::text
from residuals r
where r.delta <> 0
on conflict (event_key) do nothing;

-- ---------------------------------------------------------------------------
-- 7) Admin-only report
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_user_xp_report(p_user_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_total int;
  v_ledger int;
  v_entries jsonb;
begin
  if coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  select greatest(coalesce(xp, 0), 0) into v_total
  from public.profiles where id = p_user_id;
  if not found then
    raise exception 'المستخدم غير موجود' using errcode = 'P0002';
  end if;

  select coalesce(sum(amount), 0) into v_ledger
  from public.xp_ledger where user_id = p_user_id;

  select coalesce(
    jsonb_agg(row_data.e order by row_data.created_at desc, row_data.id desc),
    '[]'::jsonb
  )
  into v_entries
  from (
    select
      l.created_at,
      l.id,
      jsonb_build_object(
        'id', l.id,
        'sourceType', l.source_type,
        'sourceLabel', case l.source_type
          when 'mission' then 'المهام'
          when 'learning_step' then 'مسارات التعليم'
          when 'wheel' then 'عجلة الجوائز'
          when 'listening_hour' then 'الاستماع'
          when 'admin_adjustment' then 'تعديل الأدمن'
          when 'legacy_balance' then 'رصيد سابق'
          else 'أخرى'
        end,
        'title', l.title,
        'details', coalesce(l.details, ''),
        'amount', l.amount,
        'createdAt', l.created_at,
        'sourceId', l.source_id,
        'sourceRef', l.source_ref
      ) as e
    from public.xp_ledger l
    where l.user_id = p_user_id
  ) row_data;

  return jsonb_build_object(
    'userId', p_user_id,
    'totalXp', v_total,
    'ledgerTotal', v_ledger,
    'difference', v_total - v_ledger,
    'entries', v_entries,
    'generatedAt', now()
  );
end;
$fn$;

revoke all on function public.admin_get_user_xp_report(uuid) from public, anon;
grant execute on function public.admin_get_user_xp_report(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 8) Reset must also clear the XP ledger and its bootstrap marker
-- ---------------------------------------------------------------------------
create or replace function public.admin_reset_user(p_user_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  delete from public.listening_history where user_id = p_user_id;
  delete from public.listening_sessions where user_id = p_user_id;
  delete from public.listening_minute_remainder where user_id = p_user_id;
  delete from public.listening_xp_state where user_id = p_user_id;
  delete from public.listening_repair_state where user_id = p_user_id;
  delete from public.notification_deliveries where user_id = p_user_id;
  delete from public.user_missions where user_id = p_user_id;
  delete from public.category_progress where user_id = p_user_id;
  delete from public.favorites where user_id = p_user_id;
  delete from public.episode_favorites where user_id = p_user_id;
  delete from public.host_follows where user_id = p_user_id;
  delete from public.user_achievements where user_id = p_user_id;
  delete from public.journal_entries where user_id = p_user_id;
  delete from public.life_wheel_assessments where user_id = p_user_id;
  delete from public.wheel_spins where user_id = p_user_id;
  delete from public.user_path_enrollments where user_id = p_user_id;
  delete from public.user_path_step_progress where user_id = p_user_id;
  delete from public.episode_bookmarks where user_id = p_user_id;
  delete from public.episode_notes where user_id = p_user_id;
  delete from public.leaderboard_opt_outs where user_id = p_user_id;
  delete from public.notifications where user_id = p_user_id;
  delete from public.xp_ledger where user_id = p_user_id;
  delete from public.xp_ledger_bootstrap where user_id = p_user_id;

  update public.profiles set xp = 0, updated_at = now() where id = p_user_id;
  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, 0, 1, now())
  on conflict (user_id) do update set
    total_xp = 0, level = 1, current_streak = 0, longest_streak = 0,
    last_active_date = NULL, total_listening_seconds = 0, missions_completed = 0,
    updated_at = now();

  update public.notification_settings
  set device_token = null, push_platform = 'web', push_enabled = false,
      push_subscription = null, updated_at = now()
  where user_id = p_user_id;

  return jsonb_build_object('success', true);
end;
$fn$;

revoke all on function public.admin_reset_user(uuid) from public, anon;
grant execute on function public.admin_reset_user(uuid) to authenticated, service_role;
