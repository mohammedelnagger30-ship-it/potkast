-- ============================================================
-- ONE-SHOT MIGRATIONS - PART 5 OF 5
-- Generated: 2026-12-05T06:33:40.056Z
-- Files: 41 (20261127150000_listening_hour_xp.sql ... 20261205010000_weekly_xp_and_single_admin.sql)
--
-- Run this part in the Supabase SQL Editor, then run nothing else - you are done.
-- Do not skip parts and do not reorder them.
-- ============================================================
-- Files in this part, in order:
--   20261127150000_listening_hour_xp.sql
--   20261127160000_precise_listening_admin.sql
--   20261127160100_professional_notifications.sql
--   20261127170000_listening_counts_from_history.sql
--   20261127180000_credit_legacy_browser_listening.sql
--   20261127190000_professional_mission_review.sql
--   20261127200000_notification_delivery_repair.sql
--   20261127210000_notification_producers_and_reminder_sync.sql
--   20261127220000_listening_completion_backfill.sql
--   20261127230000_reconcile_listening_stats.sql
--   20261127240000_fix_listening_minute_remainder.sql
--   20261127260000_unify_user_stats_baseline.sql
--   20261127270000_professional_activity_feed.sql
--   20261128000000_evidence_learning_expansion.sql
--   20261128120000_strict_notification_delivery.sql
--   20261128140000_truthful_follower_counts.sql
--   20261128150000_host_catalog_rpc.sql
--   20261128150100_xp_provenance_ledger.sql
--   20261128153000_podcast_episodes_count.sql
--   20261128160000_public_leaderboard.sql
--   20261128170000_add_mohamed_saadani_catalog.sql
--   20261128230000_progress_integrity_and_atomic_actions.sql
--   20261129000000_browser_listening_precision.sql
--   20261129000100_catalog_integrity_and_real_numbers.sql
--   20261129010000_push_coverage_audit.sql
--   20261129020000_professional_notification_copy.sql
--   20261129030000_tip_dedupe_and_copy_cleanup.sql
--   20261129040000_catalog_dedupe.sql
--   20261129050000_remove_placeholder_episodes.sql
--   20261130000000_fill_empty_catalog_with_real_content.sql
--   20261130100000_accept_missions_immediately.sql
--   20261130110000_cleanup_legacy_episode_stubs.sql
--   20261201000000_seed_positive_addiction_catalog.sql
--   20261201010000_professional_learning_paths.sql
--   20261201020000_strong_personality_learning_path.sql
--   20261201030000_merge_confidence_path_safely.sql
--   20261201040000_learning_paths_evidence_patch.sql
--   20261202000000_grant_browser_table_access.sql
--   20261203000000_expand_catalog_categories.sql
--   20261205000000_relink_strong_personality_path_episodes.sql
--   20261205010000_weekly_xp_and_single_admin.sql
-- ============================================================



-- ============================================================
-- FILE: 20261127150000_listening_hour_xp.sql
-- ============================================================

-- Reward 50 XP for every cumulative 60 minutes of real listening in the app.
--
-- Requires the canonical listening ledger from
--   20261127140100_fix_listening_accounting.sql
-- and the atomic XP function from
--   20261126140000_fix_xp_levels.sql
--
-- Safe to re-run. No temp tables and no DO blocks (pooled SQL runner safe).
--
-- Design:
--   * listening_sessions is the append-only ledger of real playback seconds.
--   * A trigger on that ledger accumulates a per-user remainder. Every time
--     the remainder crosses 3600 seconds it awards exactly 50 XP per hour.
--   * add_xp() keeps profiles.xp, user_stats.total_xp and level in sync, so
--     overlapping 5-second saves can never double-credit a stale value.
--   * Existing users are initialised from the hours they already have, so the
--     reward applies from this migration onwards rather than retroactively.

-- ---------------------------------------------------------------------------
-- 1) Per-user hour remainder
-- ---------------------------------------------------------------------------

create table if not exists public.listening_xp_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  credited_hours integer not null default 0 check (credited_hours >= 0),
  seconds_remainder integer not null default 0 check (seconds_remainder >= 0 and seconds_remainder < 3600),
  updated_at timestamptz not null default now()
);

alter table public.listening_xp_state enable row level security;

revoke all on table public.listening_xp_state from anon;
revoke all on table public.listening_xp_state from authenticated;
grant all on table public.listening_xp_state to service_role;

drop policy if exists "own_listening_xp_state_select" on public.listening_xp_state;
create policy "own_listening_xp_state_select"
on public.listening_xp_state for select to authenticated
using (auth.uid() = user_id);
grant select on table public.listening_xp_state to authenticated;

-- Seed existing listening hours without granting retroactive XP.
insert into public.listening_xp_state (user_id, credited_hours, seconds_remainder, updated_at)
select
  user_id,
  floor(coalesce(total_listening_seconds, 0)::numeric / 3600.0)::int,
  0,
  now()
from public.user_stats
on conflict (user_id) do nothing;

-- ---------------------------------------------------------------------------
-- 2) Trigger: every full hour of live listening = +50 XP
-- ---------------------------------------------------------------------------

create or replace function public.listening_sessions_hour_xp()
returns trigger
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_user uuid := new.user_id;
  v_remainder integer;
  v_accumulated integer;
  v_hours integer;
begin
  -- Repair rows are historical data, not new listening. Never reward them.
  if coalesce(new.is_legacy, false) or coalesce(new.seconds, 0) <= 0 then
    return new;
  end if;

  insert into public.listening_xp_state (user_id, credited_hours, seconds_remainder, updated_at)
  values (v_user, 0, 0, now())
  on conflict (user_id) do nothing;

  -- Lock the row so two concurrent 5-second saves cannot both count the same hour.
  -- Reduce the remainder in the SAME update: the column CHECK (< 3600) is
  -- validated at the end of the statement, so a raw addition would fail.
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
    -- Atomic award: profiles.xp, user_stats.total_xp and level move together.
    perform public.add_xp(v_user, 50 * v_hours);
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
-- 3) Admin reset must also clear the hour counter
-- ---------------------------------------------------------------------------

create or replace function public.admin_reset_user(p_user_id uuid)
returns jsonb
language plpgsql
security definer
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

  update public.profiles set xp = 0, updated_at = now() where id = p_user_id;
  insert into public.user_stats (user_id, total_xp, level, updated_at)
  values (p_user_id, 0, 1, now())
  on conflict (user_id) do update set
    total_xp = 0, level = 1, current_streak = 0, longest_streak = 0,
    last_active_date = NULL, total_listening_seconds = 0, missions_completed = 0,
    updated_at = now();

  return jsonb_build_object('success', true);
end;
$fn$;

revoke all on function public.admin_reset_user(uuid) from public, anon;
grant execute on function public.admin_reset_user(uuid) to authenticated, service_role;

-- Verify with:
--   select user_id, credited_hours, seconds_remainder
--   from public.listening_xp_state
--   order by credited_hours desc;

-- ============================================================
-- FILE: 20261127160000_precise_listening_admin.sql
-- ============================================================

-- Precise listening accounting for the admin panel.
--
-- Why this migration exists:
--   The old mobile build credited `user_stats.total_listening_seconds` with the
--   ABSOLUTE playback position on every 5-second autosave. That inflated the
--   admin cell to "3 days" for a user who actually listened about an hour.
--   The authoritative value is the append-only `listening_sessions` ledger
--   introduced in 20261127140100_fix_listening_accounting.sql.
--
-- What this migration does:
--   1. Blocks direct client writes to total_listening_seconds (old APK can no
--      longer inflate it), while keeping the other user_stats columns writable.
--   2. Rebuilds user_stats.total_listening_seconds from the ledger.
--   3. Adds exact listen counts to both admin RPCs:
--        listenEvents      = number of credited listening saves
--        episodesListened  = distinct episodes with credited seconds
--        podcastsListened  = distinct podcasts those episodes belong to
--
-- Safe to re-run. No temp tables or DO blocks (pooled SQL runner safe).

-- ---------------------------------------------------------------------------
-- 1) Only the server-side RPC may change credited listening seconds
-- ---------------------------------------------------------------------------
revoke update on public.user_stats from authenticated;
grant update (user_id, total_xp, level, current_streak, longest_streak,
              last_active_date, missions_completed, updated_at)
  on public.user_stats to authenticated;

-- The canonical RPC migration owns its EXECUTE grants. Do not bind this
-- repair migration to the historical four-argument function signature.

-- ---------------------------------------------------------------------------
-- 2) Repair user_stats from the authoritative ledger
-- ---------------------------------------------------------------------------
update public.user_stats s
set total_listening_seconds = least(coalesce(c.seconds, 0), 2147483647)::int,
    updated_at = now()
from (
  select user_id, sum(greatest(seconds, 0))::bigint as seconds
  from public.listening_sessions
  group by user_id
) c
where s.user_id = c.user_id;

update public.user_stats
set total_listening_seconds = 0,
    updated_at = now()
where not exists (
  select 1 from public.listening_sessions ls
  where ls.user_id = public.user_stats.user_id
);

-- ---------------------------------------------------------------------------
-- 3) Dashboard report with exact counters
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_dashboard_with_listening()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_dashboard jsonb;
  v_report jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard_v2();

  with ledger as (
    select user_id, sum(greatest(seconds, 0))::bigint as lifetime_seconds
    from public.listening_sessions
    group by user_id
  ),
  activity as (
    select s.user_id,
           count(*)::bigint as listen_events,
           count(distinct s.episode_id)::bigint as episodes_listened,
           count(distinct e.podcast_id)::bigint as podcasts_listened
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    group by s.user_id
  ),
  history as (
    select lh.user_id,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    group by lh.user_id
  ),
  stats as (
    select user_id, greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
  ),
  per_category as (
    select s.user_id,
           coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.seconds > 0
    group by 1, 2
  ),
  category_json as (
    select user_id,
           jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
    group by user_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'userId', pr.id,
    'joinedAt', pr.created_at,
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'listenEvents', coalesce(a.listen_events, 0),
    'episodesListened', coalesce(a.episodes_listened, 0),
    'podcastsListened', coalesce(a.podcasts_listened, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )), '[]'::jsonb)
  into v_report
  from public.profiles pr
  left join ledger l on l.user_id = pr.id
  left join activity a on a.user_id = pr.id
  left join history h on h.user_id = pr.id
  left join stats s on s.user_id = pr.id
  left join category_json cj on cj.user_id = pr.id;

  return v_dashboard || jsonb_build_object('listeningReport', v_report);
end;
$fn$;

revoke all on function public.admin_get_dashboard_with_listening() from public, anon;
grant execute on function public.admin_get_dashboard_with_listening() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 4) Per-user report with the same counters
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_user_listening(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_summary jsonb;
  v_episodes jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  with ledger as (
    select sum(greatest(seconds, 0))::bigint as lifetime_seconds
    from public.listening_sessions
    where user_id = p_user_id
  ),
  activity as (
    select count(*)::bigint as listen_events,
           count(distinct s.episode_id)::bigint as episodes_listened,
           count(distinct e.podcast_id)::bigint as podcasts_listened
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    where s.user_id = p_user_id
  ),
  history as (
    select sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    where lh.user_id = p_user_id
  ),
  stats as (
    select greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
    where user_id = p_user_id
  ),
  per_category as (
    select coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.user_id = p_user_id and s.seconds > 0
    group by 1
  ),
  category_json as (
    select jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
  )
  select jsonb_build_object(
    'userId', p_user_id,
    'joinedAt', (select created_at from public.profiles where id = p_user_id),
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'listenEvents', coalesce(a.listen_events, 0),
    'episodesListened', coalesce(a.episodes_listened, 0),
    'podcastsListened', coalesce(a.podcasts_listened, 0),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )
  into v_summary
  from (select 1) as one
  left join ledger l on true
  left join activity a on true
  left join history h on true
  left join stats s on true
  left join category_json cj on true;

  select coalesce(jsonb_agg(jsonb_build_object(
    'episodeId', e.id,
    'title', e.title,
    'podcastTitle', p.title,
    'category', coalesce(c.name_ar, 'غير مصنّف'),
    'durationSeconds', coalesce(e.duration_seconds, 0),
    'progressSeconds', greatest(coalesce(lh.progress_seconds, 0), 0),
    'percent', case
      when coalesce(e.duration_seconds, 0) > 0
      then least(100, round(100.0 * greatest(coalesce(lh.progress_seconds, 0), 0) / e.duration_seconds))::int
      else 0
    end,
    'completed', coalesce(lh.completed, false),
    'updatedAt', lh.updated_at
  ) order by greatest(coalesce(lh.progress_seconds, 0), 0) desc), '[]'::jsonb)
  into v_episodes
  from public.listening_history lh
  join public.episodes e on e.id = lh.episode_id
  left join public.podcasts p on p.id = e.podcast_id
  left join public.categories c on c.id = p.category_id
  where lh.user_id = p_user_id;

  return jsonb_build_object('summary', v_summary, 'episodes', coalesce(v_episodes, '[]'::jsonb));
end;
$fn$;

revoke all on function public.admin_get_user_listening(uuid) from public, anon;
grant execute on function public.admin_get_user_listening(uuid) to authenticated, service_role;

-- Verify in SQL Editor:
-- select u.email, s.total_listening_seconds,
--        (select sum(seconds) from listening_sessions ls where ls.user_id = u.id) as ledger_seconds
-- from auth.users u left join user_stats s on s.user_id = u.id;

-- ============================================================
-- FILE: 20261127160100_professional_notifications.sql
-- ============================================================

-- Professional notification delivery: settings for every user, user-controlled
-- notification types, local reminder time, idempotent daily delivery and push
-- subscription storage. Safe to re-run; no temp tables / DO blocks.
--
-- Requires the tables from:
--   20261010050643_create_notifications_table.sql
--   20261011180555_create_tips_and_notif_settings.sql

-- ---------------------------------------------------------------------------
-- 1) Settings completeness and per-type preferences
-- ---------------------------------------------------------------------------

alter table public.notification_settings
  add column if not exists timezone text not null default 'UTC',
  add column if not exists types_enabled text[] not null default
    '{tip,reminder,streak_lost,mission_assigned,mission_completed,achievement,new_episode,app_update,admin}',
  add column if not exists device_token text,
  add column if not exists push_platform text not null default 'web';

-- The digest Edge Function reads and writes these tables as service_role.
grant all on table public.notification_settings to service_role;
grant all on table public.notifications to service_role;

alter table public.notification_settings
  drop constraint if exists notification_settings_reminder_time_check;
alter table public.notification_settings
  add constraint notification_settings_reminder_time_check
  check (reminder_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$');

-- The digest used to silently skip users who never opened the settings page.
insert into public.notification_settings (user_id, reminder_time, timezone)
select u.id, coalesce(p.reminder_time, '08:00'), 'UTC'
from auth.users as u
left join public.profiles as p on p.id = u.id
on conflict (user_id) do nothing;

create or replace function public.ensure_notification_settings_for_user()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  insert into public.notification_settings (user_id, reminder_time)
  values (
    new.id,
    coalesce((select reminder_time from public.profiles where id = new.id), '08:00')
  )
  on conflict (user_id) do nothing;
  return new;
end;
$fn$;

revoke all on function public.ensure_notification_settings_for_user() from public, anon;
drop trigger if exists on_auth_user_created_notification_settings on auth.users;
create trigger on_auth_user_created_notification_settings
  after insert on auth.users
  for each row execute function public.ensure_notification_settings_for_user();

-- ---------------------------------------------------------------------------
-- 2) One delivery per type per local day, even if the function is retried
-- ---------------------------------------------------------------------------

create table if not exists public.notification_deliveries (
  user_id uuid not null references auth.users(id) on delete cascade,
  type text not null,
  sent_on date not null,
  created_at timestamptz not null default now(),
  primary key (user_id, type, sent_on)
);

alter table public.notification_deliveries enable row level security;
revoke all on table public.notification_deliveries from anon;
revoke all on table public.notification_deliveries from authenticated;
grant select on table public.notification_deliveries to authenticated;
grant all on table public.notification_deliveries to service_role;

-- Enqueue an in-app notification and return the push subscription in one call.
-- p_force is used for explicit test notifications only.
create or replace function public.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null,
  p_day date default current_date,
  p_force boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_inserted integer;
  v_subscription jsonb;
  v_platform text;
  v_device_token text;
begin
  if not p_force and not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

  insert into public.notification_deliveries (user_id, type, sent_on)
  values (p_user_id, p_type, p_day)
  on conflict do nothing;
  get diagnostics v_inserted = row_count;

  if v_inserted = 0 and not p_force then
    return jsonb_build_object('success', false, 'reason', 'duplicate');
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link);

  select push_subscription, push_platform, device_token
  into v_subscription, v_platform, v_device_token
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'pushSubscription', coalesce(v_subscription, 'null'::jsonb),
    'pushPlatform', coalesce(v_platform, 'web'),
    'deviceToken', coalesce(v_device_token, '')
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  to service_role;

-- Realtime: the client subscribes to its own notification rows. Add the table
-- to the publication only once (helper avoids DO blocks in pooled runners).
create or replace function public.enable_notifications_realtime()
returns void
language plpgsql
security definer
set search_path = public
as $fn$
begin
  alter publication supabase_realtime add table public.notifications;
exception
  when duplicate_object or undefined_object then null;
end;
$fn$;

revoke all on function public.enable_notifications_realtime() from public, anon;
grant execute on function public.enable_notifications_realtime() to service_role;
select public.enable_notifications_realtime();
drop function if exists public.enable_notifications_realtime();

-- ---------------------------------------------------------------------------
-- 3) Event notifications (mission assigned/completed, achievement unlocked)
--    The Edge Function drains unsent rows as push messages after each run.
-- ---------------------------------------------------------------------------

alter table public.notifications
  add column if not exists push_sent boolean not null default false;

create index if not exists notifications_push_pending_idx
  on public.notifications (push_sent, created_at desc);

create or replace function public.create_notification_event(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null
)
returns void
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  -- A signed-in user may only create events for themselves. The Edge Function
  -- calls this as service_role, where auth.uid() is NULL.
  if p_user_id <> coalesce(auth.uid(), p_user_id) then
    return;
  end if;

  if not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link);
end;
$fn$;

revoke all on function public.create_notification_event(uuid, text, text, text, text)
  from public, anon;
grant execute on function public.create_notification_event(uuid, text, text, text, text)
  to authenticated, service_role;

create or replace function public.notify_mission_event()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_type text;
  v_title text;
  v_body text;
begin
  if tg_op = 'INSERT' then
    v_type := 'mission_assigned';
    v_title := 'مهمة جديدة لك';
    select title into v_body from public.missions where id = new.mission_id;
  elsif tg_op = 'UPDATE' and new.status = 'completed'
        and coalesce(old.status, '') <> 'completed' then
    v_type := 'mission_completed';
    v_title := 'أكملت مهمة!';
    select title into v_body from public.missions where id = new.mission_id;
    v_body := 'أكملت: ' || coalesce(v_body, '');
  else
    return null;
  end if;

  perform public.create_notification_event(
    new.user_id, v_type, v_title, coalesce(v_body, ''), '/missions'
  );
  return null;
end;
$fn$;

drop trigger if exists notify_mission_event_trigger on public.user_missions;
create trigger notify_mission_event_trigger
  after insert or update of status on public.user_missions
  for each row execute function public.notify_mission_event();

create or replace function public.notify_achievement_event()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  perform public.create_notification_event(
    new.user_id, 'achievement', 'إنجاز جديد!',
    coalesce(new.achievement_id, 'إنجاز'), '/achievements'
  );
  return null;
end;
$fn$;

drop trigger if exists notify_achievement_event_trigger on public.user_achievements;
create trigger notify_achievement_event_trigger
  after insert on public.user_achievements
  for each row execute function public.notify_achievement_event();

-- ---------------------------------------------------------------------------
-- 4) Cron calls every 5 minutes so the user's chosen HH:MM is respected.
--    The shared secret lives in a service-role-only table (never in source)
--    and must match the CRON_SECRET Edge Function secret.
-- ---------------------------------------------------------------------------

create table if not exists public.app_secrets (
  name text primary key,
  value text not null,
  updated_at timestamptz not null default now()
);

alter table public.app_secrets enable row level security;
revoke all on table public.app_secrets from anon, authenticated;
grant all on table public.app_secrets to service_role;

create or replace function public.trigger_daily_digest()
returns bigint
language plpgsql
security definer
set search_path = public, extensions
as $digest$
declare
  v_cron_secret text;
begin
  select value into v_cron_secret from public.app_secrets where name = 'cron_secret';

  return net.http_post(
    url := 'https://exoopcahdfyawdeawpbq.supabase.co/functions/v1/daily-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', 'sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'Authorization', 'Bearer sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'x-sada-cron-secret', coalesce(v_cron_secret, current_setting('app.cron_secret', true), '')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 10000
  );
end;
$digest$;

revoke all on function public.trigger_daily_digest() from public;
grant execute on function public.trigger_daily_digest() to service_role;

select cron.unschedule(jobid) from cron.job where jobname = 'sada-daily-digest';
select cron.schedule(
  'sada-daily-digest',
  '*/5 * * * *',
  'select public.trigger_daily_digest();'
);

-- Admin reset must also clear the delivery ledger and push token.
create or replace function public.admin_reset_user(p_user_id uuid)
returns jsonb
language plpgsql
security definer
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

-- Verify with:
--   select count(*) as settings_rows from public.notification_settings;
--   select jobname, schedule from cron.job where jobname = 'sada-daily-digest';

-- ============================================================
-- FILE: 20261127170000_listening_counts_from_history.sql
-- ============================================================

-- Make episode/podcast listen counts meaningful for legacy data.
--
-- 20261127160000_precise_listening_admin.sql counted listens only from
-- public.listening_sessions. That ledger was seeded from a single legacy row
-- with no episode_id, so an account with 8 episodes in listening_history
-- showed 0 episodes / 0 podcasts. This migration keeps the ledger as the
-- source of truth for SECONDS, but derives the COUNT of listened episodes and
-- podcasts from both sources (legacy history + new ledger) and takes the
-- higher value. Safe to re-run; no temp tables or DO blocks.

-- ---------------------------------------------------------------------------
-- 1) Dashboard report
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_dashboard_with_listening()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_dashboard jsonb;
  v_report jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard_v2();

  with ledger as (
    select user_id, sum(greatest(seconds, 0))::bigint as lifetime_seconds
    from public.listening_sessions
    group by user_id
  ),
  ledger_activity as (
    select s.user_id,
           count(*)::bigint as listen_events,
           count(distinct s.episode_id)::bigint as episodes,
           count(distinct e.podcast_id)::bigint as podcasts
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    group by s.user_id
  ),
  history_activity as (
    select lh.user_id,
           count(distinct lh.episode_id) filter (
             where greatest(coalesce(lh.progress_seconds, 0), 0) > 0
           )::bigint as episodes,
           count(distinct e.podcast_id) filter (
             where greatest(coalesce(lh.progress_seconds, 0), 0) > 0
           )::bigint as podcasts
    from public.listening_history lh
    left join public.episodes e on e.id = lh.episode_id
    group by lh.user_id
  ),
  history as (
    select lh.user_id,
           sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    group by lh.user_id
  ),
  stats as (
    select user_id, greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
  ),
  per_category as (
    select s.user_id,
           coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.seconds > 0
    group by 1, 2
  ),
  category_json as (
    select user_id,
           jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
    group by user_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'userId', pr.id,
    'joinedAt', pr.created_at,
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'listenEvents', greatest(coalesce(a.listen_events, 0), coalesce(ha.episodes, 0)),
    'episodesListened', greatest(coalesce(a.episodes, 0), coalesce(ha.episodes, 0)),
    'podcastsListened', greatest(coalesce(a.podcasts, 0), coalesce(ha.podcasts, 0)),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )), '[]'::jsonb)
  into v_report
  from public.profiles pr
  left join ledger l on l.user_id = pr.id
  left join ledger_activity a on a.user_id = pr.id
  left join history_activity ha on ha.user_id = pr.id
  left join history h on h.user_id = pr.id
  left join stats s on s.user_id = pr.id
  left join category_json cj on cj.user_id = pr.id;

  return v_dashboard || jsonb_build_object('listeningReport', v_report);
end;
$fn$;

revoke all on function public.admin_get_dashboard_with_listening() from public, anon;
grant execute on function public.admin_get_dashboard_with_listening() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 2) Per-user report
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_user_listening(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_summary jsonb;
  v_episodes jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  with ledger as (
    select sum(greatest(seconds, 0))::bigint as lifetime_seconds,
           count(*)::bigint as listen_events,
           count(distinct episode_id)::bigint as episodes,
           count(distinct e.podcast_id)::bigint as podcasts
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    where s.user_id = p_user_id
  ),
  history_activity as (
    select count(distinct lh.episode_id) filter (
             where greatest(coalesce(lh.progress_seconds, 0), 0) > 0
           )::bigint as episodes,
           count(distinct e.podcast_id) filter (
             where greatest(coalesce(lh.progress_seconds, 0), 0) > 0
           )::bigint as podcasts
    from public.listening_history lh
    left join public.episodes e on e.id = lh.episode_id
    where lh.user_id = p_user_id
  ),
  history as (
    select sum(greatest(coalesce(lh.progress_seconds, 0), 0))::bigint as progress_seconds,
           min(lh.updated_at) as first_listen_at,
           max(lh.updated_at) as last_listen_at,
           count(*) filter (where greatest(coalesce(lh.progress_seconds, 0), 0) > 0) as episodes_started,
           count(*) filter (where lh.completed) as episodes_completed,
           count(distinct lh.updated_at::date) as active_days
    from public.listening_history lh
    where lh.user_id = p_user_id
  ),
  stats as (
    select greatest(coalesce(total_listening_seconds, 0), 0)::bigint as stats_seconds
    from public.user_stats
    where user_id = p_user_id
  ),
  per_category as (
    select coalesce(c.name_ar, 'بيانات سابقة') as category,
           sum(greatest(s.seconds, 0))::bigint as seconds
    from public.listening_sessions s
    left join public.categories c on c.id = s.category_id
    where s.user_id = p_user_id and s.seconds > 0
    group by 1
  ),
  category_json as (
    select jsonb_agg(jsonb_build_object('category', category, 'seconds', seconds) order by seconds desc) as items
    from per_category
  )
  select jsonb_build_object(
    'userId', p_user_id,
    'joinedAt', (select created_at from public.profiles where id = p_user_id),
    'lifetimeSeconds', coalesce(l.lifetime_seconds, 0),
    'historySeconds', coalesce(h.progress_seconds, 0),
    'statsSeconds', coalesce(s.stats_seconds, 0),
    'listenEvents', greatest(coalesce(l.listen_events, 0), coalesce(ha.episodes, 0)),
    'episodesListened', greatest(coalesce(l.episodes, 0), coalesce(ha.episodes, 0)),
    'podcastsListened', greatest(coalesce(l.podcasts, 0), coalesce(ha.podcasts, 0)),
    'firstListenAt', h.first_listen_at,
    'lastListenAt', h.last_listen_at,
    'episodesStarted', coalesce(h.episodes_started, 0),
    'episodesCompleted', coalesce(h.episodes_completed, 0),
    'activeDays', coalesce(h.active_days, 0),
    'byCategory', coalesce(cj.items, '[]'::jsonb)
  )
  into v_summary
  from (select 1) as one
  left join ledger l on true
  left join history_activity ha on true
  left join history h on true
  left join stats s on true
  left join category_json cj on true;

  select coalesce(jsonb_agg(jsonb_build_object(
    'episodeId', e.id,
    'title', e.title,
    'podcastTitle', p.title,
    'category', coalesce(c.name_ar, 'غير مصنّف'),
    'durationSeconds', coalesce(e.duration_seconds, 0),
    'progressSeconds', greatest(coalesce(lh.progress_seconds, 0), 0),
    'percent', case
      when coalesce(e.duration_seconds, 0) > 0
      then least(100, round(100.0 * greatest(coalesce(lh.progress_seconds, 0), 0) / e.duration_seconds))::int
      else 0
    end,
    'completed', coalesce(lh.completed, false),
    'updatedAt', lh.updated_at
  ) order by greatest(coalesce(lh.progress_seconds, 0), 0) desc), '[]'::jsonb)
  into v_episodes
  from public.listening_history lh
  join public.episodes e on e.id = lh.episode_id
  left join public.podcasts p on p.id = e.podcast_id
  left join public.categories c on c.id = p.category_id
  where lh.user_id = p_user_id;

  return jsonb_build_object('summary', v_summary, 'episodes', coalesce(v_episodes, '[]'::jsonb));
end;
$fn$;

revoke all on function public.admin_get_user_listening(uuid) from public, anon;
grant execute on function public.admin_get_user_listening(uuid) to authenticated, service_role;

-- ============================================================
-- FILE: 20261127180000_credit_legacy_browser_listening.sql
-- ============================================================

-- Credit listening from browser tabs / old APK builds that still write
-- listening_history directly instead of calling record_listening_progress().
--
-- Those clients are blocked from changing user_stats.total_listening_seconds,
-- so their progress was visible in the admin report but added no credited
-- seconds. This migration:
--   1. Marks the canonical RPC with a transaction-local flag so its own history
--      upsert is NOT double-counted.
--   2. Adds a trigger on listening_history that credits the positive progress
--      delta (capped at 30s per save to ignore seeks) into the same ledger.
--   3. Cred once the gap already accumulated by open tabs since the last repair.
--
-- Safe to re-run. No temp tables or DO blocks (pooled SQL runner safe).

-- ---------------------------------------------------------------------------
-- 1) Canonical RPC tags its history write
-- ---------------------------------------------------------------------------
create or replace function public.record_listening_progress(
  p_episode_id uuid,
  p_position_seconds integer,
  p_listened_seconds integer,
  p_completed boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_position int := greatest(coalesce(p_position_seconds, 0), 0);
  v_seconds int := greatest(coalesce(p_listened_seconds, 0), 0);
  v_done boolean := coalesce(p_completed, false);
  v_category uuid;
  v_acc int;
  v_minutes int;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if not exists (select 1 from public.episodes where id = p_episode_id) then
    return jsonb_build_object('success', false, 'reason', 'unknown episode');
  end if;

  -- The legacy-credit trigger must skip this write: the exact delta is added
  -- to the ledger explicitly below. The setting lasts only for this transaction.
  perform set_config('app.listening_rpc', 'on', true);

  insert into public.listening_history (user_id, episode_id, progress_seconds, completed, updated_at)
  values (v_user, p_episode_id, v_position, v_done, now())
  on conflict (user_id, episode_id) do update
    set progress_seconds = greatest(public.listening_history.progress_seconds, excluded.progress_seconds),
        completed = public.listening_history.completed or excluded.completed,
        updated_at = now();

  if v_seconds > 0 then
    select p.category_id into v_category
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id;

    insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
    values (v_user, p_episode_id, v_seconds, v_category, false);

    insert into public.user_stats (user_id, total_listening_seconds, updated_at)
    values (v_user, v_seconds, now())
    on conflict (user_id) do update
      set total_listening_seconds = greatest(coalesce(public.user_stats.total_listening_seconds, 0), 0) + v_seconds,
          updated_at = now();

    if v_category is not null then
      insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
      values (v_user, v_category, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      insert into public.listening_minute_remainder (user_id, category_id, remainder)
      values (v_user, v_category, 0)
      on conflict (user_id, category_id) do nothing;

      update public.listening_minute_remainder
      set remainder = remainder + v_seconds
      where user_id = v_user and category_id = v_category
      returning remainder into v_acc;

      v_minutes := floor(v_acc / 60.0)::int;
      update public.listening_minute_remainder
      set remainder = v_acc % 60
      where user_id = v_user and category_id = v_category;

      if v_minutes > 0 then
        update public.category_progress
        set minutes_listened = coalesce(minutes_listened, 0) + v_minutes,
            updated_at = now()
        where user_id = v_user and category_id = v_category;
      end if;
    end if;
  end if;

  return jsonb_build_object('success', true, 'creditedSeconds', v_seconds);
end;
$fn$;

revoke all on function public.record_listening_progress(uuid, integer, integer, boolean) from public, anon;
grant execute on function public.record_listening_progress(uuid, integer, integer, boolean) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 2) Trigger for legacy direct writers
-- ---------------------------------------------------------------------------
create or replace function public.credit_legacy_listening_delta()
returns trigger
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_delta int;
  v_category uuid;
begin
  -- The new RPC already credited the exact measured delta.
  if current_setting('app.listening_rpc', true) = 'on' then
    return new;
  end if;

  if not exists (select 1 from public.episodes where id = new.episode_id) then
    return new;
  end if;

  if tg_op = 'INSERT' then
    v_delta := greatest(coalesce(new.progress_seconds, 0), 0);
  else
    v_delta := greatest(coalesce(new.progress_seconds, 0) - coalesce(old.progress_seconds, 0), 0);
  end if;
  -- Autosaves happen every ~5s; a bigger jump is a seek, not listening time.
  v_delta := least(v_delta, 30);
  if v_delta <= 0 then
    return new;
  end if;

  select p.category_id into v_category
  from public.episodes e
  join public.podcasts p on p.id = e.podcast_id
  where e.id = new.episode_id;

  insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
  values (new.user_id, new.episode_id, v_delta, v_category, true);

  insert into public.user_stats (user_id, total_listening_seconds, updated_at)
  values (new.user_id, v_delta, now())
  on conflict (user_id) do update
    set total_listening_seconds = greatest(coalesce(public.user_stats.total_listening_seconds, 0), 0) + v_delta,
        updated_at = now();

  return new;
end;
$fn$;

drop trigger if exists listening_history_legacy_credit on public.listening_history;
create trigger listening_history_legacy_credit
after insert or update of progress_seconds on public.listening_history
for each row execute function public.credit_legacy_listening_delta();

-- ---------------------------------------------------------------------------
-- 3) One-time catch-up for seconds already played in open tabs
-- ---------------------------------------------------------------------------
with current_capped as (
  select lh.user_id,
         sum(
           least(
             greatest(coalesce(lh.progress_seconds, 0), 0),
             case when coalesce(e.duration_seconds, 0) > 0 then e.duration_seconds::bigint
                  else greatest(coalesce(lh.progress_seconds, 0), 0) end
           )
         )::bigint as seconds
  from public.listening_history lh
  left join public.episodes e on e.id = lh.episode_id
  group by lh.user_id
),
ledger as (
  select user_id, sum(greatest(seconds, 0))::bigint as seconds
  from public.listening_sessions
  group by user_id
),
catchup as (
  insert into public.listening_sessions (user_id, seconds, is_legacy)
  select c.user_id,
         least(greatest(c.seconds - coalesce(l.seconds, 0), 0), 2147483647)::int,
         true
  from current_capped c
  left join ledger l on l.user_id = c.user_id
  where greatest(c.seconds - coalesce(l.seconds, 0), 0) > 0
  returning user_id
)
update public.user_stats s
set total_listening_seconds = coalesce((
  select sum(greatest(seconds, 0))::bigint
  from public.listening_sessions ls
  where ls.user_id = s.user_id
), 0)::int,
    updated_at = now()
where exists (select 1 from catchup c where c.user_id = s.user_id);

-- Verify in SQL Editor:
-- select u.email, s.total_listening_seconds,
--        (select sum(seconds) from listening_sessions ls where ls.user_id = u.id) as ledger_seconds
-- from auth.users u left join user_stats s on s.user_id = u.id;

-- ============================================================
-- FILE: 20261127190000_professional_mission_review.sql
-- ============================================================

-- Professional mission system:
--   1. Acceptance of weekly/challenge missions requires admin approval.
--   2. Starting a mission is server-validated (level, deadline, approval).
--   3. Completion requires real proof + strict automatic verification.
--   4. XP is awarded only after an admin approves the submission.
--
-- Clients can no longer UPDATE user_missions directly. Every state change goes
-- through a SECURITY DEFINER RPC that validates the transition.
--
-- Safe to re-run. No temp tables and no DO blocks (pooled SQL runner safe).

-- ---------------------------------------------------------------------------
-- 1) New columns
-- ---------------------------------------------------------------------------
alter table public.missions
  add column if not exists min_level int not null default 1;

alter table public.user_missions
  add column if not exists request_status text not null default 'auto',
  add column if not exists review_status text not null default 'none',
  add column if not exists proof_url text,
  add column if not exists proof_submitted_at timestamptz,
  add column if not exists reviewed_by uuid references auth.users(id) on delete set null,
  add column if not exists reviewed_at timestamptz,
  add column if not exists review_notes text,
  add column if not exists due_at timestamptz;

-- One-time backfill: existing rows keep working, but get a deadline and the
-- catalogue gets level gates based on difficulty/type.
update public.missions
set min_level = case
  when type = 'challenge' then 5
  when difficulty = 'hard' then 4
  when difficulty = 'medium' then 2
  else 1
end
where min_level = 1;

update public.user_missions um
set due_at = (um.assigned_date::timestamptz + (
  case m.type when 'weekly' then interval '7 days'
              when 'challenge' then interval '14 days'
              else interval '1 day' end))
from public.missions m
where um.mission_id = m.id and um.due_at is null;

-- Past assignments are not blocked retroactively: give them until tomorrow.
update public.user_missions
set due_at = now() + interval '1 day'
where due_at is not null and due_at < now() and status <> 'completed';

create index if not exists user_missions_review_idx
  on public.user_missions (review_status, request_status) where status <> 'completed';

-- ---------------------------------------------------------------------------
-- 2) Request to accept a weekly/challenge mission (admin must approve)
-- ---------------------------------------------------------------------------
create or replace function public.request_mission_approval(p_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_xp int;
  v_level int;
  v_min int;
  v_type text;
  v_row public.user_missions;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select m.min_level, m.type into v_min, v_type
  from public.missions m where m.id = p_mission_id;
  if not found then
    raise exception 'المهمة غير موجودة' using errcode = 'P0002';
  end if;

  if v_type = 'daily' then
    raise exception 'المهام اليومية تُعيَّن تلقائياً ولا تحتاج موافقة';
  end if;

  select greatest(coalesce(xp, 0), 0) into v_xp
  from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < v_min then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  insert into public.user_missions (user_id, mission_id, status, request_status, assigned_date)
  values (v_user, p_mission_id, 'pending', 'pending', current_date)
  on conflict (user_id, mission_id, assigned_date) do update
    set request_status = case
          when public.user_missions.review_status = 'approved' then 'approved'
          else 'pending' end
  returning * into v_row;

  return jsonb_build_object(
    'success', true,
    'id', v_row.id,
    'requestStatus', v_row.request_status,
    'message', 'تم إرسال الطلب للموافقة'
  );
end;
$fn$;

revoke all on function public.request_mission_approval(uuid) from public, anon;
grant execute on function public.request_mission_approval(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3) Admin: approve / reject an acceptance request
-- ---------------------------------------------------------------------------
create or replace function public.admin_review_mission_request(
  p_user_mission_id uuid,
  p_approve boolean,
  p_reason text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_row public.user_missions;
  v_type text;
  v_interval interval;
begin
  if coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'Admin only' using errcode = '42501';
  end if;

  select * into v_row from public.user_missions where id = p_user_mission_id;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;
  if v_row.request_status <> 'pending' then
    raise exception 'تم مراجعة هذا الطلب بالفعل';
  end if;

  select m.type into v_type from public.missions m where m.id = v_row.mission_id;
  v_interval := case v_type when 'weekly' then interval '7 days'
                            when 'challenge' then interval '14 days'
                            else interval '1 day' end;

  if coalesce(p_approve, false) then
    update public.user_missions
    set request_status = 'approved',
        due_at = now() + v_interval,
        review_notes = null
    where id = p_user_mission_id;
  else
    update public.user_missions
    set request_status = 'rejected',
        review_notes = nullif(btrim(coalesce(p_reason, '')), '')
    where id = p_user_mission_id;
  end if;

  return jsonb_build_object('success', true, 'approved', coalesce(p_approve, false));
end;
$fn$;

revoke all on function public.admin_review_mission_request(uuid, boolean, text) from public, anon;
grant execute on function public.admin_review_mission_request(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 4) Start a mission (server validates approval, level and deadline)
-- ---------------------------------------------------------------------------
create or replace function public.start_mission(p_user_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_row public.user_missions;
  v_min int;
  v_xp int;
  v_level int;
begin
  if v_user is null then raise exception 'Not authenticated' using errcode = '42501'; end if;

  select * into v_row from public.user_missions where id = p_user_mission_id and user_id = v_user;
  if not found then raise exception 'المهمة غير موجودة' using errcode = 'P0002'; end if;

  if v_row.request_status = 'pending' then
    raise exception 'المهمة في انتظار موافقة الأدمن';
  elsif v_row.request_status = 'rejected' then
    raise exception 'تم رفض طلب قبول هذه المهمة';
  end if;

  if v_row.status = 'completed' then return jsonb_build_object('success', true, 'alreadyCompleted', true); end if;
  if v_row.status = 'in_progress' then return jsonb_build_object('success', true, 'alreadyStarted', true); end if;

  if v_row.due_at is not null and now() > v_row.due_at then
    update public.user_missions set status = 'expired' where id = p_user_mission_id;
    raise exception 'انتهت مهلة هذه المهمة';
  end if;

  select m.min_level into v_min from public.missions m where m.id = v_row.mission_id;
  select greatest(coalesce(xp, 0), 0) into v_xp from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < coalesce(v_min, 1) then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  update public.user_missions
  set status = 'in_progress', started_at = now()
  where id = p_user_mission_id;

  return jsonb_build_object('success', true, 'startedAt', now());
end;
$fn$;

revoke all on function public.start_mission(uuid) from public, anon;
grant execute on function public.start_mission(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 5) Submit proof with strict automatic verification
-- ---------------------------------------------------------------------------
create or replace function public.submit_mission_proof(
  p_user_mission_id uuid,
  p_note text,
  p_proof_url text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_row public.user_missions;
  v_duration int;
  v_episode uuid;
  v_ep_duration int;
  v_credited bigint;
  v_history int;
  v_required_listen int;
  v_required_minutes int;
  v_elapsed_minutes int;
  v_note text := btrim(coalesce(p_note, ''));
begin
  if v_user is null then raise exception 'Not authenticated' using errcode = '42501'; end if;

  select * into v_row from public.user_missions where id = p_user_mission_id and user_id = v_user;
  if not found then raise exception 'المهمة غير موجودة' using errcode = 'P0002'; end if;

  if char_length(v_note) < 10 then
    raise exception 'اكتب إثباتاً واضحاً (١٠ أحرف على الأقل) قبل الإرسال';
  end if;

  if v_row.request_status = 'pending' then
    raise exception 'المهمة في انتظار موافقة الأدمن';
  elsif v_row.request_status = 'rejected' then
    raise exception 'تم رفض طلب قبول هذه المهمة';
  end if;

  if v_row.status = 'completed' then raise exception 'المهمة مكتملة بالفعل'; end if;
  if v_row.status <> 'in_progress' then raise exception 'ابدأ المهمة أولاً'; end if;
  if v_row.review_status = 'pending' then raise exception 'الإثبات مرسل وينتظر المراجعة'; end if;

  if v_row.due_at is not null and now() > v_row.due_at then
    update public.user_missions set status = 'expired' where id = p_user_mission_id;
    raise exception 'انتهت مهلة هذه المهمة';
  end if;

  select m.duration_minutes, m.linked_episode_id into v_duration, v_episode
  from public.missions m where m.id = v_row.mission_id;

  v_duration := greatest(coalesce(v_duration, 0), 1);
  v_required_minutes := greatest(1, ceil(v_duration::numeric * 0.25)::int);
  v_elapsed_minutes := floor(extract(epoch from (now() - coalesce(v_row.started_at, now()))) / 60)::int;

  if v_elapsed_minutes < v_required_minutes then
    raise exception 'التحقق التلقائي: لازم يمر % دقيقة على الأقل من بداية المهمة (مرّت % دقيقة)',
      v_required_minutes, greatest(v_elapsed_minutes, 0);
  end if;

  if v_episode is not null then
    select coalesce(sum(greatest(seconds, 0)), 0) into v_credited
    from public.listening_sessions
    where user_id = v_user and episode_id = v_episode;

    select coalesce(greatest(progress_seconds, 0), 0) into v_history
    from public.listening_history
    where user_id = v_user and episode_id = v_episode;

    v_credited := greatest(v_credited, coalesce(v_history, 0));
    select duration_seconds into v_ep_duration from public.episodes where id = v_episode;

    v_required_listen := greatest(20, floor(
      least(
        case when coalesce(v_ep_duration, 0) > 0 then v_ep_duration::numeric else v_duration::numeric * 60 end,
        v_duration::numeric * 60
      ) * 0.4)::int);

    if v_credited < v_required_listen then
      raise exception 'التحقق التلقائي: استمعت % ثانية من الحلقة المرتبطة والحد الأدنى % ثانية',
        v_credited, v_required_listen;
    end if;
  else
    v_credited := 0;
    v_required_listen := 0;
  end if;

  update public.user_missions
  set notes = v_note,
      proof_url = nullif(btrim(coalesce(p_proof_url, '')), ''),
      proof_submitted_at = now(),
      review_status = 'pending',
      review_notes = null
  where id = p_user_mission_id;

  return jsonb_build_object(
    'success', true,
    'reviewStatus', 'pending',
    'verification', jsonb_build_object(
      'elapsedMinutes', v_elapsed_minutes,
      'requiredMinutes', v_required_minutes,
      'listenedSeconds', v_credited,
      'requiredListenSeconds', v_required_listen
    )
  );
end;
$fn$;

revoke all on function public.submit_mission_proof(uuid, text, text) from public, anon;
grant execute on function public.submit_mission_proof(uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 6) Admin queue + final approval / rejection (XP paid here only)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_mission_reviews()
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_result jsonb;
begin
  if coalesce(public.admin_is_admin(), false) is not true then
    raise exception 'Admin only' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'requests', coalesce((
      select jsonb_agg(x order by x->>'createdAt' desc)
      from (
        select jsonb_build_object(
          'id', um.id,
          'userId', um.user_id,
          'userName', coalesce(p.name, ''),
          'userEmail', coalesce(u.email, ''),
          'title', m.title,
          'difficulty', m.difficulty,
          'xpReward', m.xp_reward,
          'minLevel', m.min_level,
          'type', m.type,
          'reason', um.review_notes,
          'createdAt', um.created_at
        ) as x
        from public.user_missions um
        join public.missions m on m.id = um.mission_id
        left join public.profiles p on p.id = um.user_id
        left join auth.users u on u.id = um.user_id
        where um.request_status = 'pending' and um.status <> 'completed'
      ) s
    ), '[]'::jsonb),
    'submissions', coalesce((
      select jsonb_agg(x order by x->>'submittedAt' desc)
      from (
        select jsonb_build_object(
          'id', um.id,
          'userId', um.user_id,
          'userName', coalesce(p.name, ''),
          'userEmail', coalesce(u.email, ''),
          'title', m.title,
          'difficulty', m.difficulty,
          'xpReward', m.xp_reward,
          'type', m.type,
          'proofNote', um.notes,
          'proofUrl', um.proof_url,
          'submittedAt', um.proof_submitted_at,
          'startedAt', um.started_at,
          'dueAt', um.due_at
        ) as x
        from public.user_missions um
        join public.missions m on m.id = um.mission_id
        left join public.profiles p on p.id = um.user_id
        left join auth.users u on u.id = um.user_id
        where um.review_status = 'pending' and um.status = 'in_progress'
      ) s
    ), '[]'::jsonb)
  ) into v_result;

  return v_result;
end;
$fn$;

revoke all on function public.admin_list_mission_reviews() from public, anon;
grant execute on function public.admin_list_mission_reviews() to authenticated;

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
  v_level int;
  v_total_xp int;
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

    -- XP + level, atomically, from one source of truth.
    select greatest(coalesce(xp, 0), 0) into v_total_xp
    from public.profiles where id = v_row.user_id;
    v_total_xp := v_total_xp + greatest(coalesce(v_xp, 0), 0);
    v_level := least(20, greatest(1, floor(v_total_xp::numeric / 50.0)::int + 1));

    update public.profiles set xp = v_total_xp, updated_at = now() where id = v_row.user_id;

    insert into public.user_stats (user_id, total_xp, level, updated_at)
    values (v_row.user_id, v_total_xp, v_level, now())
    on conflict (user_id) do update
      set total_xp = greatest(coalesce(public.user_stats.total_xp, 0), v_total_xp),
          level = greatest(coalesce(public.user_stats.level, 1), v_level),
          updated_at = now();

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
-- 7) Close the client-side bypass: only the RPCs may change mission state.
-- ---------------------------------------------------------------------------
revoke update on public.user_missions from authenticated, anon;

-- Verify in SQL Editor after running:
-- select request_status, review_status, count(*) from user_missions group by 1,2;
-- select * from admin_list_mission_reviews();

-- ============================================================
-- FILE: 20261127200000_notification_delivery_repair.sql
-- ============================================================

-- Repair for 20261127160100_professional_notifications.sql.
-- Earlier versions of that migration referenced notification columns that do
-- not exist, so its final admin_reset_user() statement could fail. This file
-- is safe to run on a fresh or partially migrated database.

alter table public.notification_settings
  add column if not exists timezone text not null default 'UTC',
  add column if not exists types_enabled text[] not null default
    '{tip,reminder,streak_lost,mission_assigned,mission_completed,achievement,new_episode,app_update,admin}',
  add column if not exists device_token text,
  add column if not exists push_platform text not null default 'web';

-- The digest Edge Function needs full service_role access to these tables.
grant all on table public.notification_settings to service_role;
grant all on table public.notifications to service_role;

alter table public.notification_settings
  drop constraint if exists notification_settings_reminder_time_check;
alter table public.notification_settings
  add constraint notification_settings_reminder_time_check
  check (reminder_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$');

create table if not exists public.app_secrets (
  name text primary key,
  value text not null,
  updated_at timestamptz not null default now()
);
alter table public.app_secrets enable row level security;
revoke all on table public.app_secrets from anon, authenticated;
grant all on table public.app_secrets to service_role;

create or replace function public.admin_reset_user(p_user_id uuid)
returns jsonb
language plpgsql
security definer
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

-- Verify with:
--   select user_id, reminder_time, timezone, push_platform,
--          coalesce(array_length(types_enabled, 1), 0) as types
--   from public.notification_settings limit 5;

-- ============================================================
-- FILE: 20261127210000_notification_producers_and_reminder_sync.sql
-- ============================================================

-- Keep the daily reminder time consistent everywhere, and make every
-- notification producer respect the user's per-type choices.

-- notification_settings.reminder_time is the canonical value used by the
-- scheduled digest. profiles.reminder_time stays as a mirrored preference for
-- the profile/onboarding forms.
create or replace function public.sync_reminder_time()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  if tg_table_name = 'notification_settings' then
    update public.profiles
       set reminder_time = new.reminder_time
     where id = new.user_id
       and reminder_time is distinct from new.reminder_time;
  else
    insert into public.notification_settings (user_id, reminder_time)
    values (new.id, coalesce(new.reminder_time, '08:00'))
    on conflict (user_id) do update
      set reminder_time = excluded.reminder_time
    where public.notification_settings.reminder_time is distinct from excluded.reminder_time;
  end if;
  return null;
end;
$fn$;

revoke all on function public.sync_reminder_time() from public, anon;

drop trigger if exists sync_reminder_time_from_settings on public.notification_settings;
create trigger sync_reminder_time_from_settings
  after insert or update of reminder_time on public.notification_settings
  for each row execute function public.sync_reminder_time();

drop trigger if exists sync_reminder_time_from_profile on public.profiles;
create trigger sync_reminder_time_from_profile
  after insert or update of reminder_time on public.profiles
  for each row execute function public.sync_reminder_time();

-- Admin notifications must honour the same per-type switches as every other
-- producer. Users without a settings row keep the previous default (all on).
create or replace function public.admin_send_notification(
  p_user_id uuid, p_title text, p_body text, p_link text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  if p_title is null or btrim(p_title) = '' then
    raise exception 'العنوان مطلوب';
  end if;

  if exists (
    select 1 from public.notification_settings s
    where s.user_id = p_user_id
      and not (coalesce(s.types_enabled, '{}'::text[]) @> array['admin']::text[])
  ) then
    return jsonb_build_object('success', true, 'sent', 0, 'reason', 'disabled');
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, 'admin', left(p_title, 200), left(coalesce(p_body, ''), 1000), p_link);

  return jsonb_build_object('success', true, 'sent', 1);
end;
$fn$;

create or replace function public.admin_broadcast_notification(
  p_title text, p_body text, p_link text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare v_count int;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  if p_title is null or btrim(p_title) = '' then
    raise exception 'العنوان مطلوب';
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  select u.id, 'admin', left(p_title, 200), left(coalesce(p_body, ''), 1000), p_link
  from auth.users u
  where not exists (
    select 1 from public.notification_settings s
    where s.user_id = u.id
      and not (coalesce(s.types_enabled, '{}'::text[]) @> array['admin']::text[])
  );

  get diagnostics v_count = row_count;
  return jsonb_build_object('success', true, 'sent', v_count);
end;
$fn$;

-- New episodes notify followers of the podcast's host.
create or replace function public.notify_new_episode()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_host_id uuid;
  v_host_name text;
  v_podcast_title text;
  v_follower record;
begin
  select p.host_id, p.title
    into v_host_id, v_podcast_title
    from public.podcasts p
   where p.id = new.podcast_id;

  if v_host_id is null then
    return null;
  end if;

  select name_ar into v_host_name from public.hosts where id = v_host_id;

  for v_follower in
    select user_id from public.host_follows where host_id = v_host_id
  loop
    perform public.create_notification_event(
      v_follower.user_id,
      'new_episode',
      'حلقة جديدة من ' || coalesce(v_host_name, v_podcast_title, 'سدى'),
      coalesce(new.title, ''),
      '/podcasts/' || new.podcast_id::text
    );
  end loop;

  return null;
end;
$fn$;

drop trigger if exists notify_new_episode_trigger on public.episodes;
create trigger notify_new_episode_trigger
  after insert on public.episodes
  for each row execute function public.notify_new_episode();

-- ============================================================
-- FILE: 20261127220000_listening_completion_backfill.sql
-- ============================================================

-- Some clients (old APK builds, browser tabs and external media controls)
-- wrote listening_history.progress_seconds directly without ever setting
-- `completed`. The home card therefore showed 0 even after a listener had
-- finished several episodes.
--
-- Keep the 90% rule authoritative in the database and repair the rows that
-- already crossed it. This only changes the sticky UI completion flag; it does
-- not credit XP or listening time (those stay in the append-only ledger).

create or replace function public.sync_listening_completion()
returns trigger
language plpgsql
set search_path = public, auth, pg_temp
as $fn$
declare
  v_duration integer;
begin
  select e.duration_seconds into v_duration
  from public.episodes e
  where e.id = new.episode_id;

  if coalesce(v_duration, 0) > 0
     and coalesce(new.progress_seconds, 0) >= floor(v_duration * 0.9)::integer then
    new.completed := true;
  end if;

  return new;
end;
$fn$;

drop trigger if exists listening_history_completion on public.listening_history;
create trigger listening_history_completion
before insert or update of progress_seconds on public.listening_history
for each row execute function public.sync_listening_completion();

-- One-time repair for history already stored by those clients. Updating only
-- `completed` means neither the legacy-seconds trigger nor the XP ledger fires.
update public.listening_history lh
set completed = true
from public.episodes e
where e.id = lh.episode_id
  and coalesce(e.duration_seconds, 0) > 0
  and coalesce(lh.progress_seconds, 0) >= floor(e.duration_seconds * 0.9)::integer
  and coalesce(lh.completed, false) = false;

-- ============================================================
-- FILE: 20261127230000_reconcile_listening_stats.sql
-- ============================================================

-- A historical catch-up row was added to the listening ledger without the
-- matching user_stats update, so a user could see a different number in the
-- admin lifetime report (ledger) than in their own stats snapshot.
--
-- The ledger remains the source of truth. Re-run safely: only rows that differ
-- from the ledger sum are touched, and no XP is awarded (the hourly XP state
-- is driven by new non-legacy ledger inserts, not by this repair).

update public.user_stats s
set total_listening_seconds = coalesce((
  select sum(greatest(ls.seconds, 0))::bigint
  from public.listening_sessions ls
  where ls.user_id = s.user_id
), 0)::int,
    updated_at = now()
where s.total_listening_seconds is distinct from coalesce((
  select sum(greatest(ls.seconds, 0))::bigint
  from public.listening_sessions ls
  where ls.user_id = s.user_id
), 0)::int;

-- ============================================================
-- FILE: 20261127240000_fix_listening_minute_remainder.sql
-- ============================================================

-- The canonical listening RPC updated listening_minute_remainder in two steps:
--   UPDATE SET remainder = remainder + v_seconds;  -- can become >= 60
--   UPDATE SET remainder = v_acc % 60;
-- The table has CHECK (remainder >= 0 AND remainder < 60), so the first UPDATE
-- failed whenever a save crossed a minute boundary (e.g. 55 + 30 = 85). The
-- whole RPC then rolled back: the seconds were not credited and the resume
-- position was not saved. This looked like "listening stopped counting".
--
-- Compute the total in memory and write only the reduced value, exactly like
-- the hourly XP remainder already does.

create or replace function public.record_listening_progress(
  p_episode_id uuid,
  p_position_seconds integer,
  p_listened_seconds integer,
  p_completed boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_position int := greatest(coalesce(p_position_seconds, 0), 0);
  v_seconds int := greatest(coalesce(p_listened_seconds, 0), 0);
  v_done boolean := coalesce(p_completed, false);
  v_category uuid;
  v_old_remainder int;
  v_total int;
  v_minutes int;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if not exists (select 1 from public.episodes where id = p_episode_id) then
    return jsonb_build_object('success', false, 'reason', 'unknown episode');
  end if;

  -- The legacy-credit trigger must skip this write: the exact delta is added
  -- to the ledger explicitly below. The setting lasts only for this transaction.
  perform set_config('app.listening_rpc', 'on', true);

  insert into public.listening_history (user_id, episode_id, progress_seconds, completed, updated_at)
  values (v_user, p_episode_id, v_position, v_done, now())
  on conflict (user_id, episode_id) do update
    set progress_seconds = greatest(public.listening_history.progress_seconds, excluded.progress_seconds),
        completed = public.listening_history.completed or excluded.completed,
        updated_at = now();

  if v_seconds > 0 then
    select p.category_id into v_category
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where e.id = p_episode_id;

    -- Append-only audit trail. This is what admin reads, so a stale client
    -- cannot roll the number backwards.
    insert into public.listening_sessions (user_id, episode_id, seconds, category_id, is_legacy)
    values (v_user, p_episode_id, v_seconds, v_category, false);

    -- Atomic increment for every other screen that reads user_stats.
    insert into public.user_stats (user_id, total_listening_seconds, updated_at)
    values (v_user, v_seconds, now())
    on conflict (user_id) do update
      set total_listening_seconds = greatest(coalesce(public.user_stats.total_listening_seconds, 0), 0) + v_seconds,
          updated_at = now();

    if v_category is not null then
      insert into public.category_progress (user_id, category_id, xp, missions_completed, minutes_listened)
      values (v_user, v_category, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      insert into public.listening_minute_remainder (user_id, category_id, remainder)
      values (v_user, v_category, 0)
      on conflict (user_id, category_id) do nothing;

      -- Lock the row so concurrent 5-second saves cannot lose a delta, and
      -- write only the reduced value so the CHECK constraint is never violated
      -- by an intermediate remainder >= 60.
      select remainder into v_old_remainder
      from public.listening_minute_remainder
      where user_id = v_user and category_id = v_category
      for update;

      v_total := coalesce(v_old_remainder, 0) + v_seconds;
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
  end if;

  return jsonb_build_object('success', true, 'creditedSeconds', v_seconds);
end;
$fn$;

revoke all on function public.record_listening_progress(uuid, integer, integer, boolean) from public, anon;
grant execute on function public.record_listening_progress(uuid, integer, integer, boolean) to authenticated, service_role;

-- ============================================================
-- FILE: 20261127260000_unify_user_stats_baseline.sql
-- ============================================================

-- Every account must start from the same baseline as the admin account:
-- a real user_stats row with zero listening / zero XP / level 1, then real
-- increments from ledgers, missions and XP RPCs. Before this migration,
-- accounts created after a certain date had no user_stats row at all, so the
-- UI showed null activity instead of zero.
create or replace function public.ensure_user_stats_for_user()
returns trigger
language plpgsql
security definer
set search_path = 'public'
as $$
begin
  insert into public.user_stats (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_user_stats on auth.users;
create trigger on_auth_user_created_user_stats
after insert on auth.users
for each row execute function public.ensure_user_stats_for_user();

-- Backfill accounts that were created before the trigger existed.
insert into public.user_stats (user_id)
select p.id
from public.profiles p
left join public.user_stats s on s.user_id = p.id
where s.user_id is null
on conflict (user_id) do nothing;

-- Legacy marker rows with no episode and zero seconds never represented any
-- listening. Leaving them made those accounts show a false "session" count.
delete from public.listening_sessions
where coalesce(seconds, 0) = 0
  and episode_id is null
  and is_legacy is true;

-- ============================================================
-- FILE: 20261127270000_professional_activity_feed.sql
-- ============================================================

-- One canonical, second-by-second listening ledger now feeds every screen.
-- Activity used to be assembled from `listening_history.updated_at`, which is
-- only a resume cursor: seeking or replaying a saved position changed it even
-- when nobody listened. These functions read `listening_sessions` (the append-
-- only ledger written by `record_listening_progress`) and every other real
-- user action, so the admin "النشاط" tab and the user's own activity show the
-- same professional record.

create index if not exists idx_listening_sessions_created_at
  on public.listening_sessions (created_at desc);
create index if not exists idx_listening_sessions_user_created
  on public.listening_sessions (user_id, created_at desc);
create index if not exists idx_favorites_user_created
  on public.favorites (user_id, created_at desc);
create index if not exists idx_journal_user_created
  on public.journal_entries (user_id, created_at desc);
create index if not exists idx_wheel_spins_user_created
  on public.wheel_spins (user_id, created_at desc);
create index if not exists idx_host_follows_user_created
  on public.host_follows (user_id, created_at desc);
create index if not exists idx_episode_favorites_user_created
  on public.episode_favorites (user_id, created_at desc);
create index if not exists idx_episode_bookmarks_user_created
  on public.episode_bookmarks (user_id, created_at desc);
create index if not exists idx_episode_notes_user_created
  on public.episode_notes (user_id, created_at desc);
create index if not exists idx_life_wheel_user_created
  on public.life_wheel_assessments (user_id, created_at desc);
create index if not exists idx_path_enrollments_user_created
  on public.user_path_enrollments (user_id, enrolled_at desc);
create index if not exists idx_achievements_user_unlocked
  on public.user_achievements (user_id, unlocked_at desc);

-- Every real action of one user, newest first. Listening is grouped per episode
-- per day so the per-second credits do not flood the feed.
create or replace function public.get_user_activity_feed(
  p_user_id uuid default auth.uid(),
  p_limit integer default 20
)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $$
declare
  v_uid uuid := coalesce(p_user_id, auth.uid());
  v_is_admin boolean := false;
  v_result jsonb;
begin
  if v_uid is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;
  if v_uid <> auth.uid() then
    select public.admin_is_admin() into v_is_admin;
    if not coalesce(v_is_admin, false) then
      raise exception 'Not allowed' using errcode = '42501';
    end if;
  end if;

  with events as (
    select 'listen'::text as type, 'استماع حلقة'::text as label,
           coalesce(e.title, 'حلقة') as item,
           sum(greatest(s.seconds, 0))::integer as amount,
           max(s.created_at) as at
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    where s.user_id = v_uid and s.seconds > 0
    group by date_trunc('day', s.created_at), e.title

    union all
    select 'mission', 'مهمة مكتملة', m.title, null::integer, um.completed_at
    from public.user_missions um
    join public.missions m on m.id = um.mission_id
    where um.user_id = v_uid and um.completed_at is not null

    union all
    select 'favorite', 'مفضلة', p.title, null::integer, f.created_at
    from public.favorites f
    join public.podcasts p on p.id = f.podcast_id
    where f.user_id = v_uid

    union all
    select 'episode_favorite', 'حلقة مفضلة', e.title, null::integer, f.created_at
    from public.episode_favorites f
    join public.episodes e on e.id = f.episode_id
    where f.user_id = v_uid

    union all
    select 'bookmark', 'علامة استماع', e.title, f.timestamp_seconds::integer, f.created_at
    from public.episode_bookmarks f
    join public.episodes e on e.id = f.episode_id
    where f.user_id = v_uid

    union all
    select 'note', 'ملاحظة على حلقة', e.title, null::integer, n.created_at
    from public.episode_notes n
    join public.episodes e on e.id = n.episode_id
    where n.user_id = v_uid

    union all
    select 'journal', 'تسجيل يوميات', coalesce(nullif(j.entry_date::text, ''), 'تأمل يومي'), null::integer, j.created_at
    from public.journal_entries j
    where j.user_id = v_uid

    union all
    select 'wheel', 'دوران عجلة الحياة', coalesce(w.reward_detail, w.reward_type), w.reward_amount::integer, w.created_at
    from public.wheel_spins w
    where w.user_id = v_uid

    union all
    select 'follow', 'متابعة مقدم', h.name_ar, null::integer, f.created_at
    from public.host_follows f
    join public.hosts h on h.id = f.host_id
    where f.user_id = v_uid

    union all
    select 'assessment', 'تقييم عجلة الحياة', 'تقييم جديد', null::integer, a.created_at
    from public.life_wheel_assessments a
    where a.user_id = v_uid

    union all
    select 'path', 'مسار تعليمي', lp.title, null::integer, pe.enrolled_at
    from public.user_path_enrollments pe
    join public.learning_paths lp on lp.id = pe.path_id
    where pe.user_id = v_uid

    union all
    select 'path_step', 'خطوة في مسار', ls.title, null::integer, ps.completed_at
    from public.user_path_step_progress ps
    join public.learning_path_steps ls on ls.id = ps.step_id
    where ps.user_id = v_uid and ps.completed_at is not null

    union all
    select 'achievement', 'إنجاز جديد', coalesce(a.achievement_id, 'إنجاز'), null::integer, a.unlocked_at
    from public.user_achievements a
    where a.user_id = v_uid

    union all
    select 'signup', 'حساب جديد', 'بدأ رحلته في سدى', null::integer, p.created_at
    from public.profiles p
    where p.id = v_uid
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'type', type, 'label', label, 'item', item,
    'amount', coalesce(amount, 0), 'at', at
  ) order by at desc), '[]'::jsonb)
  into v_result
  from (select * from events order by at desc limit least(greatest(p_limit, 1), 100)) top_events;

  return v_result;
end;
$$;

-- Admin dashboard activity: real listening ledger + all user actions.
create or replace function public.admin_get_professional_activity()
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $$
declare
  v_activity jsonb;
  v_recent jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  with days as (
    select generate_series(current_date - interval '29 days', current_date, interval '1 day')::date as day
  ),
  listened as (
    select created_at::date as day, count(distinct (user_id, episode_id)) as c
    from public.listening_sessions
    where seconds > 0
    group by 1
  ),
  completed as (
    select completed_at::date as day, count(*) as c
    from public.user_missions
    where completed_at is not null
    group by 1
  ),
  act as (
    select at::date as day, count(distinct user_id) as c
    from (
      select user_id, created_at as at from public.listening_sessions where seconds > 0
      union all select user_id, completed_at from public.user_missions where completed_at is not null
      union all select user_id, created_at from public.journal_entries
      union all select user_id, created_at from public.favorites
      union all select user_id, created_at from public.episode_favorites
      union all select user_id, created_at from public.episode_notes
      union all select user_id, created_at from public.wheel_spins
      union all select user_id, created_at from public.host_follows
      union all select user_id, created_at from public.life_wheel_assessments
      union all select user_id, enrolled_at from public.user_path_enrollments
      union all select user_id, unlocked_at from public.user_achievements
      union all select id as user_id, created_at from public.profiles
    ) e
    where at is not null
    group by 1
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'day', to_char(d.day, 'YYYY-MM-DD'),
    'label', to_char(d.day, 'DD/MM'),
    'listens', coalesce(li.c, 0),
    'missions', coalesce(co.c, 0),
    'activeUsers', coalesce(ac.c, 0)
  ) order by d.day), '[]'::jsonb)
  into v_activity
  from days d
  left join listened li on li.day = d.day
  left join completed co on co.day = d.day
  left join act ac on ac.day = d.day;

  with users as (
    select p.id,
           coalesce(nullif(btrim(coalesce(p.name, '')), ''), split_part(u.email, '@', 1)) as name,
           u.email
    from public.profiles p join auth.users u on u.id = p.id
  ),
  events as (
    select 'listen'::text as type, 'استماع حلقة'::text as label,
           coalesce(e.title, 'حلقة') as item,
           sum(greatest(s.seconds, 0))::integer as amount,
           max(s.created_at) as at, s.user_id
    from public.listening_sessions s
    left join public.episodes e on e.id = s.episode_id
    where s.seconds > 0
    group by date_trunc('day', s.created_at), e.title, s.user_id

    union all
    select 'mission', 'مهمة مكتملة', m.title, null::integer, um.completed_at, um.user_id
    from public.user_missions um join public.missions m on m.id = um.mission_id
    where um.completed_at is not null

    union all
    select 'favorite', 'مفضلة', p.title, null::integer, f.created_at, f.user_id
    from public.favorites f join public.podcasts p on p.id = f.podcast_id

    union all
    select 'episode_favorite', 'حلقة مفضلة', e.title, null::integer, f.created_at, f.user_id
    from public.episode_favorites f join public.episodes e on e.id = f.episode_id

    union all
    select 'bookmark', 'علامة استماع', e.title, f.timestamp_seconds::integer, f.created_at, f.user_id
    from public.episode_bookmarks f join public.episodes e on e.id = f.episode_id

    union all
    select 'note', 'ملاحظة على حلقة', e.title, null::integer, n.created_at, n.user_id
    from public.episode_notes n join public.episodes e on e.id = n.episode_id

    union all
    select 'journal', 'تسجيل يوميات', 'تأمل يومي', null::integer, j.created_at, j.user_id
    from public.journal_entries j

    union all
    select 'wheel', 'دوران عجلة الحياة', coalesce(w.reward_detail, w.reward_type), w.reward_amount::integer, w.created_at, w.user_id
    from public.wheel_spins w

    union all
    select 'follow', 'متابعة مقدم', h.name_ar, null::integer, f.created_at, f.user_id
    from public.host_follows f join public.hosts h on h.id = f.host_id

    union all
    select 'assessment', 'تقييم عجلة الحياة', 'تقييم جديد', null::integer, a.created_at, a.user_id
    from public.life_wheel_assessments a

    union all
    select 'path', 'مسار تعليمي', lp.title, null::integer, pe.enrolled_at, pe.user_id
    from public.user_path_enrollments pe join public.learning_paths lp on lp.id = pe.path_id

    union all
    select 'path_step', 'خطوة في مسار', ls.title, null::integer, ps.completed_at, ps.user_id
    from public.user_path_step_progress ps join public.learning_path_steps ls on ls.id = ps.step_id
    where ps.completed_at is not null

    union all
    select 'achievement', 'إنجاز جديد', coalesce(a.achievement_id, 'إنجاز'), null::integer, a.unlocked_at, a.user_id
    from public.user_achievements a

    union all
    select 'signup', 'حساب جديد', u.email, null::integer, u.created_at, u.id
    from auth.users u
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'type', ev.type, 'label', ev.label, 'item', ev.item,
    'amount', coalesce(ev.amount, 0),
    'name', us.name, 'email', us.email, 'at', ev.at
  ) order by ev.at desc), '[]'::jsonb)
  into v_recent
  from (
    select * from events order by at desc limit 50
  ) ev
  join users us on us.id = ev.user_id;

  return jsonb_build_object('activity', v_activity, 'recentActivity', v_recent);
end;
$$;

-- Drop-in replacement for the admin dashboard: same payload, but the activity
-- chart and the event feed now come from the canonical ledger.
create or replace function public.admin_get_dashboard_pro()
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $$
declare
  v_dashboard jsonb;
  v_activity jsonb;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  v_dashboard := public.admin_get_dashboard_with_listening();
  v_activity := public.admin_get_professional_activity();

  return v_dashboard || jsonb_build_object(
    'activity', coalesce(v_activity -> 'activity', v_dashboard -> 'activity'),
    'recentActivity', coalesce(v_activity -> 'recentActivity', v_dashboard -> 'recentActivity')
  );
end;
$$;

grant execute on function public.get_user_activity_feed(uuid, integer) to authenticated;
grant execute on function public.admin_get_professional_activity() to authenticated;
grant execute on function public.admin_get_dashboard_pro() to authenticated;

-- ============================================================
-- FILE: 20261128000000_evidence_learning_expansion.sql
-- ============================================================

-- Evidence-based learning-path expansion
-- Adds 8 curated multi-stage paths (9 steps each), 20 linked missions,
-- and evidence/source metadata on paths and steps.
-- Safe to re-run: every row uses a fixed UUID with ON CONFLICT DO UPDATE.
-- All podcast/episode IDs below were verified against the live catalogue.

begin;

-- 1. Evidence metadata columns ------------------------------------------------
alter table learning_paths
  add column if not exists evidence_summary text;

alter table learning_path_steps
  add column if not exists evidence_text text,
  add column if not exists source_label text,
  add column if not exists source_url text;

-- 2. New missions, every one tied to a real episode ---------------------------
insert into missions
  (id, title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id, min_level)
values
  ('c2000000-0000-4000-8000-000000000101', 'امشِ ١٠ دقائق بعد الوجبة',
   'مشي خفيف بعد الأكل يساعد على تنظيم سكر الدم. النشاط المعتدل جزء أساسي من إرشادات الصحة العالمية.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'easy', 50, 10, 'daily',
   '66ec23de-50f3-4a56-9e8c-38af942e8fa5', 1),
  ('c2000000-0000-4000-8000-000000000102', 'اشرب الماء بوعي: ست خطوات عملية',
   'اجعل الماء مشروبك الأساسي بدلاً من المشروبات السكرية، ووزّع الشرب على اليوم كله.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'easy', 45, 8, 'daily',
   'bcb2b5a4-5f00-4ca9-8ca9-28e309173659', 1),
  ('c2000000-0000-4000-8000-000000000103', 'نوم منتظم ٧ أيام: ثبّت موعدك',
   'التزام موعد نوم ثابت، حتى في نهاية الأسبوع، يقوّي إيقاع الساعة البيولوجية ويحسّن جودة النوم.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'medium', 120, 30, 'weekly',
   '2b9f0814-0ede-47a3-b15a-9d278715ce03', 2),
  ('c2000000-0000-4000-8000-000000000104', 'غذِّ جسمك بالدليل: وجبة متوازنة',
   'ابنِ وجبتك من تنوع مصادر النباتات والبروتين والحبوب الكاملة، وقلّل السكر والملح والدهون المشبعة.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'medium', 80, 15, 'daily',
   'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566', 2),
  ('c2000000-0000-4000-8000-000000000105', 'افهم الكربوهيدرات بدل أن تتجنبها',
   'جودة الكربوهيدرات أهم من إلغائها: اختر الحبوب الكاملة والبقول والفواكه على حساب السكر المضاف.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 'medium', 70, 12, 'daily',
   '41d0feb2-1b5b-40c7-a6cc-476b06430398', 2),
  ('c2000000-0000-4000-8000-000000000106', 'تمرين تنفّص عند أول إحساس بالتوتر',
   'بطّئ زفيرك لدقيقة أو دقيقتين؛ التنفس البطيء يساعد على تهدئة الاستجابة للتوتر.',
   'eb96e956-ce53-4b46-83e1-7d151594c8da', 'easy', 40, 6, 'daily',
   '17eaefbc-39e9-4123-96ab-6fd7630cb448', 1),
  ('c2000000-0000-4000-8000-000000000107', 'أعد صياغة فكرة قلقة',
   'اكتب الفكرة التي تقلقك ثم صغها بصيغة أكثر واقعية؛ إعادة التأطير مهارة نفسية قابلة للتدرّب.',
   'eb96e956-ce53-4b46-83e1-7d151594c8da', 'easy', 40, 6, 'daily',
   'b9cb27d0-81f9-4da8-8d9a-540cb307ef92', 1),
  ('c2000000-0000-4000-8000-000000000108', 'امتنانك اليومي: ثلاث جمل',
   'دوّن ثلاثة أشياء محددة تشكرك على مرورها اليوم؛ تدوين الامتنان يمارسه العلاج النفسي الإيجابي.',
   'eb96e956-ce53-4b46-83e1-7d151594c8da', 'easy', 35, 5, 'daily',
   '57de00d0-ce51-403c-9de3-4cd7f90bb9b9', 1),
  ('c2000000-0000-4000-8000-000000000109', 'ضع حدّاً محترماً في علاقة',
   'عبّر عن حاجتك بوضوح وباحترام في موقف واحد هذا الأسبوع، واستمع لردّ الطرف الآخر.',
   'bf355132-0144-4e6c-a332-f8d4239f78f6', 'medium', 90, 15, 'weekly',
   'b0d938ad-5760-4896-85ba-8c354c792f5d', 2),
  ('c2000000-0000-4000-8000-000000000110', 'جلسة مذاكرة باسترجاع متباعد',
   'اقرأ فقرة واحدة ثم أغلق المصدر وحاول استخراج أفكارك؛ الاسترجاع النشط أقوى من إعادة القراءة.',
   'ed3c22c9-f929-4cb0-973f-d394fd812824', 'medium', 90, 25, 'daily',
   'd3956f2a-baec-45d4-80b8-430471e8bd86', 2),
  ('c2000000-0000-4000-8000-000000000111', 'لخّص ما تعلمته بلغتك',
   'بعد الحلقة، اكتب خمس أسطر تلخّص الفكرة الرئيسية دون النظر إلى الملاحظات.',
   'ed3c22c9-f929-4cb0-973f-d394fd812824', 'easy', 45, 10, 'daily',
   '7352ea63-211d-4c2b-9cae-225ed7221f00', 1),
  ('c2000000-0000-4000-8000-000000000112', 'راجع ملاحظاتك بعد ٢٤ ساعة',
   'مراجعة متباعدة في اليوم التالي تثبّت الأثر أطول من مراجعة فورية فقط.',
   'ed3c22c9-f929-4cb0-973f-d394fd812824', 'medium', 75, 15, 'weekly',
   'b57b6525-2c76-4c1b-b6f7-9c4cd799be5c', 2),
  ('c2000000-0000-4000-8000-000000000113', 'فعّل المصادقة الثنائية في حسابين',
   'طبّق المصادقة متعددة العوامل على حسابين مهمين؛ من توصيات معهد المعايير والتكنولوجيا الوطني.',
   '9f28d38d-5095-49d7-96c2-9d03c3914888', 'medium', 100, 20, 'challenge',
   '4aec010e-70d2-43c2-a998-a51ba7c1f110', 3),
  ('c2000000-0000-4000-8000-000000000114', 'راجع صلاحيات تطبيقاتك',
   'افحص تطبيقات هاتفك واسحب الصلاحيات التي لا يحتاجها فعلياً، خصوصاً الموقع والميكروفون.',
   '9f28d38d-5095-49d7-96c2-9d03c3914888', 'easy', 60, 10, 'daily',
   '98d5c113-9f47-47f0-b181-6cc930e68168', 2),
  ('c2000000-0000-4000-8000-000000000115', 'لا تشارك بيانات حساسة في رابط',
   'تحقّق من المصدر قبل إدخال بيانات أو تحميل ملف؛ التصيد يظل من أكثر الهجمات شيوعاً.',
   '9f28d38d-5095-49d7-96c2-9d03c3914888', 'medium', 80, 12, 'daily',
   '18a240fb-ee3f-4831-820b-83c73640916b', 2),
  ('c2000000-0000-4000-8000-000000000116', 'اطلب تغذية راجعة صادقة من زميل',
   'اسأل زميلاً عن نقطة قوة ونقطة تحسين في عملك، واكتب ما ستغيّره فعلياً.',
   '01d3d03f-d063-45c9-be17-b6005758de96', 'medium', 90, 20, 'weekly',
   '1fca7286-0075-42a7-9c85-cde18aab25a7', 2),
  ('c2000000-0000-4000-8000-000000000117', 'ابنِ بيئة عمل إيجابية بفكرة واحدة',
   'طبّق تغييراً صغيراً في فريقك (اعتراف عليني أو قناة أسئلة مفتوحة) وقيّم أثره بعد أسبوع.',
   '01d3d03f-d063-45c9-be17-b6005758de96', 'hard', 140, 30, 'challenge',
   'a21016a5-200e-47ef-a946-5c113c094c0f', 4),
  ('c2000000-0000-4000-8000-000000000118', 'دوّن ميزانية أسبوعك',
   'قسّم دخلك إلى احتياجات وادخار ورغبات، وراجع الأرقام في نهاية الأسبوع.',
   'b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8', 'medium', 90, 20, 'weekly',
   'c94ef0aa-6191-4258-a1cf-87be193e06fd', 2),
  ('c2000000-0000-4000-8000-000000000119', 'ادّخر ١٠٪ من دخلك',
   'حوّل جزءاً ثابتاً من الدخل إلى ادخار قبل الإنفاق، واستمر أربعة أسابيع متتالية.',
   'b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8', 'hard', 160, 30, 'challenge',
   'aa256341-edd5-43b7-bd73-23db01e63c0f', 4),
  ('c2000000-0000-4000-8000-000000000120', 'تدبّر آية واحدة واكتب معناها',
   'اختر آية من الحلقة، ثم اكتب معناها بلغتك وموقفاً تطبّقه فيه اليوم.',
   'b6393bd3-deea-403f-88af-f7ae0b34736c', 'easy', 45, 10, 'daily',
   'ff9a7fd3-b0e3-4137-8ce1-1bcdc4e30d22', 1)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  difficulty = excluded.difficulty,
  xp_reward = excluded.xp_reward,
  duration_minutes = excluded.duration_minutes,
  type = excluded.type,
  linked_episode_id = excluded.linked_episode_id,
  min_level = excluded.min_level;

-- 3. New paths ----------------------------------------------------------------
insert into learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values
  ('c1000003-0000-4000-8000-000000000001', 'علم النوم واستعادة الطاقة',
   'من وباء قلة النوم إلى روتين عملي: تعلّم كيف تحمي إيقاعك البيولوجي وتعالج الأرق بأساليب مُثبتة لا بالمنومات.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 6, 'beginner', '🌙',
   'مرتكز على إرشادات CDC وNHS للنوم، والعلاج السلوكي المعرفي للأرق (CBT-I) كخط أول للعلاج.'),
  ('c1000003-0000-4000-8000-000000000002', 'التغذية والصحة بالدليل لا بالخرافات',
   'افهم ملصق الطعام والكربوهيدرات والماء والسعرات، وابنِ نظاماً غذائياً مستدامةً بدل حميات قصيرة.',
   'daaed3b4-1584-4db8-b5a9-e38de540a6b1', 6, 'beginner', '🥗',
   'مرتكز على ورقة منظمة الصحة العالمية حول التغذية الصحية وإرشاداتها للنشاط البدني.'),
  ('c1000003-0000-4000-8000-000000000003', 'إدارة التوتر والقلق: مهارات مُثبتة',
   'سمِّ شعورك، أعد تأطير فكرتك، وتدرّب على التنفس والتعاطف مع الذات خطوة بخطوة.',
   'eb96e956-ce53-4b46-83e1-7d151594c8da', 6, 'beginner', '🧠',
   'مرتكز على منهج العلاج السلوكي المعرفي وتوصيات الجمعية الأمريكية لعلم النفس NHS للصحة النفسية.'),
  ('c1000003-0000-4000-8000-000000000004', 'التعلّم الفعّال والذاكرة القوية',
   'حوّل المذاكرة من إعادة قراءة إلى استرجاع نشط وتكرار متباعد، وتعلّم إدارة تشتّتك.',
   'ed3c22c9-f929-4cb0-973f-d394fd812824', 6, 'intermediate', '📚',
   'مرتكز على أبحاث الاسترجاع النشط والتكرار المتباعد المنشورة في دوريات علم النفس التربوي.'),
  ('c1000003-0000-4000-8000-000000000005', 'الأمن الرقمي والخصوصية',
   'من التصيد إلى صلاحيات التطبيقات: ابنِ عادات رقمية تحمي حساباتك وبياناتك اليومية.',
   '9f28d38d-5095-49d7-96c2-9d03c3914888', 8, 'intermediate', '🔐',
   'مرتكز على إرشادات NIST للأمن السيبراني وإطار الخصوصية الخاص بها.'),
  ('c1000003-0000-4000-8000-000000000006', 'القيادة وبيئة عمل إيجابية',
   'طوّر أسلوبك القيادي بالتغذية الراجعة والابتكار وبناء بيئة يشعر فيها الفريق بالأمان.',
   '01d3d03f-d063-45c9-be17-b6005758de96', 8, 'intermediate', '♟️',
   'مرتكز على أدبيات تطوير القيادة وتوصيات منظمة الصحة العالمية لبيئات العمل الصحية.'),
  ('c1000003-0000-4000-8000-000000000007', 'الوعي المالي وبناء الثروة',
   'من أول مبلغ تدّخره إلى خطة أزمات: نظّم ميزانيتك وافهم عاداتك المالية بعيداً عن الوعود السريعة.',
   'b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8', 8, 'beginner', '💰',
   'مرتكز على مبادئ الشمول المالي والتثقيف المالي التي تروّج لها مؤسسات التنمية الدولية.'),
  ('c1000003-0000-4000-8000-000000000008', 'التدبّر القرآني وطمأنينة القلب',
   'اقرأ بفهم لا بسرعة: تعلّم التدبّر، اربط الآية بيومك، واصنع روتيناً قرآنياً مستداماً.',
   'b6393bd3-deea-403f-88af-f7ae0b34736c', 6, 'beginner', '🕌',
   'مرتكز على مفهوم التدبّر القرآني، مع ربط أثره بالسكينة والصحة النفسية في إرشادات الصحة النفسية.')
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

-- 4. Curated steps (3 stages x 3 steps per path) ------------------------------
insert into learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url)
values
  -- Path 1: sleep ------------------------------------------------------------
  ('c1000003-0000-4000-8000-000000000101', 'c1000003-0000-4000-8000-000000000001', 1, 1,
   'قلة النوم: وباء صامت', 'استمع إلى حلقة تشرح أثر نقص النوم على يومك وصحتك.',
   'podcast', '2b9f0814-0ede-47a3-b15a-9d278715ce03', null, null, 20,
   'البالغون يحتاجون ٧ ساعات نوم فأكثر؛ نقصها المزمن يرتبط بضعف الانتباه والمزاج والمناعة.', 'CDC', 'https://www.cdc.gov/sleep/index.html'),
  ('c1000003-0000-4000-8000-000000000102', 'c1000003-0000-4000-8000-000000000001', 2, 1,
   'اجعل غرفتك مظلمة وباردة', 'هيّئ بيئة نوم تُقلّل الضوء والضجيج.',
   'tip', null, null, 'اخفض الإضاءة قبل النوم بثلاثين دقيقة، واجعل الغرفة باردة قليلاً.', 15,
   'الضوء يثبّط إفراز الميلاتونين؛ تقليل التعرّض له مساءً يساعد على الدخول في النوم.', 'CDC', 'https://www.cdc.gov/sleep/index.html'),
  ('c1000003-0000-4000-8000-000000000103', 'c1000003-0000-4000-8000-000000000001', 3, 1,
   'حين يسرقك القلق', 'تعرّف على علاقة القلق المستمر بالأرق.',
   'podcast', 'b9cb27d0-81f9-4da8-8d9a-540cb307ef92', null, null, 20,
   'العلاج السلوكي المعرفي للأرق (CBT-I) هو الخط الأول الموصى به قبل المنومات.', 'NHS', 'https://www.nhs.uk/live-well/sleep-and-tiredness/'),
  ('c1000003-0000-4000-8000-000000000104', 'c1000003-0000-4000-8000-000000000001', 4, 2,
   'التوتر والتمرين والنوم', 'افهم كيف يؤثر النشاط اليومي وتوقيته على نومك.',
   'podcast', '17eaefbc-39e9-4123-96ab-6fd7630cb448', null, null, 20,
   'النشاط المعتدل في النهار يحسّن النوم، لكن يُفضّل تجنّب التمرين القوي قبل النوم مباشرة.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('c1000003-0000-4000-8000-000000000105', 'c1000003-0000-4000-8000-000000000001', 5, 2,
   'ثبّت موعد نومك أسبوعاً', 'طبّق مهمة الأسبوع وسجّل التزامك.',
   'mission', null, 'c2000000-0000-4000-8000-000000000103', null, 30,
   'انتظام مواعيد النوم يقوّي الإيقاع اليومي ويقلّب صعوبة الاستيقاظ.', 'CDC', 'https://www.cdc.gov/sleep/index.html'),
  ('c1000003-0000-4000-8000-000000000106', 'c1000003-0000-4000-8000-000000000001', 6, 2,
   'قاعدة الشاشات قبل النوم', 'قلّل الضوء الساطع والشاشات في آخر ساعة.',
   'tip', null, null, 'استبدل الشاشة بكتاب ورقي أو حديث هادئ قبل النوم.', 15,
   'نظافة النوم تشمل تقليل الضوء الساطع والكافيين في الساعات الأخيرة.', 'Sleep Foundation', 'https://www.sleepfoundation.org/sleep-hygiene'),
  ('c1000003-0000-4000-8000-000000000107', 'c1000003-0000-4000-8000-000000000001', 7, 3,
   'الامتنان قبل النوم', 'جرّب تدوين ثلاثة أشياء إيجابية قبل النوم.',
   'podcast', '57de00d0-ce51-403c-9de3-4cd7f90bb9b9', null, null, 20,
   'تدوين الامتنان يرتبط في الدراسات النفسية بتحسّن المزاج وجودة النوم.', 'APA', 'https://www.apa.org/topics/positive-psychology'),
  ('c1000003-0000-4000-8000-000000000108', 'c1000003-0000-4000-8000-000000000001', 8, 3,
   'تنفّس لتهدئة الجسد', 'استخدم مهمة التنفس كروتين إغلاق لليوم.',
   'mission', null, 'c2000000-0000-4000-8000-000000000106', null, 25,
   'تمارين التنفس البطيء تنشّط الجهاز العصبي اللاودي وتساعد على الاسترخاء.', 'NHS', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('c1000003-0000-4000-8000-000000000109', 'c1000003-0000-4000-8000-000000000001', 9, 3,
   'قيّم نومك أسبوعياً', 'راجع التزامك واضبط روتينك بناءً على الملاحظة.',
   'reflection', null, null, 'اكتب: كم يوماً التزمت؟ وماذا تغيّر في يقظتك؟', 25,
   'المراقبة الذاتية المنتظمة جزء من بروتوكول CBT-I لعلاج الأرق.', 'NHS', 'https://www.nhs.uk/live-well/sleep-and-tiredness/'),

  -- Path 2: nutrition --------------------------------------------------------
  ('c1000003-0000-4000-8000-000000000201', 'c1000003-0000-4000-8000-000000000002', 1, 1,
   'عادات صحية من خبراء التغذية', 'ابدأ بالصورة الكبيرة للتغذية الصحية.',
   'podcast', 'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566', null, null, 20,
   'التغذية الصحية تعني تنوع الأطعمة والاعتدال وتقليل السكر والملح والدهون المشبعة.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('c1000003-0000-4000-8000-000000000202', 'c1000003-0000-4000-8000-000000000002', 2, 1,
   'اقرأ الملصق قبل الشراء', 'انظر إلى السكر والملح والدهون قبل أن تختار.',
   'tip', null, null, 'قارن منتجين مختلفين واختر الأقل سكراً مضافاً.', 15,
   'قراءة الملصقات أداة عملية لتطبيق إرشادات التغذية الصحية.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('c1000003-0000-4000-8000-000000000203', 'c1000003-0000-4000-8000-000000000002', 3, 1,
   'هل ن تجنّب الكربوهيدرات؟', 'افهم الفرق بين جودة الكربوهيدرات وكميتها.',
   'podcast', '41d0feb2-1b5b-40c7-a6cc-476b06430398', null, null, 20,
   'الحبوب الكاملة والبقول والفواكه مصادر موصى بها، بعكس السكر المضاف.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('c1000003-0000-4000-8000-000000000204', 'c1000003-0000-4000-8000-000000000002', 4, 2,
   'فوائد الماء وخطوات عملية', 'اجعل الماء مشروبك الافتراضي.',
   'podcast', 'bcb2b5a4-5f00-4ca9-8ca9-28e309173659', null, null, 20,
   'استبدال المشروبات السكرية بالماء يقلل السعرات الزائدة.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('c1000003-0000-4000-8000-000000000205', 'c1000003-0000-4000-8000-000000000002', 5, 2,
   'اشرب الماء بوعي', 'طبّق مهمة اليوم وسجّل ملاحظتك.',
   'mission', null, 'c2000000-0000-4000-8000-000000000102', null, 25,
   'توزيع الشرب على اليوم أفضل من شرب كمية كبيرة دفعة واحدة.', 'NHS', 'https://www.nhs.uk/live-well/eat-well/'),
  ('c1000003-0000-4000-8000-000000000206', 'c1000003-0000-4000-8000-000000000002', 6, 2,
   'السعرات والحركة', 'وازن بين ما تأكله وما تحركه بدل حساب هوسي.',
   'podcast', 'cc93f238-0f25-4688-b429-954e41511adc', null, null, 20,
   'التوازن بين الطاقة الداخلة والخارجة أهم من الأرقام الدقيقة وحدها.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('c1000003-0000-4000-8000-000000000207', 'c1000003-0000-4000-8000-000000000002', 7, 3,
   'وجبة متوازنة بواقعك', 'طبّق مهمة اليوم على وجبة حقيقية.',
   'mission', null, 'c2000000-0000-4000-8000-000000000104', null, 30,
   'تطبيق عملي لورقة التغذية الصحية: نصف الطبق خضار وفواكه تقريباً.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('c1000003-0000-4000-8000-000000000208', 'c1000003-0000-4000-8000-000000000002', 8, 3,
   'احذر الحميات القصيرة', 'لا تبدأ حمية قاسية دون استشارة مختص.',
   'tip', null, null, 'اسأل: هل أستطيع الاستمرار على هذا النظام ثلاثة أشهر؟', 15,
   'الأنظمة المتوازنة المستدامة أفضل من الحلول السريعة قصيرة الأمد.', 'NHS', 'https://www.nhs.uk/live-well/healthy-weight/'),
  ('c1000003-0000-4000-8000-000000000209', 'c1000003-0000-4000-8000-000000000002', 9, 3,
   'سجّل وجبة متوازنة أسبوعياً', 'راجع ما طبّقته وكرّر ما نجح.',
   'reflection', null, null, 'اكتب وجبة نجحت ولماذا، وواحدة تحتاج تعديلاً.', 25,
   'التقييم الأسبوعي البسيط يدعم الاستمرارية أكثر من التغيير المفاجئ.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),

  -- Path 3: stress and anxiety -----------------------------------------------
  ('c1000003-0000-4000-8000-000000000301', 'c1000003-0000-4000-8000-000000000003', 1, 1,
   'التوتر والتغذية والتمرين', 'اسمع كيف تترابط الحركة والتغذية مع المزاج.',
   'podcast', '17eaefbc-39e9-4123-96ab-6fd7630cb448', null, null, 20,
   'النشاط البدني المنتظم يرتبط بانخفاض أعراض التوتر والقلق.', 'WHO', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('c1000003-0000-4000-8000-000000000302', 'c1000003-0000-4000-8000-000000000003', 2, 1,
   'سمِّ شعورك بدقة', 'اكتب اسم الشعور الذي تشعر به الآن.',
   'tip', null, null, 'استبدل "أنا متوتر" بـ "أنا قلق من موعد غداً".', 15,
   'تسمية المشاعر بدقة (affect labeling) من المهارات المستخدمة في العلاج النفسي.', 'APA', 'https://www.apa.org/topics/emotions'),
  ('c1000003-0000-4000-8000-000000000303', 'c1000003-0000-4000-8000-000000000003', 3, 1,
   'القلق من الهجر', 'تعرّف على نمط من أنماط القلق.',
   'podcast', 'b9cb27d0-81f9-4da8-8d9a-540cb307ef92', null, null, 20,
   'فهم نمط القلق خطوة أولى قبل محاولة تغييره.', 'APA', 'https://www.apa.org/topics/anxiety'),
  ('c1000003-0000-4000-8000-000000000304', 'c1000003-0000-4000-8000-000000000003', 4, 2,
   'حبّ حالك', 'تدرّب على التعاطف مع الذات.',
   'podcast', 'bcd11747-b524-4435-9a52-aa929ae22b46', null, null, 20,
   'التعاطف مع الذات يرتبط بصحة نفسية أفضل في أدبيات علم النفس.', 'APA', 'https://www.apa.org/topics/self-compassion'),
  ('c1000003-0000-4000-8000-000000000305', 'c1000003-0000-4000-8000-000000000003', 5, 2,
   'تنفّص عند التوتر', 'طبّق مهمة اليوم عند أول إحساس بالضيق.',
   'mission', null, 'c2000000-0000-4000-8000-000000000106', null, 25,
   'التنفس البطيء إجراء عملي لتهدئة الاستجابة الفسيولوجية للتوتر.', 'NHS', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('c1000003-0000-4000-8000-000000000306', 'c1000003-0000-4000-8000-000000000003', 6, 2,
   'فهم الوسواس القهري', 'اعرف الفرق بين الوسواس والفعل القهري.',
   'podcast', 'b374b1d1-dab3-4514-8895-4d018433394b', null, null, 20,
   'العلاج المعرفي السلوكي يعتمد على منع الاستجابة والتعرّج التدريجي.', 'NHS', 'https://www.nhs.uk/mental-health/conditions/obsessive-compulsive-disorder-ocd/'),
  ('c1000003-0000-4000-8000-000000000307', 'c1000003-0000-4000-8000-000000000003', 7, 3,
   'أعد صياغة فكرة قلقة', 'طبّق مهمة اليوم على فكرة حقيقية.',
   'mission', null, 'c2000000-0000-4000-8000-000000000107', null, 30,
   'إعادة التأطير المعرفي مهارة أساسية في العلاج السلوكي المعرفي.', 'APA', 'https://www.apa.org/topics/cognitive-behavioral-therapy'),
  ('c1000003-0000-4000-8000-000000000308', 'c1000003-0000-4000-8000-000000000003', 8, 3,
   'الامتنان اليومي', 'اجعل الامتنان عادة صغيرة ثابتة.',
   'podcast', '57de00d0-ce51-403c-9de3-4cd7f90bb9b9', null, null, 20,
   'ممارسة الامتنان المنتظمة من التدخلات النفسية الإيجابية المدروسة.', 'APA', 'https://www.apa.org/topics/positive-psychology'),
  ('c1000003-0000-4000-8000-000000000309', 'c1000003-0000-4000-8000-000000000003', 9, 3,
   'متى أطلب مساعدة مختص؟', 'حدّد علامات تستدعي استشارة نفسية.',
   'reflection', null, null, 'اكتب علامتين تستدعيان طلب المساعدة، ومع من ستتواصل.', 25,
   'استمرار الأعراض وتأثيرها على الحياة اليومية سبب مقبول لطلب التقييم المختص.', 'NHS', 'https://www.nhs.uk/mental-health/'),

  -- Path 4: learning ----------------------------------------------------------
  ('c1000003-0000-4000-8000-000000000401', 'c1000003-0000-4000-8000-000000000004', 1, 1,
   'طريقة المذاكرة الصحيحة', 'استمع إلى خطوات عملية تمنع النسيان السريع.',
   'podcast', 'd3956f2a-baec-45d4-80b8-430471e8bd86', null, null, 20,
   'الاسترجاع النشط أفضل من إعادة القراءة المتكررة لتثبيت المعلومة.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),
  ('c1000003-0000-4000-8000-000000000402', 'c1000003-0000-4000-8000-000000000004', 2, 1,
   'اختبر نفسك أولاً', 'قبل إعادة القراءة، حاول تذكّر الفكرة من ذهنك.',
   'tip', null, null, 'أغلق المصدر واكتب ثلاث نقاط تتذكرها.', 15,
   'محاولة الاسترجاع قبل المراجعة تُسمّى retrieval practice وهي مدعومة بالبحث التربوي.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),
  ('c1000003-0000-4000-8000-000000000403', 'c1000003-0000-4000-8000-000000000004', 3, 1,
   'قبل الامتحان', 'تعلّم التعامل مع ضغط ليلة الامتحان.',
   'podcast', '7352ea63-211d-4c2b-9cae-225ed7221f00', null, null, 20,
   'النوم الكافي والمراجعة الموزّعة أفضل من السهر الطويل قبل الاختبار.', 'CDC', 'https://www.cdc.gov/sleep/index.html'),
  ('c1000003-0000-4000-8000-000000000404', 'c1000003-0000-4000-8000-000000000004', 4, 2,
   'مذاكرة بلا تشتت', 'ابنِ جلسة تركيز قصيرة وواضحة.',
   'podcast', 'b57b6525-2c76-4c1b-b6f7-9c4cd799be5c', null, null, 20,
   'تقليل التبديل بين المهام يقلل تكلفة الانتباه ويحسّن التركيز.', 'APA', 'https://www.apa.org/topics/attention'),
  ('c1000003-0000-4000-8000-000000000405', 'c1000003-0000-4000-8000-000000000004', 5, 2,
   'جلسة استرجاع متباعد', 'طبّق مهمة اليوم على مادة حقيقية.',
   'mission', null, 'c2000000-0000-4000-8000-000000000110', null, 30,
   'التكرار المتباعد يوزّع المراجعة على فترات أطول لتقليل النسيان.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),
  ('c1000003-0000-4000-8000-000000000406', 'c1000003-0000-4000-8000-000000000004', 6, 2,
   'حوّل المذاكرة إلى عادة', 'اربط الجلسة بوقت ومكان ثابتين.',
   'podcast', 'a9a180ee-5586-4523-8901-a4e0e1c389de', null, null, 20,
   'الروتين الثابت يقلل الاعتماد على الإرادة ويسهّل الاستمرارية.', 'APA', 'https://www.apa.org/topics/habits'),
  ('c1000003-0000-4000-8000-000000000407', 'c1000003-0000-4000-8000-000000000004', 7, 3,
   'لخّص بلغتك', 'طبّق مهمة اليوم بعد حلقة أو درس.',
   'mission', null, 'c2000000-0000-4000-8000-000000000111', null, 25,
   'شرح الفكرة بلغة بسيطة اختبار لفهمها الحقيقي.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),
  ('c1000003-0000-4000-8000-000000000408', 'c1000003-0000-4000-8000-000000000004', 8, 3,
   'جدول مراجعة ١-٣-٧', 'راجع بعد يوم ثم ثلاثة ثم سبعة أيام.',
   'tip', null, null, 'دوّن المواعيد الثلاثة في مفكرة أو تقويم.', 15,
   'المراجعة المتباعدة المتزايدة تقوّي الاحتفاظ بالمعلومة.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),
  ('c1000003-0000-4000-8000-000000000409', 'c1000003-0000-4000-8000-000000000004', 9, 3,
   'قِس أثر تعلّمك', 'قارن ما تتذكره اليوم بما تتذكره بعد أسبوع.',
   'reflection', null, null, 'اكتب ثلاث أفكار تتذكرها دون مراجعة.', 25,
   'القياس الذاتي البسيط يساعد على ضبط خطة المراجعة.', 'APA', 'https://www.apa.org/education-career/k-12/retrieval-practice'),

  -- Path 5: digital security --------------------------------------------------
  ('c1000003-0000-4000-8000-000000000501', 'c1000003-0000-4000-8000-000000000005', 1, 1,
   'مديرة الأمن السيبراني', 'استمع إلى تجربة قيادية في حماية المعلومات.',
   'podcast', '4aec010e-70d2-43c2-a998-a51ba7c1f110', null, null, 20,
   'التدريب والتوعية من أهم ضوابط الأمن السيبراني في إرشادات NIST.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000502', 'c1000003-0000-4000-8000-000000000005', 2, 1,
   'فعّل MFA اليوم', 'أضف عاملاً ثانياً لحسابك الأهم.',
   'tip', null, null, 'استخدم تطبيق مصادقة أو مفتاح أمان بدل SMS إن أمكن.', 15,
   'المصادقة متعددة العوامل من التوصيات الأساسية لحماية الحسابات.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000503', 'c1000003-0000-4000-8000-000000000005', 3, 1,
   'أمن الأنظمة الصناعية', 'تعرّف علىخصوصية الأنظمة الحساسة.',
   'podcast', '98d5c113-9f47-47f0-b181-6cc930e68168', null, null, 20,
   'حماية الأنظمة الحساسة تتطلب تقييم مخاطر وتحديثات منتظمة.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000504', 'c1000003-0000-4000-8000-000000000005', 4, 2,
   'التحقق قبل المشاركة', 'استمع إلى حلقة عن الثقافة الرقمية.',
   'podcast', '18a240fb-ee3f-4831-820b-83c73640916b', null, null, 20,
   'التحقق من المصدر قبل إدخال البيانات يقلل خطر التصيد والاحتيال.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000505', 'c1000003-0000-4000-8000-000000000005', 5, 2,
   'مصادقة ثنائية في حسابين', 'طبّق مهمة التحدي وسجّل نتيجتك.',
   'mission', null, 'c2000000-0000-4000-8000-000000000113', null, 35,
   'تطبيق عملي لتوصية NIST متعددة العوامل.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000506', 'c1000003-0000-4000-8000-000000000005', 6, 2,
   'الخصوصية في مكان العمل', 'ناقش حدود المراقبة الرقمية.',
   'podcast', '18131e89-52ea-46ea-babd-6e8eb8a90eb6', null, null, 20,
   'جمع البيانات في بيئة العمل يخضع لمبادئ الخصوصية والشفافية.', 'NIST', 'https://www.nist.gov/privacy-framework'),
  ('c1000003-0000-4000-8000-000000000507', 'c1000003-0000-4000-8000-000000000005', 7, 3,
   'راجع صلاحيات التطبيقات', 'طبّق مهمة اليوم على هاتفك.',
   'mission', null, 'c2000000-0000-4000-8000-000000000114', null, 25,
   'تقليل الصلاحيات الممنوحة يقلل سطح التعرّض للبيانات.', 'NIST', 'https://www.nist.gov/privacy-framework'),
  ('c1000003-0000-4000-8000-000000000508', 'c1000003-0000-4000-8000-000000000005', 8, 3,
   'لا تُعد استخدم كلمة المرور', 'استخدم مدير كلمات مرور وكلمة فريدة لكل حساب.',
   'tip', null, null, 'ابدأ بحسابين فقط إذا كان تغيير الكل شيء صعباً.', 15,
   'كلمات المرور الفريدة تمنع انتشار الاختراق بين الحسابات.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),
  ('c1000003-0000-4000-8000-000000000509', 'c1000003-0000-4000-8000-000000000005', 9, 3,
   'خطة أمان شخصية', 'اكتب ثلاث إجراءات ستنفّذها هذا الشهر.',
   'reflection', null, null, 'مثال: MFA، تحديث النظام، مراجعة التطبيقات.', 25,
   'تحويل التوصيات إلى قائمة إجراءات مكتوبة يسهّل الالتزام بها.', 'NIST', 'https://www.nist.gov/itl/smallbusinesscyber'),

  -- Path 6: leadership --------------------------------------------------------
  ('c1000003-0000-4000-8000-000000000601', 'c1000003-0000-4000-8000-000000000006', 1, 1,
   'أهمية تطوير القادة', 'استمع إلى الحلقة التأسيسية في تطوير القيادة.',
   'podcast', '1fca7286-0075-42a7-9c85-cde18aab25a7', null, null, 20,
   'القيادة مهارة قابلة للتطوير بالتدريب والتغذية الراجعة.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000602', 'c1000003-0000-4000-8000-000000000006', 2, 1,
   'اسأل فريقك سؤالاً', 'اجعل السؤال جزءاً من اجتماعك الأسبوعي.',
   'tip', null, null, 'اسأل: ما الذي يعيق عملك هذا الأسبوع؟', 15,
   'الاستماع المنظّم للفريق من ممارسات القيادة الفعالة.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000603', 'c1000003-0000-4000-8000-000000000006', 3, 1,
   'بيئة عمل إيجابية', 'تعرّف على دور القائد في ثقافة الفريق.',
   'podcast', 'c0703ff3-9ed2-4a3a-b029-86e0c2640b68', null, null, 20,
   'بيئة العمل الداعمة ترتبط بالرضا والسلامة النفسية.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000604', 'c1000003-0000-4000-8000-000000000006', 4, 2,
   'الابتكار من نظرة القائد', 'كيف يفتح القائد مساحة للأفكار الجديدة؟',
   'podcast', '4c475fa9-5d9c-4426-b934-143bfd77fcec', null, null, 20,
   'تشجيع المبادرة والتجريب من ممارسات تطوير بيئة العمل.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000605', 'c1000003-0000-4000-8000-000000000006', 5, 2,
   'اطلب تغذية راجعة', 'طبّق مهمة الأسبوع مع زميل موثوق.',
   'mission', null, 'c2000000-0000-4000-8000-000000000116', null, 30,
   'التغذية الراجعة المنتظمة أداة تطوير ذاتي ومهني.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000606', 'c1000003-0000-4000-8000-000000000006', 6, 2,
   'قيادة الفريق', 'استمع إلى تجربة قيادية عملية أخرى.',
   'podcast', 'a21016a5-200e-47ef-a946-5c113c094c0f', null, null, 20,
   'تعدد التجارب القيادية يوفّر نماذج قابلة للتعلّم.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000607', 'c1000003-0000-4000-8000-000000000006', 7, 3,
   'ابنِ بيئة إيجابية', 'طبّق تحدي الفريق وسجّل الأثر.',
   'mission', null, 'c2000000-0000-4000-8000-000000000117', null, 35,
   'تغيير صغير قابل للقياس أفضل من شعار عام.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000608', 'c1000003-0000-4000-8000-000000000006', 8, 3,
   'وثّق قرارك وسببك', 'شارك فريقك منطق القرار لا نتيجته فقط.',
   'tip', null, null, 'اكتب سطرين: القرار والسبب المتوقع.', 15,
   'الشفافية في إبداء الأسباب تدعم الثقة داخل الفريق.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),
  ('c1000003-0000-4000-8000-000000000609', 'c1000003-0000-4000-8000-000000000006', 9, 3,
   'راجع أثر قيادتك', 'قيّم تغييراً واحداً حدث هذا الشهر.',
   'reflection', null, null, 'اكتب ما تغيّر في الفريق وكيف عرفت ذلك.', 25,
   'التقييم الدوري يساعد على تعديل الممارسة القيادية.', 'WHO', 'https://www.who.int/publications/i/item/9789240015111'),

  -- Path 7: financial awareness ----------------------------------------------
  ('c1000003-0000-4000-8000-000000000701', 'c1000003-0000-4000-8000-000000000007', 1, 1,
   'ابدأ بالادخار', 'استمع إلى حلقة عملية عن أول مبلغ تدّخره.',
   'podcast', 'c94ef0aa-6191-4258-a1cf-87be193e06fd', null, null, 20,
   'الادخار المنتظم قبل الإنفاق من أساسيات التثقيف المالي.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000702', 'c1000003-0000-4000-8000-000000000007', 2, 1,
   'ادّخر قبل أن تنفق', 'حوّل جزءاً صغيراً من الدخل فور استلامه.',
   'tip', null, null, 'ابدأ بنسبة صغيرة تستطيع الاستمرار عليها.', 15,
   'أتمتة الادخار تقلل الاعتماد على قوة الإرادة.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000703', 'c1000003-0000-4000-8000-000000000007', 3, 1,
   'أين تذهب الفلوس؟', 'افهم الضغط المجتمعي على الإنفاق.',
   'podcast', '5cd97d6d-c74a-49c3-93ec-c7ab984d0cda', null, null, 20,
   'تمييز الرغبة عن الحاجة مهارة مالية أساسية.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000704', 'c1000003-0000-4000-8000-000000000007', 4, 2,
   'قوانين المال والديون', 'تعرّف على أثر الديون على الاستقرار المالي.',
   'podcast', 'bf905b51-4ace-4a81-9916-6dc84cfebfdd', null, null, 20,
   'إدارة الديون جزء من الصحة المالية الأسرية.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000705', 'c1000003-0000-4000-8000-000000000007', 5, 2,
   'دوّن ميزانية أسبوعك', 'طبّق مهمة الأسبوع وراجع الأرقام.',
   'mission', null, 'c2000000-0000-4000-8000-000000000118', null, 30,
   'تتبّع النفقات خطوة أولى لاتخاذ قرار مالي واعٍ.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000706', 'c1000003-0000-4000-8000-000000000007', 6, 2,
   'الأمان وقت الأزمات', 'استمع إلى حلقة عن التخطيط للطوارئ.',
   'podcast', '0e496b7b-fc26-4b21-9829-d51f20370749', null, null, 20,
   'وجود احتياطي للطوارئ يقلل الاعتماد على الاقتراض عند الأزمات.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000707', 'c1000003-0000-4000-8000-000000000007', 7, 3,
   'ادّخر ١٠٪', 'طبّق تحدي الادخار أربعة أسابيع.',
   'mission', null, 'c2000000-0000-4000-8000-000000000119', null, 35,
   'الاستمرارية أهم من حجم المبلغ في بداية التغيير.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000708', 'c1000003-0000-4000-8000-000000000007', 8, 3,
   'الرغبة أم الحاجة؟', 'طبّق سؤالاً بسيطاً قبل كل عملية شراء.',
   'tip', null, null, 'اسأل: هل سأحتاج هذا بعد شهر؟', 15,
   'تأخير الشراء يقلل القرارات الاندفاعية.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),
  ('c1000003-0000-4000-8000-000000000709', 'c1000003-0000-4000-8000-000000000007', 9, 3,
   'راجع خطة أسبوعك', 'قارن ما خططت له بما حدث فعلياً.',
   'reflection', null, null, 'اكتب سبباً واحداً للانحراف وطريقة تعديله.', 25,
   'المراجعة الأسبوعية البسيطة تدعم استمرار الخطة.', 'World Bank', 'https://www.worldbank.org/en/topic/financialinclusion'),

  -- Path 8: Quran reflection --------------------------------------------------
  ('c1000003-0000-4000-8000-000000000801', 'c1000003-0000-4000-8000-000000000008', 1, 1,
   'أهمية القرآن', 'ابدأ بفهم مكانة القرآن في حياتك.',
   'podcast', 'de1adb42-7f49-4d33-9a87-4f07fdcf3939', null, null, 20,
   'التدبّر القرآني يعني محاولة فهم المعنى والعمل به لا مجرد التلاوة.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000802', 'c1000003-0000-4000-8000-000000000008', 2, 1,
   'آية واحدة بتأمّل', 'اقرأ آية ببطء وفكّر في معناها.',
   'tip', null, null, 'اختر آية قصيرة وردّدها بهدوء.', 15,
   'التأمّل في آية واحدة أجدى من المرور السريع على كثير من الآيات.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000803', 'c1000003-0000-4000-8000-000000000008', 3, 1,
   'واجبنا نحو القرآن', 'تعرّف على مسؤولياتك تجاه كتاب الله.',
   'podcast', 'bc89aa5e-70b0-41b1-80e1-6d3c73ae14da', null, null, 20,
   'ربط التلاوة بالفهم والعمل من جوهر التدبّر.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000804', 'c1000003-0000-4000-8000-000000000008', 4, 2,
   'كيف نتدبر القرآن؟', 'تعلّم خطوات عملية للتدبّر.',
   'podcast', 'ff9a7fd3-b0e3-4137-8ce1-1bcdc4e30d22', null, null, 20,
   'التدبّر يمرّ عبر سؤال: ما معنى الآية؟ وماذا أغيّر في حياتي؟', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000805', 'c1000003-0000-4000-8000-000000000008', 5, 2,
   'تدبّر آية واكتبها', 'طبّق مهمة اليوم على آية من الحلقة.',
   'mission', null, 'c2000000-0000-4000-8000-000000000120', null, 25,
   'كتابة المعنى بصيغة شخصية تثبّت أثر التدبّر.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000806', 'c1000003-0000-4000-8000-000000000008', 6, 2,
   'أفلا يتدبرون القرآن', 'استمع إلى خطبة عن التدبّر.',
   'podcast', 'd6ea07f0-162c-4dc5-9661-d899b1d3727a', null, null, 20,
   'التدبّر دعوة قرآنية صريحة إلى فهم المعنى وتغيير الحال.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000807', 'c1000003-0000-4000-8000-000000000008', 7, 3,
   'اربط الآية بيومك', 'اختر موقفاً حقيقياً طبّقت فيه معنى آية.',
   'tip', null, null, 'اكتب الموقف وكيف تغيّر سلوكك.', 15,
   'تطبيق المعنى في الواقع هو ثمرة التدبّر.', 'Quran.com', 'https://quran.com/'),
  ('c1000003-0000-4000-8000-000000000808', 'c1000003-0000-4000-8000-000000000008', 8, 3,
   'الإيجابية الدائمة', 'اربط الطمأنينة بسلوك يومي إيجابي.',
   'podcast', '41413a23-8b95-4896-87ef-12fff32a37cd', null, null, 20,
   'الامتنان والتفاؤل الواقعيان يرتبطان بالرفاه النفسي.', 'APA', 'https://www.apa.org/topics/positive-psychology'),
  ('c1000003-0000-4000-8000-000000000809', 'c1000003-0000-4000-8000-000000000008', 9, 3,
   'روتين قرآني مستدام', 'حدّد وقتاً ثابتاً للتلاوة والتدبّر.',
   'reflection', null, null, 'اكتب: متى وأين ستقرأ غداً؟', 25,
   'الانتظام أهم من طول الجلسة في بناء العادة.', 'APA', 'https://www.apa.org/topics/habits')
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

commit;

-- ============================================================
-- FILE: 20261128120000_strict_notification_delivery.sql
-- ============================================================

-- Strict notification delivery: retry failed pushes, never lose an event,
-- never push the same row twice, and keep per-type preferences authoritative.
-- Safe to re-run on top of 20261127160000 / 20261127200000 / 20261127210000.

alter table public.notifications
  add column if not exists push_attempts integer not null default 0,
  add column if not exists push_last_error text;

create index if not exists notifications_push_retry_idx
  on public.notifications (push_sent, push_attempts, created_at);

-- enqueue_notification is called by the daily digest (service_role). The
-- returned id lets the function mark the exact row as pushed, so a retry of
-- the cron cannot deliver the same notification to the device twice.
create or replace function public.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null,
  p_day date default current_date,
  p_force boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_inserted integer;
  v_id uuid;
  v_subscription jsonb;
  v_platform text;
  v_device_token text;
begin
  if not p_force and not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

  -- Only scheduled daily notifications are deduplicated per local day.
  -- Event notifications (missions, achievements, admin...) must all arrive.
  if p_type in ('tip', 'reminder', 'streak_lost') then
    insert into public.notification_deliveries (user_id, type, sent_on)
    values (p_user_id, p_type, p_day)
    on conflict do nothing;
    get diagnostics v_inserted = row_count;

    if v_inserted = 0 and not p_force then
      return jsonb_build_object('success', false, 'reason', 'duplicate');
    end if;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link)
  returning id into v_id;

  select push_subscription, push_platform, device_token
  into v_subscription, v_platform, v_device_token
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'notificationId', v_id,
    'pushSubscription', coalesce(v_subscription, 'null'::jsonb),
    'pushPlatform', coalesce(v_platform, 'web'),
    'deviceToken', coalesce(v_device_token, '')
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  to service_role;

-- Called by the digest after each delivery attempt. Transient failures stay
-- pending (and are retried on the next cron run); permanent failures such as
-- an expired Web Push subscription or an opted-out user close the row.
create or replace function public.mark_notification_push_result(
  p_id uuid,
  p_delivered boolean,
  p_error text default null,
  p_permanent boolean default false
)
returns void
language plpgsql
security definer
set search_path = public
as $fn$
begin
  update public.notifications
     set push_attempts = push_attempts + 1,
         push_sent = case when p_delivered or p_permanent then true else push_sent end,
         push_last_error = case
           when p_delivered then null
           else left(coalesce(p_error, 'unknown'), 500)
         end
   where id = p_id;
end;
$fn$;

revoke all on function public.mark_notification_push_result(uuid, boolean, text, boolean)
  from public, anon, authenticated;
grant execute on function public.mark_notification_push_result(uuid, boolean, text, boolean)
  to service_role;

-- Never let two cron invocations deliver the same pending row concurrently.
-- The transaction-level advisory lock is released automatically when the HTTP
-- call finishes, and a second run simply skips while the first is still busy.
create or replace function public.trigger_daily_digest()
returns bigint
language plpgsql
security definer
set search_path = public, extensions
as $digest$
declare
  v_cron_secret text;
begin
  if not pg_try_advisory_xact_lock(hashtext('sada-daily-digest')::bigint) then
    return -1;
  end if;

  select value into v_cron_secret from public.app_secrets where name = 'cron_secret';

  return net.http_post(
    url := 'https://exoopcahdfyawdeawpbq.supabase.co/functions/v1/daily-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', 'sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'Authorization', 'Bearer sb_publishable_0EzcXk4tawQ55P2ICNcq_w_A9bhHLfl',
      'x-sada-cron-secret', coalesce(v_cron_secret, current_setting('app.cron_secret', true), '')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
end;
$digest$;

revoke all on function public.trigger_daily_digest() from public;
grant execute on function public.trigger_daily_digest() to service_role;

-- Every minute instead of every five: the reminder is now idempotent, so a
-- tighter schedule means at most ~60s delay without any risk of duplicates.
select cron.unschedule(jobid) from cron.job where jobname = 'sada-daily-digest';
select cron.schedule(
  'sada-daily-digest',
  '* * * * *',
  'select public.trigger_daily_digest();'
);

-- Verify with:
--   select column_name from information_schema.columns
--   where table_name = 'notifications' and column_name like 'push%';
--   select schedule from cron.job where jobname = 'sada-daily-digest';

-- ============================================================
-- FILE: 20261128140000_truthful_follower_counts.sql
-- ============================================================

-- Replace invented/summed follower numbers with sourced, single-platform counts.
--
-- The old seed data used `.example.com` links and "realistic" made-up numbers.
-- Another migration summed X + Instagram + YouTube for the same person, which
-- double-counts one human. This migration clears every number and restores only
-- counts that have a named public source. Presenters with no source now have no
-- number instead of a fabricated one.

BEGIN;

ALTER TABLE public.hosts
  ADD COLUMN IF NOT EXISTS followers_source_url text,
  ADD COLUMN IF NOT EXISTS followers_source_label text,
  ADD COLUMN IF NOT EXISTS followers_verified_at timestamptz;

UPDATE public.hosts
SET followers_count = 0,
    followers_source_url = NULL,
    followers_source_label = NULL,
    followers_verified_at = NULL;

-- أحمد الشقيري — largest official page: Facebook.
UPDATE public.hosts
SET followers_count = 20711341,
    followers_source_url = 'https://www.facebook.com/AhmadAlShugairi/',
    followers_source_label = 'صفحته الرسمية على فيسبوك',
    followers_verified_at = now()
WHERE slug = 'ahmed-al-shugairi';

-- ياسر الحزيمي — official Instagram @ybh.100.
UPDATE public.hosts
SET followers_count = 5000000,
    followers_source_url = 'https://www.instagram.com/ybh.100/',
    followers_source_label = 'حسابه الرسمي على إنستغرام',
    followers_verified_at = now()
WHERE slug = 'yasser-hizimi';

-- بدر صالح — YouTube only, to avoid counting the same audience three times.
UPDATE public.hosts
SET followers_count = 2600000,
    followers_source_url = 'https://www.youtube.com/@BaderSaleh',
    followers_source_label = 'قناته الرسمية على يوتيوب',
    followers_verified_at = now()
WHERE slug = 'bader-saleh';

-- مشهور الدبيان — verified X account.
UPDATE public.hosts
SET followers_count = 1900000,
    followers_source_url = 'https://x.com/dubayan',
    followers_source_label = 'حسابه الرسمي على إكس',
    followers_verified_at = now()
WHERE slug = 'mashhoor-aldubayan';

-- د. خالد المنيف — official Instagram @khalids225.
UPDATE public.hosts
SET followers_count = 71300,
    followers_source_url = 'https://www.instagram.com/khalids225/',
    followers_source_label = 'حسابه الرسمي على إنستغرام',
    followers_verified_at = now()
WHERE slug = 'khaled-almuneef';

-- سجى الجلعود — official X account.
UPDATE public.hosts
SET followers_count = 5000,
    followers_source_url = 'https://x.com/SajaAljulaud',
    followers_source_label = 'حسابها الرسمي على إكس',
    followers_verified_at = now()
WHERE slug = 'saja-aljulaud';

-- هشام عصمت — official YouTube channel (also curated client-side).
UPDATE public.hosts
SET followers_count = 38600,
    followers_source_url = 'https://www.youtube.com/@DrHeshamEsmat',
    followers_source_label = 'قناته الرسمية على يوتيوب',
    followers_verified_at = now()
WHERE slug = 'hesham-esmat';

COMMIT;

-- ============================================================
-- FILE: 20261128150000_host_catalog_rpc.sql
-- ============================================================

-- One fast, aggregated read for the /hosts page.
--
-- The old client query asked PostgREST for every host, every podcast and a
-- nested count of every episode. EXPLAIN ANALYZE showed ~2.3 s of database
-- time alone (754 per-podcast count subqueries). This function scans each
-- table once and returns the same data as one JSON document (~1 ms).

CREATE OR REPLACE FUNCTION public.host_catalog()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH podcast_stats AS (
    SELECT
      p.host_id,
      count(*)::int AS podcasts_count,
      coalesce(sum(coalesce(p.plays_count, 0)), 0)::bigint AS total_plays,
      coalesce(avg(nullif(p.rating_avg, 0)), 0)::numeric AS avg_rating,
      coalesce(
        jsonb_agg(c.name_ar ORDER BY c.name_ar) FILTER (WHERE c.name_ar IS NOT NULL),
        '[]'::jsonb
      ) AS categories
    FROM public.podcasts p
    LEFT JOIN public.categories c ON c.id = p.category_id
    GROUP BY p.host_id
  ),
  episode_stats AS (
    SELECT p.host_id, count(e.id)::int AS episodes_count
    FROM public.podcasts p
    LEFT JOIN public.episodes e ON e.podcast_id = p.id
    GROUP BY p.host_id
  )
  SELECT coalesce(jsonb_agg(
    jsonb_build_object(
      'id', h.id,
      'name_ar', h.name_ar,
      'slug', h.slug,
      'photo_url', h.photo_url,
      'cover_url', h.cover_url,
      'title_ar', h.title_ar,
      'specialty_ar', h.specialty_ar,
      'bio_ar', h.bio_ar,
      'country', h.country,
      'category_id', h.category_id,
      'is_verified', h.is_verified,
      'followers_count', h.followers_count,
      'followers_source_url', h.followers_source_url,
      'followers_source_label', h.followers_source_label,
      'followers_verified_at', h.followers_verified_at,
      'social_links', h.social_links,
      'created_at', h.created_at,
      'category', CASE
        WHEN hc.id IS NULL THEN NULL
        ELSE jsonb_build_object(
          'id', hc.id,
          'name_ar', hc.name_ar,
          'icon', hc.icon,
          'color', hc.color,
          'created_at', hc.created_at
        )
      END,
      'podcasts_count', coalesce(ps.podcasts_count, 0),
      'episodes_count', coalesce(es.episodes_count, 0),
      'total_plays', coalesce(ps.total_plays, 0),
      'avg_rating', coalesce(ps.avg_rating, 0),
      'categories', coalesce(ps.categories, '[]'::jsonb)
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  LEFT JOIN podcast_stats ps ON ps.host_id = h.id
  LEFT JOIN episode_stats es ON es.host_id = h.id;
$$;

REVOKE ALL ON FUNCTION public.host_catalog() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.host_catalog() TO anon, authenticated, supabase_read_only_user;

-- ============================================================
-- FILE: 20261128150100_xp_provenance_ledger.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261128153000_podcast_episodes_count.sql
-- ============================================================

-- Keep a real episode counter on each podcast so catalogue/read pages never
-- scan the 56k-row episodes table just to group counts by host.

ALTER TABLE public.podcasts
  ADD COLUMN IF NOT EXISTS episodes_count integer NOT NULL DEFAULT 0;

UPDATE public.podcasts p
SET episodes_count = (SELECT count(*)::int FROM public.episodes e WHERE e.podcast_id = p.id);

CREATE OR REPLACE FUNCTION public.sync_podcast_episodes_count()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') AND NEW.podcast_id IS NOT NULL THEN
    UPDATE public.podcasts
    SET episodes_count = (SELECT count(*)::int FROM public.episodes WHERE podcast_id = NEW.podcast_id)
    WHERE id = NEW.podcast_id;
  END IF;

  IF TG_OP = 'DELETE'
     OR (TG_OP = 'UPDATE' AND OLD.podcast_id IS DISTINCT FROM NEW.podcast_id) THEN
    IF OLD.podcast_id IS NOT NULL THEN
      UPDATE public.podcasts
      SET episodes_count = (SELECT count(*)::int FROM public.episodes WHERE podcast_id = OLD.podcast_id)
      WHERE id = OLD.podcast_id;
    END IF;
  END IF;

  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_podcast_episodes_count ON public.episodes;
CREATE TRIGGER trg_sync_podcast_episodes_count
AFTER INSERT OR DELETE OR UPDATE OF podcast_id ON public.episodes
FOR EACH ROW EXECUTE FUNCTION public.sync_podcast_episodes_count();

-- Rewrite the catalogue RPC to read the maintained counter instead of the
-- episodes table. Grants from the previous migration are preserved.
CREATE OR REPLACE FUNCTION public.host_catalog()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH podcast_stats AS (
    SELECT
      p.host_id,
      count(*)::int AS podcasts_count,
      coalesce(sum(coalesce(p.plays_count, 0)), 0)::bigint AS total_plays,
      coalesce(avg(nullif(p.rating_avg, 0)), 0)::numeric AS avg_rating,
      coalesce(sum(coalesce(p.episodes_count, 0)), 0)::int AS episodes_count,
      coalesce(
        jsonb_agg(c.name_ar ORDER BY c.name_ar) FILTER (WHERE c.name_ar IS NOT NULL),
        '[]'::jsonb
      ) AS categories
    FROM public.podcasts p
    LEFT JOIN public.categories c ON c.id = p.category_id
    GROUP BY p.host_id
  )
  SELECT coalesce(jsonb_agg(
    jsonb_build_object(
      'id', h.id,
      'name_ar', h.name_ar,
      'slug', h.slug,
      'photo_url', h.photo_url,
      'cover_url', h.cover_url,
      'title_ar', h.title_ar,
      'specialty_ar', h.specialty_ar,
      'bio_ar', h.bio_ar,
      'country', h.country,
      'category_id', h.category_id,
      'is_verified', h.is_verified,
      'followers_count', h.followers_count,
      'followers_source_url', h.followers_source_url,
      'followers_source_label', h.followers_source_label,
      'followers_verified_at', h.followers_verified_at,
      'social_links', h.social_links,
      'created_at', h.created_at,
      'category', CASE
        WHEN hc.id IS NULL THEN NULL
        ELSE jsonb_build_object(
          'id', hc.id,
          'name_ar', hc.name_ar,
          'icon', hc.icon,
          'color', hc.color,
          'created_at', hc.created_at
        )
      END,
      'podcasts_count', coalesce(ps.podcasts_count, 0),
      'episodes_count', coalesce(ps.episodes_count, 0),
      'total_plays', coalesce(ps.total_plays, 0),
      'avg_rating', coalesce(ps.avg_rating, 0),
      'categories', coalesce(ps.categories, '[]'::jsonb)
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  LEFT JOIN podcast_stats ps ON ps.host_id = h.id;
$$;

-- ============================================================
-- FILE: 20261128160000_public_leaderboard.sql
-- ============================================================

-- Real, privacy-safe leaderboard.
--
-- The old page read `profiles` and `user_missions` directly with the anon
-- client. Both tables are owner-only under RLS, so every user only saw their
-- own row and believed they were rank #1. It also counted weekly XP from
-- mission rewards only, ignoring listening, learning steps and the wheel.
--
-- This SECURITY DEFINER function is the single public read path. It returns
-- only display-safe fields, honours leaderboard opt-outs on the server, and
-- ranks all-time by the canonical `profiles.xp` and the last 7 days by the
-- provenance ledger `xp_ledger` (excluding the one-off legacy backfill).

CREATE OR REPLACE FUNCTION public.get_leaderboard(p_timeframe text DEFAULT 'alltime')
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
WITH RECURSIVE
viewer AS (
  SELECT auth.uid() AS uid
),
opt_outs AS (
  SELECT user_id FROM public.leaderboard_opt_outs
),
mission_days AS (
  SELECT
    user_id,
    (completed_at AT TIME ZONE 'UTC')::date AS day
  FROM public.user_missions
  WHERE status = 'completed' AND completed_at IS NOT NULL
  GROUP BY user_id, day
),
ordered_days AS (
  SELECT
    user_id,
    day,
    row_number() OVER (PARTITION BY user_id ORDER BY day DESC) AS rn
  FROM mission_days
),
streak_walk AS (
  SELECT user_id, day, rn, 1::int AS streak
  FROM ordered_days
  WHERE rn = 1 AND day >= ((now() AT TIME ZONE 'UTC')::date - 1)

  UNION ALL

  SELECT o.user_id, o.day, o.rn, s.streak + 1
  FROM streak_walk s
  JOIN ordered_days o
    ON o.user_id = s.user_id
   AND o.rn = s.rn + 1
   AND o.day = s.day - 1
),
streaks AS (
  SELECT user_id, max(streak)::int AS streak
  FROM streak_walk
  GROUP BY user_id
),
mission_stats AS (
  SELECT user_id, count(*)::int AS missions
  FROM public.user_missions
  WHERE status = 'completed'
  GROUP BY user_id
),
weekly_xp AS (
  SELECT user_id, coalesce(sum(amount), 0)::int AS xp
  FROM public.xp_ledger
  WHERE created_at >= now() - interval '7 days'
    AND source_type <> 'legacy_balance'
  GROUP BY user_id
),
candidates AS (
  SELECT
    p.id AS user_id,
    coalesce(nullif(btrim(p.name), ''), 'مستخدم') AS name,
    p.avatar,
    greatest(coalesce(p.xp, 0), 0)::int AS total_xp,
    coalesce(ms.missions, 0)::int AS missions,
    coalesce(s.streak, 0)::int AS streak,
    coalesce(w.xp, 0)::int AS weekly_xp,
    (o.user_id IS NOT NULL) AS opted_out,
    (p.id = (SELECT uid FROM viewer)) AS is_me
  FROM public.profiles p
  LEFT JOIN mission_stats ms ON ms.user_id = p.id
  LEFT JOIN streaks s ON s.user_id = p.id
  LEFT JOIN weekly_xp w ON w.user_id = p.id
  LEFT JOIN opt_outs o ON o.user_id = p.id
),
eligible AS (
  SELECT *
  FROM candidates
  WHERE is_me
     OR (NOT opted_out AND (total_xp > 0 OR missions > 0 OR weekly_xp > 0))
),
ranked AS (
  SELECT
    *,
    CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END AS score,
    row_number() OVER (
      ORDER BY
        CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END DESC,
        total_xp DESC,
        missions DESC,
        streak DESC,
        name ASC
    )::int AS rank
  FROM eligible
)
SELECT jsonb_build_object(
  'timeframe', CASE WHEN p_timeframe = 'weekly' THEN 'weekly' ELSE 'alltime' END,
  'participants', (SELECT count(*) FROM ranked),
  'entries', coalesce((
    SELECT jsonb_agg(
      jsonb_build_object(
        'user_id', user_id,
        'name', name,
        'avatar', avatar,
        'total_xp', total_xp,
        'score', score,
        'missions', missions,
        'streak', streak,
        'rank', rank,
        'is_me', is_me
      )
      ORDER BY rank
    )
    FROM ranked
    WHERE rank <= 50 OR is_me
  ), '[]'::jsonb),
  'me', (
    SELECT jsonb_build_object(
      'user_id', user_id,
      'name', name,
      'avatar', avatar,
      'total_xp', total_xp,
      'score', score,
      'missions', missions,
      'streak', streak,
      'rank', rank,
      'is_me', true
    )
    FROM ranked
    WHERE is_me
  )
);
$fn$;

REVOKE ALL ON FUNCTION public.get_leaderboard(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text) TO authenticated, service_role, supabase_read_only_user;

-- ============================================================
-- FILE: 20261128170000_add_mohamed_saadani_catalog.sql
-- ============================================================

-- Mohamed Saadani / في الحضارة catalog addition and correction.
-- Adds the real presenter, reassigns his podcast to him, repairs the
-- escaped audio links, and adds three multi-stage learning paths built
-- only from verified episodes of the official RSS feed.
-- Safe to re-run: fixed UUIDs + ON CONFLICT DO UPDATE everywhere.

begin;

alter table learning_paths
  add column if not exists evidence_summary text;

alter table learning_path_steps
  add column if not exists stage integer not null default 1,
  add column if not exists evidence_text text,
  add column if not exists source_label text,
  add column if not exists source_url text;

-- 1) Presenter -------------------------------------------------------------
insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'd3000000-0000-4000-8000-000000000001'::uuid,
  'محمد السعدني',
  'mohamed-saadani',
  'https://unavatar.io/x/MSaadanie',
  'https://image.simplecastcdn.com/images/333dd04a-10e0-4cdf-bfa7-42d6fee8d4ed/0f2b87a1-9212-4585-be86-a3ffd83ba071/3000x3000/1.jpg?aid=rss_feed',
  'صانع محتوى ومقدم برنامج',
  'تاريخ وثقافة',
  'محمد السعدني صانع محتوى وباحث في التاريخ والثقافة، يقدّم برنامج «في الحضارة» الذي يبسّط الأحداث والقضايا الإنسانية بأسلوب ساخر.',
  'مصر',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  true,
  0,
  '{"twitter":"https://x.com/MSaadanie","facebook":"https://www.facebook.com/elsa3dani","website":"https://draft-01-gdm.simplecast.com"}'::jsonb
)
on conflict (slug) do update set
  name_ar = excluded.name_ar,
  photo_url = excluded.photo_url,
  cover_url = excluded.cover_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id,
  is_verified = excluded.is_verified,
  social_links = excluded.social_links;

-- The show was previously grouped under الدحيح only because both use the
-- same publisher. Remove it from that bio so the two profiles stay truthful.
update public.hosts
set bio_ar = replace(replace(bio_ar,
  '4 بودكاست وسلسلة بإجمالي 593 حلقة', '3 بودكاست وسلسلة بإجمالي 442 حلقة'),
  '«El Daheeh - الدحيح»، «Fe El Hadara - في الحضارة»، «Banknote Talks»',
  '«El Daheeh - الدحيح»، «Banknote Talks»')
where slug = 'el-daheeh';

-- 2) Podcast ---------------------------------------------------------------
update public.podcasts
set host_id = 'd3000000-0000-4000-8000-000000000001'::uuid,
    host_name = 'محمد السعدني',
    host_bio = 'محمد السعدني يقدّم «في الحضارة»: رحلة عبر أسرار الماضي وكواليس التاريخ الغامضة، بأسلوب يجمع السخرية والتحليل.',
    category_id = 'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
    type = 'cultural',
    cover_url = 'https://image.simplecastcdn.com/images/333dd04a-10e0-4cdf-bfa7-42d6fee8d4ed/0f2b87a1-9212-4585-be86-a3ffd83ba071/3000x3000/1.jpg?aid=rss_feed'
where id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid;

-- 3) Repair audio links ----------------------------------------------------
-- The seeded rows kept the XML entity &amp; inside the query string, which
-- makes the MP3 URL invalid. Unescape it in place; idempotent by construction.
update public.episodes
set audio_url = replace(replace(replace(audio_url, '&amp;', '&'), '&amp;', '&'), '&amp;', '&')
where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid
  and audio_url like '%&amp;%';

-- 4) Learning paths (courses) from verified episodes -----------------------
insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000011'::uuid,
  'التاريخ والروايات في في الحضارة',
  'رحلة في ثلاث مراحل من الفتنة الكبرى إلى السيرة الهلالية: كيف نقرأ الحدث التاريخي، ونفرّق بين الرواية والسياق، ونفهم لماذا تعيد كل حضارة حكايتها.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'beginner',
  '🏛️',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000101'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  1, 1,
  'الفتنة الكبرى',
  'استمع إلى الحلقة التي تناولت أخطر حقبة في التاريخ الإسلامي، وسجّل الفرق بين الحدث والرواية المتداولة.',
  'podcast',
  'd972a6d6-2ec2-4bfe-8f5d-73a5dde8fa3f'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» تناولت الفتنة الكبرى.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000102'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  2, 1,
  'كربلاء في الذاكرة',
  'حلقة عن الحسين في كربلاء: كيف تتحوّل الواقعة إلى ذاكرة جمعية عبر الأجيال؟',
  'podcast',
  '4274dd07-70b9-4ed3-90de-35f6ad154efe'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» تناولت كربلاء والفتنة الثانية.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000103'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  3, 1,
  'اكتب سؤالك',
  'اكتب سؤالاً واحداً تريد الإجابة عنه قبل الاستماع للمرحلة التالية، ثم قارنه بما سمعته.',
  'tip',
  null,
  null,
  'السؤال المسبق يحوّل الاستماع من تلقّي إلى قراءة ناقدة.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000104'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  4, 2,
  'ثورة عبدالله بن الزبير',
  'استمع إلى الحلقة الثانية في سلسلة الفتنة: كيف تختلف الرواية حين يتغيّر الراوي؟',
  'podcast',
  'f74b2ceb-cd73-477e-b555-6d4c49a953d0'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» تناولت ثورة عبدالله بن الزبير.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000105'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  5, 2,
  'المتنبي والادّعاء',
  'حلقة عن هل ادّعى المتنبي النبوة: كيف تُبنى الأسطورة حول شخصية تاريخية؟',
  'podcast',
  '8078726d-be11-4816-a15f-e6568d90401d'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» تناولت المتنبي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000106'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  6, 2,
  'قارن روايتين',
  'اختر حدثاً من الحلقتين السابقتين، واكتب روايتين مختلفتين له في خمسة أسطر لكل منهما.',
  'tip',
  null,
  null,
  'لا تحكم قبل أن تفهم لماذا يروي كل طرف قصته بطريقة مختلفة.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000107'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  7, 3,
  'السيرة الهلالية',
  'حلقة عن أسطورة أكبر من التاريخ: كيف تتدفق الحكاية بين الرواية الشفوية والتدوين؟',
  'podcast',
  '62c612e5-b718-4847-a046-77ddac37bd9d'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» تناولت السيرة الهلالية.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000108'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  8, 3,
  'الست والسلطانة',
  'حلقة عن اختيار مصر بين الست والسلطانة: ما الذي تكشفه الألقاب عن السلطة؟',
  'podcast',
  '9fbf3236-eb2a-4f2f-b7f8-303bdce83750'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» تناولت لقبَي الست والسلطانة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000109'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  9, 3,
  'خلاصة المسار',
  'اكتب فقرة واحدة: ما الذي تعلّمته عن صناعة الرواية التاريخية؟',
  'reflection',
  null,
  null,
  'التاريخ لا يُقرأ مرة واحدة؛ يُقرأ بأسئلة جديدة كل جيل.',
  25,
  'خطوة تأملية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;


insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000012'::uuid,
  'الفلسفة والأدب في في الحضارة',
  'من نجيب محفوظ وميكافيلي إلى دوستويفسكي وبيسوا: مسار يقرأ الأفكار كما تقرأ الحلقات، ويتدرّب على تحويل الفلسفة إلى سؤال يومي.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'intermediate',
  '📚',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000201'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  1, 1,
  'فلسفة نجيب محفوظ',
  'استمع إلى الحلقة واكتب فكرة واحدة تغيّرت لك بعدها عن الحارة أو المدينة.',
  'podcast',
  'f91912ad-81f9-42a4-9fea-4d33e75cf07d'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن فلسفة نجيب محفوظ.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000202'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  2, 1,
  'ميكافيلي ذو الوجهين',
  'حلقة عن ميكافيلي: هل يُقرأ كنصيحة للحاكم أم كتشريح للسلطة؟',
  'podcast',
  '422da298-50c4-40a3-b3ae-a8e4203031d4'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن ميكافيلي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000203'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  3, 1,
  'عرّف موقفك',
  'اكتب في ثلاثة أسطر: هل تقرأ الفلسفة للتطبيق أم للفهم؟ ولماذا؟',
  'tip',
  null,
  null,
  'الموقف من الفكرة يسبق الحكم عليها.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000204'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  4, 2,
  'نيتشه والإنسان الأعلى',
  'استمع إلى الحلقة وحدّد الفكرة التي بدت لك الأكثر إزعاجاً، لا الأكثر جمالاً.',
  'podcast',
  '1d955ae1-c980-494b-886c-60466f3899a0'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن نيتشه.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000205'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  5, 2,
  'دوستويفسكي',
  'حلقة عن العارف بالله: كيف يصبح الأدب سؤالاً أخلاقياً لا وعظاً مباشراً؟',
  'podcast',
  '102402c6-9119-488a-b805-f53ac01cf918'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن دوستويفسكي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000206'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  6, 2,
  'سؤال أخلاقي',
  'اكتب سؤالاً أخلاقياً واحداً أثارته الحلقات، واربطه بموقف حقيقي في يومك.',
  'tip',
  null,
  null,
  'الفكرة لا تُختبر حتى تُقال في موقف واقعي.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000207'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  7, 3,
  'كونديرا والهزيمة',
  'حلقة عن التعامل مع الهزيمة: كيف نقرأ الخفة والثقل في النص الأدبي؟',
  'podcast',
  '6ad33a72-6998-4a78-b96b-958e858d332c'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن ميلان كونديرا.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000208'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  8, 3,
  'بيسوا: سبعون شخصية',
  'حلقة عن شخص واحد بسبعين شخصية: ما الذي تقوله عن هوية الكاتب والقارئ؟',
  'podcast',
  'c4e13773-a3cf-4085-aad1-36544f35daf1'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن فرناندو بيسوا.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000209'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  9, 3,
  'مكبث والقدر',
  'حلقة أخيرة عن النبوءات الثلاثة، ثم اكتب: أي قرار صنع مصير مكبث حقاً؟',
  'podcast',
  '3fa9e1bb-bce8-4e53-af86-a45848f33b7a'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن مكبث.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;


insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000013'::uuid,
  'الإنسان المعاصر في في الحضارة',
  'مسار ثلاثي المراحل يقرأ الهوية والعلاقات والانتباه: متلازمة المحتال، الوحدة، النوم، ثقافة الإلغاء والإدمان، ثم يحوّل ذلك إلى عادة عملية.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'beginner',
  '🧭',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000301'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  1, 1,
  'متلازمة المحتال',
  'استمع إلى الحلقة واكتب موقفاً شعرت فيه أنك لا تستحق منصبك، ثم اكتب دليلاً واحداً يناقض ذلك.',
  'podcast',
  'db977af4-6447-48fe-93d7-632ae316e0c5'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن متلازمة المحتال.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000302'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  2, 1,
  'قوة الصداقة',
  'حلقة عن أصحاب أنا وأنت: ما الذي يجعل الصداقة علاقة لا مجرد عادة؟',
  'podcast',
  '012e3f67-f7c9-470c-912a-4cfb8030ec32'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن الصداقة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000303'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  3, 1,
  'سمِّ الشعور',
  'اكتب شعوراً يزورك كثيراً ومتى يظهر، دون أن تحكم عليه.',
  'tip',
  null,
  null,
  'تسمية الشعور بدقة أولى خطوات فهمه.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000304'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  4, 2,
  'الوحدة',
  'استمع إلى الحلقة، ثم حدّد فرقاً بين وحدة تختارها ووحدة تُفرض عليك.',
  'podcast',
  'd52aceb0-d131-49f4-9671-1d81a03c678f'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن الوحدة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000305'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  5, 2,
  'لماذا النوم صعب؟',
  'حلقة عن صعوبة النوم في أيامنا، مع ملاحظة عادة واحدة تؤثر على نومك.',
  'podcast',
  'df1b87d3-59c2-4a4e-b275-74b5665ef3a5'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن النوم.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000306'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  6, 2,
  'جرّب تعديلاً صغيراً',
  'غيّر عادة واحدة مرتبطة بنومك لمدة ٧ أيام، وسجّل الأثر كل صباح.',
  'tip',
  null,
  null,
  'التعديل الصغير المتكرر أفضل من الحل الكبير المؤجل.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000307'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  7, 3,
  'ثقافة الإلغاء',
  'حلقة عن حدود النقد والسخرية في المجتمع، ومتى يتحوّل الرأي إلى إقصاء.',
  'podcast',
  'd394ab16-1519-41aa-87cc-661ba3a74784'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن ثقافة الإلغاء.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000308'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  8, 3,
  'اكتشف إدمانك',
  'حلقة عن الإدمان الذي قد لا نلاحظه، خصوصاً إدمان الانتباه والشاشات.',
  'podcast',
  '5cf46807-08e5-4adf-a85a-c2ad565387f3'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن الإدمان.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000309'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  9, 3,
  'ما الذي يسحب انتباهك؟',
  'اكتب ثلاثة أشياء سحبت انتباهك هذا الأسبوع، وواحداً تقرّر تقليله.',
  'reflection',
  null,
  null,
  'استعادة الانتباه تبدأ بمعرفة أين يذهب.',
  25,
  'خطوة تأملية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;


-- 5) Verification ----------------------------------------------------------
select
  (select name_ar from public.hosts where slug = 'mohamed-saadani') as presenter,
  (select count(*) from public.podcasts where host_id = 'd3000000-0000-4000-8000-000000000001'::uuid) as podcasts,
  (select count(*) from public.episodes where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid) as episodes,
  (select count(*) from public.episodes where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid and audio_url like '%&amp;%') as broken_audio_links,
  (select count(*) from public.learning_paths where id::text like 'd3000000-0000-4000-8000-00000000001%') as courses;

commit;

-- ============================================================
-- FILE: 20261128230000_progress_integrity_and_atomic_actions.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261129000000_browser_listening_precision.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261129000100_catalog_integrity_and_real_numbers.sql
-- ============================================================

-- Evidence-based catalog cleanup. No deletion is based on a title alone.
--
-- Evidence gathered before writing this migration:
--   * 785 same-podcast/same-title rows all have DIFFERENT audio URLs, so they
--     are real episodes with repeated titles and must be kept.
--   * 463 episodes containing "سورة" are unique rows with unique audio; they
--     are real recitation/tafsir content, not duplicates.
--   * 253 rows are exact content duplicates after normalising HTML entities in
--     audio_url (&amp; -> &) and comparing a case-insensitive title.
--   * 8 podcast rows carry invented plays_count values (3.2M-8.5M) while their
--     real episode plays sum to 53k-167k. Those numbers are replaced by the
--     sum of the actual episode plays_count values.
--
-- The migration is idempotent: a second run finds no duplicate rows to delete.
-- Keep the temporary map and every use inside one statement because the SQL
-- Editor may execute statements through different pooled connections.

do $dedupe$
begin
create temp table if not exists sada_episode_dupe_map as
with normalised as (
  select
    id,
    replace(coalesce(audio_url, ''), '&amp;', '&') as audio_norm,
    lower(btrim(title)) as title_norm,
    published_at
  from public.episodes
  where audio_url is not null and btrim(title) <> ''
),
ranked as (
  select
    id,
    audio_norm,
    title_norm,
    row_number() over (
      partition by audio_norm, title_norm
      order by published_at asc nulls last, id asc
    ) as rn
  from normalised
),
keepers as (
  select id as keep_id, audio_norm, title_norm from ranked where rn = 1
)
select duplicates.id as delete_id, keepers.keep_id
from ranked duplicates
join keepers
  on keepers.audio_norm = duplicates.audio_norm
 and keepers.title_norm = duplicates.title_norm
where duplicates.rn > 1;

-- Preserve every real user action by repointing it to the canonical episode.
update public.listening_sessions s
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where s.episode_id = m.delete_id;

update public.listening_credit_events e
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where e.episode_id = m.delete_id;

-- Unique per user+episode tables: drop the redundant row only when the user
-- already has the canonical one; otherwise move it across.
delete from public.listening_history lh
 using sada_episode_dupe_map m
 where lh.episode_id = m.delete_id
   and exists (
     select 1 from public.listening_history keep
      where keep.user_id = lh.user_id and keep.episode_id = m.keep_id
   );

update public.listening_history lh
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where lh.episode_id = m.delete_id;

delete from public.episode_favorites f
 using sada_episode_dupe_map m
 where f.episode_id = m.delete_id
   and exists (
     select 1 from public.episode_favorites keep
      where keep.user_id = f.user_id and keep.episode_id = m.keep_id
   );

update public.episode_favorites f
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where f.episode_id = m.delete_id;

delete from public.listening_credit_state c
 using sada_episode_dupe_map m
 where c.episode_id = m.delete_id
   and exists (
     select 1 from public.listening_credit_state keep
      where keep.user_id = c.user_id and keep.episode_id = m.keep_id
   );

update public.listening_credit_state c
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where c.episode_id = m.delete_id;

update public.episode_bookmarks b
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where b.episode_id = m.delete_id;

update public.episode_notes n
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where n.episode_id = m.delete_id;

delete from public.episodes e
 using sada_episode_dupe_map m
 where e.id = m.delete_id;

drop table sada_episode_dupe_map;
end
$dedupe$;

-- A duplicated podcast shell with no episodes left is not a separate show.
-- Podcast favourites are preserved; a shell with favourites is never deleted.
delete from public.podcasts p
 where not exists (select 1 from public.episodes e where e.podcast_id = p.id)
   and not exists (select 1 from public.favorites f where f.podcast_id = p.id)
   and exists (
     select 1 from public.podcasts other
      where other.id <> p.id
        and lower(btrim(other.title)) = lower(btrim(p.title))
   );

-- Replace invented seed play counts with the sum of real episode plays.
update public.podcasts p
   set plays_count = coalesce((
         select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id
       ), 0)::integer
 where p.plays_count > 10 * greatest(coalesce((
         select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id
       ), 0), 1)
   and p.plays_count > 10000;

update public.podcasts p
   set episodes_count = (select count(*) from public.episodes e where e.podcast_id = p.id)::integer;

-- Stop exact repeats entering the catalog again.
create unique index if not exists episodes_canonical_audio_idx
  on public.episodes (
    podcast_id,
    lower(btrim(title)),
    replace(coalesce(audio_url, ''), '&amp;', '&')
  );

-- ============================================================
-- FILE: 20261129010000_push_coverage_audit.sql
-- ============================================================

-- Push coverage must be truthful: a saved device token is not enough, the
-- user's master switch is authoritative for scheduled pushes as well.
--
-- Before this migration, enqueue_notification returned pushSubscription and
-- deviceToken even when push_enabled=false. The digest's drain path checked the
-- switch, but the scheduled tip/reminder/streak path did not, so a user who had
-- turned device notifications off could still receive one.

create or replace function public.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null,
  p_day date default current_date,
  p_force boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_inserted integer;
  v_id uuid;
  v_subscription jsonb;
  v_platform text;
  v_device_token text;
  v_push_enabled boolean;
begin
  if not p_force and not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

  if p_type in ('tip', 'reminder', 'streak_lost') then
    insert into public.notification_deliveries (user_id, type, sent_on)
    values (p_user_id, p_type, p_day)
    on conflict do nothing;
    get diagnostics v_inserted = row_count;

    if v_inserted = 0 and not p_force then
      return jsonb_build_object('success', false, 'reason', 'duplicate');
    end if;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link)
  returning id into v_id;

  select push_subscription, push_platform, device_token, push_enabled
  into v_subscription, v_platform, v_device_token, v_push_enabled
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'notificationId', v_id,
    'pushSubscription', case when coalesce(v_push_enabled, false) then coalesce(v_subscription, 'null'::jsonb) else 'null'::jsonb end,
    'pushPlatform', case when coalesce(v_push_enabled, false) then coalesce(v_platform, 'web') else null end,
    'deviceToken', case when coalesce(v_push_enabled, false) then coalesce(v_device_token, '') else '' end
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date, boolean)
  to service_role;

-- Read-only coverage report for operations. It counts only real, usable
-- devices; a stale token or a disabled switch is never counted as covered.
create or replace function public.push_coverage_report()
returns jsonb
language sql
stable
security definer
set search_path = public
as $fn$
  select jsonb_build_object(
    'users', (select count(*) from public.notification_settings),
    'enabled', (select count(*) from public.notification_settings where coalesce(push_enabled, false)),
    'androidTokens', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and device_token is not null and btrim(device_token) <> ''),
    'webSubscriptions', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and push_subscription is not null and push_subscription <> 'null'::jsonb),
    'coveredUsers', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and ((device_token is not null and btrim(device_token) <> '') or (push_subscription is not null and push_subscription <> 'null'::jsonb))),
    'missingDevices', (select count(*) from public.notification_settings where coalesce(push_enabled, false) and ((device_token is null or btrim(device_token) = '') and (push_subscription is null or push_subscription = 'null'::jsonb)))
  );
$fn$;

revoke all on function public.push_coverage_report() from public, anon, authenticated;
grant execute on function public.push_coverage_report() to service_role;

-- ============================================================
-- FILE: 20261129020000_professional_notification_copy.sql
-- ============================================================

-- Professional notification copy: every producer writes wording that is
-- derived from real rows (mission title/XP, achievement, episode/podcast/host,
-- local deadline, app version) and every link points to a real app screen.
--
-- This also removes the legacy "test delivery" RPC and the junk rows it left
-- behind. Safe to re-run; no temp tables and no DO blocks.

-- ---------------------------------------------------------------------------
-- 1) Delete the test path and its output
-- ---------------------------------------------------------------------------

drop function if exists public.create_my_test_notification(text, text, text);

delete from public.notifications
where coalesce(title, '') ilike '%تجريبي%'
   or coalesce(body, '') ilike '%تجريبي%'
   or coalesce(title, '') ilike '%اختبار إشعار%'
   or coalesce(body, '') ilike '%اختبار إشعار%'
   or coalesce(title, '') ilike '%اختبار توصيل%'
   or coalesce(body, '') ilike '%اختبار توصيل%'
   or coalesce(title, '') ilike '%وصل الإشعار بنجاح%'
   or coalesce(body, '') ilike '%وصل الإشعار بنجاح%'
   or coalesce(title, '') ilike '%حقسقسق%'
   or coalesce(body, '') ilike '%حقسقسق%';

-- ---------------------------------------------------------------------------
-- 2) Shared link helpers: notifications never leave the app
-- ---------------------------------------------------------------------------

create or replace function public.safe_notification_link(p_link text)
returns text
language sql
immutable
set search_path = public
as $fn$
  select case
    when p_link is null then null
    when btrim(p_link) = '' then null
    when p_link in (
      '/', '/podcasts', '/hosts', '/missions', '/progress', '/downloads',
      '/favorites', '/notifications', '/notifications/settings', '/profile',
      '/settings', '/updates', '/journal', '/life-wheel', '/learning-paths',
      '/leaderboard', '/achievements', '/admin'
    ) then p_link
    when p_link ~ '^/(podcasts|hosts)/[^/?#]+$' then p_link
    else null
  end;
$fn$;

revoke all on function public.safe_notification_link(text) from public, anon, authenticated;

create or replace function public.notification_destination_label(p_link text)
returns text
language sql
immutable
set search_path = public
as $fn$
  select case
    when p_link = '/' then 'الصفحة الرئيسية'
    when p_link = '/missions' then 'صفحة المهام'
    when p_link = '/achievements' then 'صفحة الإنجازات'
    when p_link = '/podcasts' then 'صفحة البودكاست'
    when p_link like '/podcasts/%' then 'الحلقة'
    when p_link = '/hosts' then 'صفحة المقدمين'
    when p_link like '/hosts/%' then 'صفحة المقدم'
    when p_link = '/updates' then 'صفحة التحديثات'
    when p_link = '/notifications' then 'مركز الإشعارات'
    when p_link = '/learning-paths' then 'مسارات التعلّم'
    when p_link = '/leaderboard' then 'لوحة الترتيب'
    when p_link = '/life-wheel' then 'عجلة الحياة'
    when p_link = '/progress' then 'صفحة التقدّم'
    when p_link = '/profile' then 'الملف الشخصي'
    when p_link = '/settings' or p_link = '/notifications/settings' then 'صفحة الإعدادات'
    when p_link = '/downloads' then 'التنزيلات'
    when p_link = '/favorites' then 'المفضّلة'
    when p_link = '/journal' then 'اليوميات'
    else null
  end;
$fn$;

revoke all on function public.notification_destination_label(text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 3) Owner-checked event writer: valid types, non-empty copy, safe link
-- ---------------------------------------------------------------------------

-- Internal writer used by SECURITY DEFINER triggers. It has no self-check:
-- an admin approving a proof is a different auth.uid() from the mission owner,
-- but the notification still belongs to the owner.
create or replace function public.insert_notification_event(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null
)
returns void
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  if coalesce(p_type, '') not in (
    'tip', 'reminder', 'streak_lost', 'mission_assigned', 'mission_completed',
    'achievement', 'new_episode', 'app_update', 'admin'
  ) then
    return;
  end if;

  if coalesce(btrim(p_title), '') = '' then
    return;
  end if;

  p_link := public.safe_notification_link(p_link);

  if not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, p_type, p_title, coalesce(p_body, ''), p_link);
end;
$fn$;

revoke all on function public.insert_notification_event(uuid, text, text, text, text)
  from public, anon, authenticated;

-- The only browser-callable writer: a signed-in user may only notify themself.
create or replace function public.create_notification_event(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null
)
returns void
language plpgsql
security definer
set search_path = public, auth
as $fn$
begin
  if p_user_id <> coalesce(auth.uid(), p_user_id) then
    return;
  end if;

  perform public.insert_notification_event(p_user_id, p_type, p_title, p_body, p_link);
end;
$fn$;

revoke all on function public.create_notification_event(uuid, text, text, text, text)
  from public, anon;
grant execute on function public.create_notification_event(uuid, text, text, text, text)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3b) The scheduled enqueue no longer has a force/bypass parameter
-- ---------------------------------------------------------------------------

drop function if exists public.enqueue_notification(uuid, text, text, text, text, date, boolean);

create or replace function public.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_body text default '',
  p_link text default null,
  p_day date default current_date
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_inserted integer;
  v_id uuid;
  v_subscription jsonb;
  v_platform text;
  v_device_token text;
  v_push_enabled boolean;
begin
  if coalesce(p_type, '') not in (
    'tip', 'reminder', 'streak_lost', 'mission_assigned', 'mission_completed',
    'achievement', 'new_episode', 'app_update', 'admin'
  ) or coalesce(btrim(p_title), '') = '' then
    return jsonb_build_object('success', false, 'reason', 'invalid_notification');
  end if;

  if not exists (
    select 1
    from public.notification_settings as s
    where s.user_id = p_user_id
      and coalesce(s.types_enabled, '{}'::text[]) @> array[p_type]
  ) then
    return jsonb_build_object('success', false, 'reason', 'disabled');
  end if;

  -- Only scheduled daily notifications are deduplicated per local day.
  if p_type in ('tip', 'reminder', 'streak_lost') then
    insert into public.notification_deliveries (user_id, type, sent_on)
    values (p_user_id, p_type, p_day)
    on conflict do nothing;
    get diagnostics v_inserted = row_count;

    if v_inserted = 0 then
      return jsonb_build_object('success', false, 'reason', 'duplicate');
    end if;
  end if;

  insert into public.notifications (user_id, type, title, body, link)
  values (
    p_user_id, p_type, p_title, coalesce(p_body, ''),
    public.safe_notification_link(p_link)
  )
  returning id into v_id;

  select push_subscription, push_platform, device_token, push_enabled
  into v_subscription, v_platform, v_device_token, v_push_enabled
  from public.notification_settings
  where user_id = p_user_id;

  return jsonb_build_object(
    'success', true,
    'notificationId', v_id,
    'pushSubscription', case when coalesce(v_push_enabled, false) then coalesce(v_subscription, 'null'::jsonb) else 'null'::jsonb end,
    'pushPlatform', case when coalesce(v_push_enabled, false) then v_platform else null end,
    'deviceToken', case when coalesce(v_push_enabled, false) then coalesce(v_device_token, '') else '' end
  );
end;
$fn$;

revoke all on function public.enqueue_notification(uuid, text, text, text, text, date)
  from public, anon, authenticated;
grant execute on function public.enqueue_notification(uuid, text, text, text, text, date)
  to service_role;

-- ---------------------------------------------------------------------------
-- 4) Missions: real title, type, XP reward and local deadline
-- ---------------------------------------------------------------------------

create or replace function public.notify_mission_event()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_mission public.missions%rowtype;
  v_type text;
  v_title text;
  v_body text;
  v_kind text;
  v_xp int;
  v_zone text;
  v_due text;
begin
  select * into v_mission from public.missions where id = new.mission_id;
  if not found then
    return null;
  end if;

  v_kind := case v_mission.type
    when 'weekly' then 'الأسبوعية'
    when 'challenge' then 'التحدي'
    else 'اليومية'
  end;
  v_xp := greatest(coalesce(v_mission.xp_reward, 0), 0);

  select timezone into v_zone from public.notification_settings where user_id = new.user_id;
  v_due := case
    when new.due_at is null then ''
    else '، والموعد ' || (new.due_at at time zone coalesce(nullif(v_zone, ''), 'UTC'))::date::text
  end;

  if tg_op = 'INSERT' then
    v_type := 'mission_assigned';
    if coalesce(new.request_status, 'auto') = 'pending' then
      v_title := 'طلب المهمة قيد المراجعة';
      v_body := 'استلمنا طلبك للمهمة «' || coalesce(v_mission.title, 'مهمة') ||
                '». هتظهر في صفحة المهام بعد موافقة الأدمن.';
    else
      v_title := 'مهمة ' || v_kind || ' جديدة';
      v_body := 'أُضيفت مهمة «' || coalesce(v_mission.title, 'مهمة') ||
                '» إلى صفحة المهام. المكافأة: ' || v_xp || ' نقطة XP' || v_due || '.';
    end if;
  elsif tg_op = 'UPDATE' and new.status = 'completed'
        and coalesce(old.status, '') <> 'completed' then
    v_type := 'mission_completed';
    v_title := 'اكتملت مهمة';
    v_body := 'أكملت مهمة «' || coalesce(v_mission.title, 'مهمة') ||
              '»، ورُصدت لك ' || v_xp || ' نقطة XP.';
  elsif tg_op = 'UPDATE' and coalesce(old.request_status, '') = 'pending'
        and new.request_status = 'approved' then
    v_type := 'mission_assigned';
    v_title := 'مهمة جاهزة للبدء';
    v_body := 'وُوافق على مهمة «' || coalesce(v_mission.title, 'مهمة') ||
              '». المكافأة: ' || v_xp || ' نقطة XP' || v_due || '. ابدأها من صفحة المهام.';
  else
    return null;
  end if;

  perform public.insert_notification_event(
    new.user_id, v_type, v_title, v_body, '/missions'
  );
  return null;
end;
$fn$;

drop trigger if exists notify_mission_event_trigger on public.user_missions;
create trigger notify_mission_event_trigger
  after insert or update of status, request_status on public.user_missions
  for each row execute function public.notify_mission_event();

-- ---------------------------------------------------------------------------
-- 5) Achievements: the unlock reason is a real threshold, not the raw id
-- ---------------------------------------------------------------------------

create or replace function public.achievement_notification_copy(p_id text)
returns table(label text, reason text)
language sql
immutable
set search_path = public
as $fn$
  with map(id, label, reason) as (
    values
      ('first_step'::text, 'أول خطوة'::text, 'إكمال أول مهمة'::text),
      ('streak_7'::text, '7 أيام متتالية'::text, 'الحفاظ على سلسلة 7 أيام'::text),
      ('reader'::text, 'قارئ نشط'::text, 'إكمال 5 مهام'::text),
      ('disciplined'::text, 'منضبط'::text, 'إكمال 15 مهمة'::text),
      ('inspired'::text, 'ملهم'::text, 'جمع 300 نقطة XP'::text),
      ('pro'::text, 'محترف'::text, 'جمع 1000 نقطة XP'::text),
      ('streak_30'::text, '30 يوماً'::text, 'الحفاظ على سلسلة 30 يوماً'::text),
      ('listener'::text, 'مستمع مميز'::text, 'الاستماع إلى 10 حلقات'::text),
      ('missions_50'::text, '50 مهمة'::text, 'إكمال 50 مهمة'::text),
      ('missions_100'::text, '100 مهمة'::text, 'إكمال 100 مهمة'::text),
      ('streak_14'::text, '14 يوماً'::text, 'الحفاظ على سلسلة 14 يوماً'::text),
      ('xp_5000'::text, 'خبير'::text, 'جمع 5000 نقطة XP'::text),
      ('podcasts_25'::text, '25 حلقة'::text, 'الاستماع إلى 25 حلقة'::text),
      ('xp_2500'::text, 'متقدم'::text, 'جمع 2500 نقطة XP'::text),
      ('missions_25'::text, '25 مهمة'::text, 'إكمال 25 مهمة'::text),
      ('streak_3'::text, '3 أيام'::text, 'الحفاظ على سلسلة 3 أيام'::text)
  ),
  picked as (
    select m.label, m.reason from map m where m.id = p_id
  )
  select label, reason from picked
  union all
  select
    coalesce(nullif(btrim(coalesce(p_id, '')), ''), 'إنجاز') as label,
    'تحقيق هدف داخل التطبيق'::text as reason
  where not exists (select 1 from picked);
$fn$;

revoke all on function public.achievement_notification_copy(text) from public, anon, authenticated;

create or replace function public.notify_achievement_event()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_label text;
  v_reason text;
begin
  select label, reason into v_label, v_reason
  from public.achievement_notification_copy(new.achievement_id);

  perform public.insert_notification_event(
    new.user_id,
    'achievement',
    'إنجاز جديد: ' || v_label,
    'فتحت إنجاز «' || v_label || '» بعد ' || v_reason || '.',
    '/achievements'
  );
  return null;
end;
$fn$;

drop trigger if exists notify_achievement_event_trigger on public.user_achievements;
create trigger notify_achievement_event_trigger
  after insert on public.user_achievements
  for each row execute function public.notify_achievement_event();

-- ---------------------------------------------------------------------------
-- 6) New episodes: episode, podcast and host names from the database
-- ---------------------------------------------------------------------------

create or replace function public.notify_new_episode()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $fn$
declare
  v_host_id uuid;
  v_host_name text;
  v_podcast_title text;
  v_episode_title text;
  v_source_name text;
  v_title text;
  v_body text;
  v_follower record;
begin
  select p.host_id, p.title
    into v_host_id, v_podcast_title
    from public.podcasts p
   where p.id = new.podcast_id;

  if v_host_id is null then
    return null;
  end if;

  select name_ar into v_host_name from public.hosts where id = v_host_id;

  v_episode_title := nullif(btrim(coalesce(new.title, '')), '');
  if v_episode_title is null then
    v_episode_title := 'حلقة جديدة';
  end if;
  v_source_name := coalesce(nullif(btrim(coalesce(v_host_name, '')), ''), v_podcast_title, 'سدى');

  v_title := 'حلقة جديدة: ' || v_episode_title;
  v_body := 'نشر ' || v_source_name || ' حلقة «' || v_episode_title ||
            '» في بودكاست «' || coalesce(v_podcast_title, 'سدى') ||
            '». افتح الحلقة من صفحة البودكاست.';

  for v_follower in
    select user_id from public.host_follows where host_id = v_host_id
  loop
    perform public.insert_notification_event(
      v_follower.user_id,
      'new_episode',
      v_title,
      v_body,
      '/podcasts/' || new.podcast_id::text
    );
  end loop;

  return null;
end;
$fn$;

drop trigger if exists notify_new_episode_trigger on public.episodes;
create trigger notify_new_episode_trigger
  after insert on public.episodes
  for each row execute function public.notify_new_episode();

-- ---------------------------------------------------------------------------
-- 7) Admin messages keep the admin's facts and only add a real destination
-- ---------------------------------------------------------------------------

create or replace function public.admin_send_notification(
  p_user_id uuid, p_title text, p_body text, p_link text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_link text := public.safe_notification_link(p_link);
  v_destination text := public.notification_destination_label(v_link);
  v_body text;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  if p_title is null or btrim(p_title) = '' then
    raise exception 'العنوان مطلوب';
  end if;

  if exists (
    select 1 from public.notification_settings s
    where s.user_id = p_user_id
      and not (coalesce(s.types_enabled, '{}'::text[]) @> array['admin']::text[])
  ) then
    return jsonb_build_object('success', true, 'sent', 0, 'reason', 'disabled');
  end if;

  v_body := btrim(coalesce(p_body, '') ||
    case when v_destination is null then '' else ' افتح ' || v_destination || '.' end);

  insert into public.notifications (user_id, type, title, body, link)
  values (p_user_id, 'admin', left(p_title, 200), left(v_body, 1000), v_link);

  return jsonb_build_object('success', true, 'sent', 1);
end;
$fn$;

create or replace function public.admin_broadcast_notification(
  p_title text, p_body text, p_link text default null
)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_count int;
  v_link text := public.safe_notification_link(p_link);
  v_destination text := public.notification_destination_label(v_link);
  v_body text;
begin
  if not public.admin_is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  if p_title is null or btrim(p_title) = '' then
    raise exception 'العنوان مطلوب';
  end if;

  v_body := btrim(coalesce(p_body, '') ||
    case when v_destination is null then '' else ' افتح ' || v_destination || '.' end);

  insert into public.notifications (user_id, type, title, body, link)
  select u.id, 'admin', left(p_title, 200), left(v_body, 1000), v_link
  from auth.users u
  where not exists (
    select 1 from public.notification_settings s
    where s.user_id = u.id
      and not (coalesce(s.types_enabled, '{}'::text[]) @> array['admin']::text[])
  );

  get diagnostics v_count = row_count;
  return jsonb_build_object('success', true, 'sent', v_count);
end;
$fn$;

revoke all on function public.admin_send_notification(uuid, text, text, text) from public, anon;
grant execute on function public.admin_send_notification(uuid, text, text, text) to authenticated;
revoke all on function public.admin_broadcast_notification(text, text, text) from public, anon;
grant execute on function public.admin_broadcast_notification(text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 8) Correct the daily-tip facts that were stated too strongly or wrongly
-- ---------------------------------------------------------------------------

update public.tips
   set text_ar = 'الخلية البشرية تحتوي على آلاف الأنواع المختلفة من البروتينات، ولكل نوع وظيفة محددة.',
       author_or_source = 'UniProt / NCBI'
 where text_ar = 'الخلية الواحدة تحتوي على ملياري نوع من البروتينات المختلفة';

update public.tips
   set text_ar = 'طبقاً للنسبية الخاصة، يتباطأ الزمن المقاس لجسم متحرك كلما اقتربت سرعته من سرعة الضوء، بينما تظل سرعة الضوء ثابتة في كل الأطر المرجعية.',
       author_or_source = 'NASA'
 where text_ar = 'لو سرنا بسرعة الضوء لوقف الزمن بالنسبة لنا';

update public.tips
   set text_ar = 'الدماغ البشري يمثل نحو 2% من وزن الجسم ويستهلك نحو 20% من طاقته في حالة الراحة.',
       author_or_source = 'NIH'
 where text_ar = 'الدماغ البشري يستهلك 20% من طاقة الجسم رغم أنه 2% من وزنه';

update public.tips
   set text_ar = 'المادة العادية تمثل نحو 5% من كوننا، والباقي مادة مظلمة وطاقة مظلمة.',
       author_or_source = 'NASA'
 where text_ar = 'كل ما نعرفه عن الكون يمثل 5% فقط، والباقي مظلم';

update public.tips
   set text_ar = 'المشي المنتظم، نحو 150 دقيقة أسبوعياً بشدة معتدلة، يرتبط بانخفاض خطر أمراض القلب.',
       author_or_source = 'منظمة الصحة العالمية'
 where text_ar = 'المشي 30 دقيقة يومياً يقلل خطر أمراض القلب بنسبة 35%';

update public.tips
   set text_ar = 'يوصى البالغون بنوم 7 إلى 9 ساعات يومياً، والحرمان المزمن من النوم يضعف المناعة والتركيز.',
       author_or_source = 'CDC'
 where text_ar = 'النوم 7-8 ساعات يقوي جهاز المناعة';

update public.tips
   set text_ar = 'احتياج السوائل يختلف بالوزن والنشاط والحرارة؛ اشرب عندما تشعر بالعطش واجعل لون البول فاتحاً.',
       author_or_source = 'NIH'
 where text_ar = 'اشرب 8 أكواب ماء يومياً على الأقل';

update public.tips
   set text_ar = 'الإفطار المغذّي يمد الجسم بالطاقة ويرتبط بتحسين التركيز لدى بعض الأشخاص.',
       author_or_source = 'Harvard Health'
 where text_ar = 'تناول الإفطار كل يوم يحسن التركيز والأداء';

update public.tips
   set text_ar = 'الوقوف والحركة لدقائق كل ساعة يقلل آثار الجلوس الطويل على الجسم.',
       author_or_source = 'منظمة الصحة العالمية'
 where text_ar = 'الوقوف لمدة دقيقة كل ساعة يقلل آثار الجلوس الطويل';

update public.tips
   set text_ar = 'التنفس البطيء المنضبط قد يساعد على تهدئة الجهاز العصبي وتقليل الشعور بالتوتر.',
       author_or_source = 'NIH'
 where text_ar = 'التنفس العميق لمدة 5 دقائق يخفض التوتر';

update public.tips
   set text_ar = 'تقليل السكر المضاف يساعد على ضبط السعرات ويقلل خطر تسوس الأسنان.',
       author_or_source = 'منظمة الصحة العالمية'
 where text_ar = 'قلل السكر المضاف، وستلاحظ تحسناً في طاقتك خلال أسبوع';

update public.tips
   set text_ar = 'الممارسة المنتظمة للتأمل أو التنفس الواعي قد تساعد في تقليل أعراض القلق لدى بعض الأشخاص.',
       author_or_source = 'APA'
 where text_ar = 'التأمل 10 دقائق يومياً يقلل القلق بنسبة 40%';

update public.tips
   set text_ar = 'كتابة ثلاثة أشياء ممتن لها يومياً ترتبط بتحسين الرفاه النفسي لدى بعض الأشخاص.',
       author_or_source = 'APA'
 where text_ar = 'اليومية اليومية: اكتب 3 أشياء ممتن لها كل صباح';

update public.tips
   set text_ar = 'المشي في الطبيعة يرتبط بانخفاض مستويات الكورتيزول وتحسين المزاج.',
       author_or_source = 'APA'
 where text_ar = 'المشي في الطبيعة يخفض هرمون التوتر بنسبة 20%';

-- ============================================================
-- FILE: 20261129030000_tip_dedupe_and_copy_cleanup.sql
-- ============================================================

-- Cleanup after a remote `db push` replayed old seed migrations on a database
-- that already had data. The seed inserts are plain INSERTs, so tips were
-- duplicated. Two wording lines were also rules of thumb presented as facts.
-- Safe to re-run.

-- Keep the oldest row for every identical tip and remove the rest.
with ranked as (
  select
    id,
    row_number() over (
      partition by text_ar, coalesce(author_or_source, ''), category_id, type
      order by created_at asc nulls last, id asc
    ) as rn
  from public.tips
)
delete from public.tips t
using ranked r
where t.id = r.id
  and r.rn > 1;

-- Prevent the same duplication from happening again.
create unique index if not exists tips_unique_copy_idx
  on public.tips (
    text_ar,
    coalesce(author_or_source, ''),
    coalesce(category_id::text, ''),
    type
  );

-- A reading habit is advice, not a guaranteed two-week outcome.
update public.tips
   set text_ar = 'تخصيص وقت منتظم للقراءة، حتى لو كان 20 دقيقة يومياً، قد يساعد على بناء عادة القراءة.',
       author_or_source = 'توجيه عام',
       type = 'advice'
 where text_ar = 'خصص 20 دقيقة يومياً للقراءة، وستنهي كتاباً كل أسبوعين';

-- 50/30/20 is a budgeting rule of thumb, not a scientific fact.
update public.tips
   set text_ar = 'قاعدة 50/30/20 توجيه ميزانية شائع: 50% للاحتياجات، 30% للرغبات، 20% للادخار، وقد تحتاج لتعديلها حسب ظروفك.',
       author_or_source = 'توجيه مالي شائع',
       type = 'advice'
 where text_ar = 'نظرية 50/30/20: احتياجات 50%، رغبات 30%، ادخار 20%';

-- ============================================================
-- FILE: 20261129040000_catalog_dedupe.sql
-- ============================================================

-- Safe catalog dedupe after `supabase db push` replayed old seed migrations on
-- a database that already had data.
--
-- It removes only rows that are duplicates by a stable natural key, keeps the
-- oldest row, and remaps every foreign key that pointed at a removed row.
-- User data is merged (progress, listening state, history) or de-duplicated
-- (favorites, mission assignments) before the parent row is deleted.
--
-- Review carefully before running: this deletes duplicate catalog rows.

drop table if exists pg_temp.category_remap;
drop table if exists pg_temp.remainder_merge;
drop table if exists pg_temp.tip_remap;
drop table if exists pg_temp.episode_remap;
drop table if exists pg_temp.podcast_remap;
drop table if exists pg_temp.mission_remap;

-- ---------------------------------------------------------------------------
-- 1) Remap tables
-- ---------------------------------------------------------------------------

create temp table category_remap as
select
  id as old_id,
  first_value(id) over (
    partition by btrim(name_ar)
    order by created_at asc nulls last, id asc
  ) as new_id
from public.categories;

-- Remainders split across duplicate category IDs must be merged, not just
-- repointed, because (user_id, category_id) is a primary key.
create temp table remainder_merge as
select
  r.user_id,
  m.new_id as category_id,
  sum(r.remainder)::integer as total_remainder
from public.listening_minute_remainder r
join pg_temp.category_remap m on r.category_id = m.old_id
where m.old_id <> m.new_id
group by r.user_id, m.new_id;

-- Tips are deduped by copy, not by category: category IDs themselves are being
-- merged below, so including category_id here would leave conflicting rows.
create temp table tip_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(text_ar),
      btrim(coalesce(author_or_source, '')),
      type
    order by created_at asc nulls last, id asc
  ) as new_id
from public.tips;

-- Match the evidence-based cleanup already used in
-- 20261129000100_catalog_integrity_and_real_numbers.sql: normalise HTML
-- entities and compare a case-insensitive title, never a title alone.
create temp table episode_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      replace(coalesce(audio_url, ''), '&amp;', '&'),
      lower(btrim(title))
    order by published_at asc nulls last, id asc
  ) as new_id
from public.episodes
where audio_url is not null
  and btrim(audio_url) <> ''
  and btrim(title) <> '';

create temp table podcast_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(title),
      btrim(coalesce(host_name, '')),
      btrim(coalesce(description, '')),
      coalesce(type, '')
    order by created_at asc nulls last, id asc
  ) as new_id
from public.podcasts;

create temp table mission_remap as
select
  id as old_id,
  first_value(id) over (
    partition by
      btrim(title),
      btrim(coalesce(description, '')),
      coalesce(type, ''),
      coalesce(difficulty, ''),
      xp_reward,
      duration_minutes
    order by created_at asc nulls last, id asc
  ) as new_id
from public.missions;

-- ---------------------------------------------------------------------------
-- 2) Tips: remove copy duplicates and replace the category-aware unique index
-- ---------------------------------------------------------------------------

delete from public.tips t
using pg_temp.tip_remap m
where t.id = m.old_id
  and m.old_id <> m.new_id;

drop index if exists public.tips_unique_copy_idx;

create unique index tips_unique_copy_idx
  on public.tips (
    btrim(text_ar),
    btrim(coalesce(author_or_source, '')),
    type
  );

-- ---------------------------------------------------------------------------
-- 3) Categories: merge per-user progress, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.category_progress (
  user_id, category_id, xp, missions_completed, minutes_listened,
  created_at, updated_at
)
select
  cp.user_id,
  m.new_id,
  sum(coalesce(cp.xp, 0)),
  sum(coalesce(cp.missions_completed, 0)),
  sum(coalesce(cp.minutes_listened, 0)),
  min(cp.created_at),
  max(cp.updated_at)
from public.category_progress cp
join pg_temp.category_remap m on cp.category_id = m.old_id
where m.old_id <> m.new_id
group by cp.user_id, m.new_id
on conflict (user_id, category_id) do update set
  xp = coalesce(category_progress.xp, 0) + coalesce(excluded.xp, 0),
  missions_completed = coalesce(category_progress.missions_completed, 0) + coalesce(excluded.missions_completed, 0),
  minutes_listened = coalesce(category_progress.minutes_listened, 0) + coalesce(excluded.minutes_listened, 0),
  updated_at = greatest(category_progress.updated_at, excluded.updated_at);

delete from public.category_progress cp
using pg_temp.category_remap m
where cp.category_id = m.old_id
  and m.old_id <> m.new_id;

-- Merge remainder seconds and carry completed minutes into category_progress.
do $$
declare
  r record;
  v_old integer;
  v_total integer;
  v_minutes integer;
begin
  for r in select * from pg_temp.remainder_merge loop
    select remainder into v_old
    from public.listening_minute_remainder
    where user_id = r.user_id and category_id = r.category_id
    for update;

    v_old := coalesce(v_old, 0);
    v_total := v_old + r.total_remainder;
    v_minutes := floor(v_total::numeric / 60.0)::integer;

    insert into public.listening_minute_remainder (user_id, category_id, remainder)
    values (r.user_id, r.category_id, v_total % 60)
    on conflict (user_id, category_id) do update
      set remainder = excluded.remainder;

    if v_minutes > 0 then
      insert into public.category_progress (
        user_id, category_id, xp, missions_completed, minutes_listened
      )
      values (r.user_id, r.category_id, 0, 0, 0)
      on conflict (user_id, category_id) do nothing;

      update public.category_progress
         set minutes_listened = coalesce(minutes_listened, 0) + v_minutes,
             updated_at = now()
       where user_id = r.user_id
         and category_id = r.category_id;
    end if;
  end loop;
end $$;

delete from public.listening_minute_remainder r
using pg_temp.category_remap m
where r.category_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'categories'
      and c.relname not in ('category_progress', 'listening_minute_remainder')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.category_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.categories c
using pg_temp.category_remap m
where c.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 4) Episodes: merge user state, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.listening_history (
  user_id, episode_id, progress_seconds, completed, updated_at
)
select
  lh.user_id,
  m.new_id,
  max(lh.progress_seconds),
  bool_or(lh.completed),
  max(lh.updated_at)
from public.listening_history lh
join pg_temp.episode_remap m on lh.episode_id = m.old_id
where m.old_id <> m.new_id
group by lh.user_id, m.new_id
on conflict (user_id, episode_id) do update set
  progress_seconds = greatest(listening_history.progress_seconds, excluded.progress_seconds),
  completed = listening_history.completed or excluded.completed,
  updated_at = greatest(listening_history.updated_at, excluded.updated_at);

delete from public.listening_history lh
using pg_temp.episode_remap m
where lh.episode_id = m.old_id
  and m.old_id <> m.new_id;

insert into public.episode_favorites (user_id, episode_id, created_at)
select f.user_id, m.new_id, min(f.created_at)
from public.episode_favorites f
join pg_temp.episode_remap m on f.episode_id = m.old_id
where m.old_id <> m.new_id
group by f.user_id, m.new_id
on conflict (user_id, episode_id) do nothing;

delete from public.episode_favorites f
using pg_temp.episode_remap m
where f.episode_id = m.old_id
  and m.old_id <> m.new_id;

insert into public.listening_credit_state (
  user_id, episode_id, last_credit_at, window_started_at, window_seconds, total_credited
)
select
  s.user_id,
  m.new_id,
  max(s.last_credit_at),
  max(s.window_started_at),
  max(s.window_seconds),
  sum(s.total_credited)
from public.listening_credit_state s
join pg_temp.episode_remap m on s.episode_id = m.old_id
where m.old_id <> m.new_id
group by s.user_id, m.new_id
on conflict (user_id, episode_id) do update set
  last_credit_at = greatest(listening_credit_state.last_credit_at, excluded.last_credit_at),
  window_started_at = greatest(listening_credit_state.window_started_at, excluded.window_started_at),
  window_seconds = greatest(listening_credit_state.window_seconds, excluded.window_seconds),
  total_credited = listening_credit_state.total_credited + excluded.total_credited;

delete from public.listening_credit_state s
using pg_temp.episode_remap m
where s.episode_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'episodes'
      and c.relname not in ('listening_history', 'episode_favorites', 'listening_credit_state')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.episode_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.episodes e
using pg_temp.episode_remap m
where e.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 5) Podcasts: merge favorites, remap all other FKs, delete dupes
-- ---------------------------------------------------------------------------

insert into public.favorites (user_id, podcast_id, created_at)
select f.user_id, m.new_id, min(f.created_at)
from public.favorites f
join pg_temp.podcast_remap m on f.podcast_id = m.old_id
where m.old_id <> m.new_id
group by f.user_id, m.new_id
on conflict (user_id, podcast_id) do nothing;

delete from public.favorites f
using pg_temp.podcast_remap m
where f.podcast_id = m.old_id
  and m.old_id <> m.new_id;

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'podcasts'
      and c.relname not in ('favorites')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.podcast_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.podcasts p
using pg_temp.podcast_remap m
where p.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 6) Missions: drop duplicate assignments, remap the rest, delete dupes
-- ---------------------------------------------------------------------------

delete from public.user_missions um
using pg_temp.mission_remap m
where um.mission_id = m.old_id
  and m.old_id <> m.new_id
  and exists (
    select 1
    from public.user_missions u2
    where u2.user_id = um.user_id
      and u2.mission_id = m.new_id
      and u2.assigned_date = um.assigned_date
  );

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'missions'
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.mission_remap m where t.%I = m.old_id and m.old_id <> m.new_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

delete from public.missions mi
using pg_temp.mission_remap m
where mi.id = m.old_id
  and m.old_id <> m.new_id;

-- ---------------------------------------------------------------------------
-- 7) Prevent the same duplicates from entering again
-- ---------------------------------------------------------------------------

drop index if exists public.episodes_audio_url_uidx;

create unique index if not exists categories_name_ar_uidx
  on public.categories (btrim(name_ar));

create unique index if not exists episodes_canonical_copy_idx
  on public.episodes (
    replace(coalesce(audio_url, ''), '&amp;', '&'),
    lower(btrim(title))
  )
  where audio_url is not null
    and btrim(audio_url) <> ''
    and btrim(title) <> '';

create unique index if not exists podcasts_natural_key_uidx
  on public.podcasts (
    btrim(title),
    btrim(coalesce(host_name, '')),
    btrim(coalesce(description, '')),
    coalesce(type, '')
  );

create unique index if not exists missions_natural_key_uidx
  on public.missions (
    btrim(title),
    btrim(coalesce(description, '')),
    coalesce(type, ''),
    coalesce(difficulty, ''),
    xp_reward,
    duration_minutes
  );

-- ============================================================
-- FILE: 20261129050000_remove_placeholder_episodes.sql
-- ============================================================

-- Remove fake episodes created by old seed migrations.
--
-- Every one of these rows reuses a single Buzzsprout audio URL as a placeholder
-- while generating unique titles, descriptions, durations and play counts.
-- Only the real RSS episode #84 is kept. User actions are moved to that row,
-- then podcast counters are recalculated from the episodes that remain.
--
-- Safe to re-run: after the first run the remap table is empty.

drop table if exists pg_temp.placeholder_episode_remap;

-- The earlier RSS seed can skip this show when its hard-coded podcast ID is
-- absent. Restore the canonical host, show, and episode before remapping users.
insert into public.hosts (
  id, name_ar, slug, photo_url, title_ar, specialty_ar, bio_ar, country,
  is_verified, social_links
)
select
  '01771849-271d-459f-bfa9-be32cd633246'::uuid,
  'عبدالله الحسين',
  'abdullah-alhussein',
  'https://images.unsplash.com/photo-1521119989659-a83eee488004?w=400&h=400&fit=crop&crop=faces',
  'صانع محتوى ومقدّم',
  'كوميديا وحوارات خفيفة',
  'عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.',
  'السعودية',
  true,
  '{"website":"https://rss.buzzsprout.com/2196707.rss"}'::jsonb
where not exists (
  select 1
  from public.hosts h
  where h.id = '01771849-271d-459f-bfa9-be32cd633246'::uuid
     or h.slug = 'abdullah-alhussein'
)
on conflict do nothing;

insert into public.podcasts (
  id, title, description, host_name, host_bio, type, cover_url,
  audience_level, host_id, plays_count, rating_avg
)
select
  '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid,
  'بودكاست يصير خير',
  'بودكاست صوتي ومرئي يستضيف أسماء مؤثرة في قالب بسيط وعفوي من تقديم عبدالله الحسين.',
  'عبدالله الحسين',
  'عبدالله الحسين مقدّم بودكاست يصير خير، يقدم حوارات خفيفة وعفوية مع ضيوف مؤثرين.',
  'comedy',
  'https://storage.buzzsprout.com/0tsv3ccsx758jbj32u9p2q4xwf20?.jpg',
  'beginner',
  h.id,
  0,
  0
from public.hosts h
where (h.id = '01771849-271d-459f-bfa9-be32cd633246'::uuid or h.slug = 'abdullah-alhussein')
  and not exists (
    select 1
    from public.podcasts p
    where p.id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid
       or p.title = 'بودكاست يصير خير'
  )
on conflict do nothing;

insert into public.episodes (
  id, podcast_id, title, description, audio_url, duration_seconds, published_at, plays_count
)
select
  'daf1c5cd-4378-4b42-acf8-d0ca60853292'::uuid,
  p.id,
  '#84 أحب أعترف بالفشل 🤷🏻‍♂️ | عبدالله الربيعة (أبو ربيعة)',
  'حلقة من بودكاست يصير خير مع أبو ربيعة عن دخوله عالم الأعمال وكمال الأجسام وتجربته في صناعة المحتوى.',
  'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3',
  5865,
  '2026-11-18T12:00:00Z'::timestamptz,
  22270
from public.podcasts p
where (p.id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid or p.title = 'بودكاست يصير خير')
  and not exists (
    select 1
    from public.episodes e
    where replace(coalesce(e.audio_url, ''), '&amp;', '&') =
            'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3'
      and lower(btrim(e.title)) = lower(btrim('#84 أحب أعترف بالفشل 🤷🏻‍♂️ | عبدالله الربيعة (أبو ربيعة)'))
  )
order by (p.id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid) desc
limit 1
on conflict do nothing;

do $$
begin
  if not exists (
    select 1
    from public.episodes
    where replace(coalesce(audio_url, ''), '&amp;', '&') =
          'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3'
      and lower(btrim(title)) = lower(btrim('#84 أحب أعترف بالفشل 🤷🏻‍♂️ | عبدالله الربيعة (أبو ربيعة)'))
  ) then
    raise exception 'Could not create or find the canonical RSS episode for podcast يصير خير';
  end if;
end $$;

create temp table placeholder_episode_remap as
with canonical_episode as (
  select id
  from public.episodes
  where replace(coalesce(audio_url, ''), '&amp;', '&') =
        'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3'
    and lower(btrim(title)) = lower(btrim('#84 أحب أعترف بالفشل 🤷🏻‍♂️ | عبدالله الربيعة (أبو ربيعة)'))
  order by published_at asc nulls last, id asc
  limit 1
)
select
  e.id as old_id,
  canonical_episode.id as new_id,
  e.podcast_id as old_podcast_id
from public.episodes e
cross join canonical_episode
where replace(coalesce(e.audio_url, ''), '&amp;', '&') =
        'https://www.buzzsprout.com/2196707/episodes/20137689-84.mp3'
  and e.id <> canonical_episode.id;

-- ---------------------------------------------------------------------------
-- 1) Preserve user data with unique (user, episode) keys
-- ---------------------------------------------------------------------------

delete from public.listening_history lh
using pg_temp.placeholder_episode_remap m
where lh.episode_id = m.old_id
  and exists (
    select 1
    from public.listening_history keep
    where keep.user_id = lh.user_id
      and keep.episode_id = m.new_id
  );

update public.listening_history lh
   set episode_id = m.new_id
  from pg_temp.placeholder_episode_remap m
 where lh.episode_id = m.old_id;

delete from public.episode_favorites f
using pg_temp.placeholder_episode_remap m
where f.episode_id = m.old_id
  and exists (
    select 1
    from episode_favorites keep
    where keep.user_id = f.user_id
      and keep.episode_id = m.new_id
  );

update public.episode_favorites f
   set episode_id = m.new_id
  from pg_temp.placeholder_episode_remap m
 where f.episode_id = m.old_id;

insert into public.listening_credit_state (
  user_id, episode_id, last_credit_at, window_started_at, window_seconds, total_credited
)
select
  s.user_id,
  m.new_id,
  max(s.last_credit_at),
  max(s.window_started_at),
  max(s.window_seconds),
  sum(s.total_credited)
from public.listening_credit_state s
join pg_temp.placeholder_episode_remap m on s.episode_id = m.old_id
group by s.user_id, m.new_id
on conflict (user_id, episode_id) do update set
  last_credit_at = greatest(listening_credit_state.last_credit_at, excluded.last_credit_at),
  window_started_at = greatest(listening_credit_state.window_started_at, excluded.window_started_at),
  window_seconds = greatest(listening_credit_state.window_seconds, excluded.window_seconds),
  total_credited = listening_credit_state.total_credited + excluded.total_credited;

delete from public.listening_credit_state s
using pg_temp.placeholder_episode_remap m
where s.episode_id = m.old_id;

-- ---------------------------------------------------------------------------
-- 2) Repoint every other foreign key to the real episode
-- ---------------------------------------------------------------------------

do $$
declare r record;
begin
  for r in
    select n.nspname as table_schema, c.relname as table_name, a.attname as column_name
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = c.oid and a.attnum = any(con.conkey)
    join pg_class ref on ref.oid = con.confrelid
    join pg_namespace rn on rn.oid = ref.relnamespace
    where con.contype = 'f'
      and n.nspname = 'public'
      and rn.nspname = 'public'
      and ref.relname = 'episodes'
      and c.relname not in ('listening_history', 'episode_favorites', 'listening_credit_state')
  loop
    execute format(
      'update %I.%I t set %I = m.new_id from pg_temp.placeholder_episode_remap m where t.%I = m.old_id',
      r.table_schema, r.table_name, r.column_name, r.column_name
    );
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 3) Delete the fake episodes
-- ---------------------------------------------------------------------------

delete from public.episodes e
using pg_temp.placeholder_episode_remap m
where e.id = m.old_id;

-- ---------------------------------------------------------------------------
-- 4) Recalculate real podcast counters
-- ---------------------------------------------------------------------------

with affected as (
  select distinct old_podcast_id as podcast_id
  from pg_temp.placeholder_episode_remap
  union
  select id
  from public.podcasts
  where id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid
     or title = 'بودكاست يصير خير'
)
update public.podcasts p
   set episodes_count = coalesce((
         select count(*) from public.episodes e where e.podcast_id = p.id
       ), 0)::integer,
       plays_count = coalesce((
         select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id
       ), 0)::integer
  from affected a
 where p.id = a.podcast_id;

-- ============================================================
-- FILE: 20261130000000_fill_empty_catalog_with_real_content.sql
-- ============================================================

-- Fill empty catalog surfaces with real content, never invented episodes.
--
-- Old seed migrations created presenter shells with generated podcast titles and
-- placeholder MP3s. The placeholder episodes were removed in
-- 20261129050000_remove_placeholder_episodes.sql, which left the shells empty.
-- This migration does not bring those fake rows back. Instead it:
--   1. links an empty shell to the same presenter's canonical host (the row that
--      really has imported episodes),
--   2. replaces placeholder cover art and empty host bios with that real host's
--      public details,
--   3. exposes a fallback feed of the presenter's real episodes, and
--   4. removes shells that have neither real episodes nor a canonical presenter.
--
-- Safe to re-run: the UPDATE is idempotent and the DELETE finds no rows twice.
-- Keep the temp table for the session: Supabase SQL Editor may commit between
-- statements, which would drop an ON COMMIT DROP table before it is reused.

drop table if exists pg_temp.sada_empty_canonical;

create temp table sada_empty_canonical as
with ec as (
  select podcast_id, count(*)::int as n
  from public.episodes
  group by podcast_id
), host_stats as (
  select
    h.id,
    h.name_ar,
    h.bio_ar,
    h.cover_url,
    h.photo_url,
    coalesce(sum(ec.n), 0)::int as eps
  from public.hosts h
  left join public.podcasts p on p.host_id = h.id
  left join ec on ec.podcast_id = p.id
  group by h.id, h.name_ar, h.bio_ar, h.cover_url, h.photo_url
), normalised_name as (
  select
    id,
    lower(translate(regexp_replace(coalesce(name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ')) as k
  from public.hosts
), alias(slug, canonical_slug) as (
  values
    ('tareq-al-suwaidan', 'tareq-alsuwaidan'),
    ('yasser-alhazimi', 'yasser-hizimi'),
    ('yasser-hazimi', 'yasser-hizimi'),
    ('mustafa-mahmoud', 'mostafa-mahmoud'),
    ('ahmad-al-shugairi', 'ahmed-al-shugairi')
), canonical as (
  select hs.id, hs.bio_ar, hs.cover_url, hs.photo_url, hs.eps, nn.k
  from host_stats hs
  join normalised_name nn on nn.id = hs.id
  where hs.eps > 0
), empty_podcasts as (
  select p.id, p.host_id
  from public.podcasts p
  left join ec on ec.podcast_id = p.id
  where coalesce(ec.n, 0) = 0
)
select
  ep.id,
  coalesce(by_alias.id, by_name.id) as canonical_id,
  coalesce(by_alias.bio_ar, by_name.bio_ar) as canonical_bio,
  coalesce(by_alias.cover_url, by_name.cover_url) as canonical_cover,
  coalesce(by_alias.photo_url, by_name.photo_url) as canonical_photo
from empty_podcasts ep
join public.hosts h on h.id = ep.host_id
left join alias a on a.slug = h.slug
left join public.hosts alias_host on alias_host.slug = a.canonical_slug
left join canonical by_alias on by_alias.id = alias_host.id
left join canonical by_name on by_name.k = (
  select nn.k from normalised_name nn where nn.id = h.id
);

-- Real presenter details are public data already stored on the canonical host.
update public.podcasts p
set
  host_bio = case
    when btrim(coalesce(p.host_bio, '')) = '' then coalesce(c.canonical_bio, p.host_bio, '')
    else p.host_bio
  end,
  cover_url = case
    when p.cover_url is null
      or btrim(p.cover_url) = ''
      or p.cover_url ilike '%picsum%'
      then coalesce(
        case
          when c.canonical_cover is not null
            and btrim(c.canonical_cover) <> ''
            and c.canonical_cover not ilike '%picsum%'
          then c.canonical_cover
        end,
        case
          when c.canonical_photo is not null
            and btrim(c.canonical_photo) <> ''
            and c.canonical_photo not ilike '%picsum%'
          then c.canonical_photo
        end,
        p.cover_url
      )
    else p.cover_url
  end
from pg_temp.sada_empty_canonical c
where p.id = c.id
  and c.canonical_id is not null;

-- Direct-content shows can also carry an empty copied bio. Use the same real
-- presenter record already stored on the host; never write invented text.
update public.podcasts p
set host_bio = h.bio_ar
from public.hosts h
where h.id = p.host_id
  and btrim(coalesce(p.host_bio, '')) = ''
  and btrim(coalesce(h.bio_ar, '')) <> '';

-- A shell with no real episodes, no saved show, and no presenter who exists in
-- the imported catalogue is only a placeholder. Remove it instead of showing a
-- permanently empty page. Favourited shells are always preserved.
delete from public.podcasts p
using pg_temp.sada_empty_canonical c
where p.id = c.id
  and c.canonical_id is null
  and not exists (select 1 from public.episodes e where e.podcast_id = p.id)
  and not exists (select 1 from public.favorites f where f.podcast_id = p.id);

update public.podcasts p
set
  episodes_count = (select count(*)::int from public.episodes e where e.podcast_id = p.id),
  plays_count = coalesce((select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id), 0)::int,
  rating_avg = case
    when exists (select 1 from public.episodes e where e.podcast_id = p.id) then p.rating_avg
    else 0
  end;

-- A real feed for an otherwise empty shell: the same presenter's imported
-- episodes, with their original show attached so the UI can label them honestly.
create or replace function public.podcast_fallback_episodes(p_podcast_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  with target as (
    select p.host_id, h.slug, h.name_ar
    from public.podcasts p
    left join public.hosts h on h.id = p.host_id
    where p.id = p_podcast_id
  ), alias(slug, canonical_slug) as (
    values
      ('tareq-al-suwaidan', 'tareq-alsuwaidan'),
      ('yasser-alhazimi', 'yasser-hizimi'),
      ('yasser-hazimi', 'yasser-hizimi'),
      ('mustafa-mahmoud', 'mostafa-mahmoud'),
      ('ahmad-al-shugairi', 'ahmed-al-shugairi')
  ), normalised(text, k) as (
    select
      coalesce(name_ar, ''),
      lower(translate(regexp_replace(coalesce(name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ'))
    from target
  ), canonical_candidates as (
    select h.id
    from public.hosts h
    where h.slug = coalesce((select canonical_slug from alias where slug = (select slug from target)), (select slug from target))
       or (select k from normalised) <> '' and lower(translate(regexp_replace(coalesce(h.name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ')) = (select k from normalised)
  ), chosen as (
    select c.id
    from canonical_candidates c
    where exists (
      select 1
      from public.podcasts p
      join public.episodes e on e.podcast_id = p.id
      where p.host_id = c.id
    )
    order by (
      select count(*)
      from public.podcasts p
      join public.episodes e on e.podcast_id = p.id
      where p.host_id = c.id
    ) desc
    limit 1
  ), feed as (
    select
      e.id,
      e.podcast_id,
      e.title,
      e.description,
      e.audio_url,
      e.duration_seconds,
      e.published_at,
      e.plays_count,
      e.image_url,
      p.id as source_podcast_id,
      p.title as source_podcast_title,
      p.cover_url as source_podcast_cover
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where p.host_id in (select id from chosen)
      and e.podcast_id <> p_podcast_id
    order by e.published_at desc nulls last, e.title
    limit 40
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', id,
    'podcast_id', podcast_id,
    'title', title,
    'description', description,
    'audio_url', audio_url,
    'duration_seconds', duration_seconds,
    'published_at', published_at,
    'plays_count', plays_count,
    'image_url', image_url,
    'source_podcast_id', source_podcast_id,
    'source_podcast_title', source_podcast_title,
    'source_podcast_cover', source_podcast_cover
  )), '[]'::jsonb)
  from feed;
$function$;

grant execute on function public.podcast_fallback_episodes(uuid) to anon, authenticated;

-- One read for the catalog list: how many real episodes each shell can show
-- from its presenter's imported catalogue. The client never invents a count.
create or replace function public.podcast_fallback_counts()
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  with ec as (
    select podcast_id, count(*)::int as n
    from public.episodes
    group by podcast_id
  ), empty_podcasts as (
    select p.id
    from public.podcasts p
    left join ec on ec.podcast_id = p.id
    where coalesce(ec.n, 0) = 0
  ), counted as (
    select
      e.id,
      jsonb_array_length(public.podcast_fallback_episodes(e.id))::int as n
    from empty_podcasts e
  )
  select coalesce(
    jsonb_agg(jsonb_build_object('id', id, 'count', n)) filter (where n > 0),
    '[]'::jsonb
  )
  from counted;
$function$;

grant execute on function public.podcast_fallback_counts() to anon, authenticated;

-- /hosts must not list duplicate shells with no imported content. Curated
-- presenters whose audio lives outside the catalog are merged into the page by
-- the client, so they stay visible without a fake database row.
create or replace function public.host_catalog()
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  WITH podcast_stats AS (
    SELECT
      p.host_id,
      count(*)::int AS podcasts_count,
      coalesce(sum(coalesce(p.plays_count, 0)), 0)::bigint AS total_plays,
      coalesce(avg(nullif(p.rating_avg, 0)), 0)::numeric AS avg_rating,
      coalesce(sum(coalesce(p.episodes_count, 0)), 0)::int AS episodes_count,
      coalesce(
        jsonb_agg(c.name_ar ORDER BY c.name_ar) FILTER (WHERE c.name_ar IS NOT NULL),
        '[]'::jsonb
      ) AS categories
    FROM public.podcasts p
    LEFT JOIN public.categories c ON c.id = p.category_id
    GROUP BY p.host_id
  )
  SELECT coalesce(jsonb_agg(
    jsonb_build_object(
      'id', h.id,
      'name_ar', h.name_ar,
      'slug', h.slug,
      'photo_url', h.photo_url,
      'cover_url', h.cover_url,
      'title_ar', h.title_ar,
      'specialty_ar', h.specialty_ar,
      'bio_ar', h.bio_ar,
      'country', h.country,
      'category_id', h.category_id,
      'is_verified', h.is_verified,
      'followers_count', h.followers_count,
      'followers_source_url', h.followers_source_url,
      'followers_source_label', h.followers_source_label,
      'followers_verified_at', h.followers_verified_at,
      'social_links', h.social_links,
      'created_at', h.created_at,
      'category', CASE
        WHEN hc.id IS NULL THEN NULL
        ELSE jsonb_build_object(
          'id', hc.id,
          'name_ar', hc.name_ar,
          'icon', hc.icon,
          'color', hc.color,
          'created_at', hc.created_at
        )
      END,
      'podcasts_count', ps.podcasts_count,
      'episodes_count', ps.episodes_count,
      'total_plays', ps.total_plays,
      'avg_rating', ps.avg_rating,
      'categories', ps.categories
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  JOIN podcast_stats ps ON ps.host_id = h.id
  WHERE ps.episodes_count > 0;
$function$;

-- Landing numbers must match /hosts: content-backed database presenters plus
-- the four verified curated presenters whose audio lives outside the catalog.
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
      ('hesham-esmat')
  ), all_slugs as (
    select slug from catalog_slugs
    union
    select slug from curated
  )
  select count(*)::integer from all_slugs;
$function$;

grant execute on function public.visible_host_count() to anon, authenticated;

-- ============================================================
-- FILE: 20261130100000_accept_missions_immediately.sql
-- ============================================================

-- Accepting a weekly or challenge mission starts it immediately.
-- Admin approval remains required for proof and XP awards.

create or replace function public.request_mission_approval(p_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_xp int;
  v_level int;
  v_min int;
  v_type text;
  v_interval interval;
  v_row public.user_missions;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select m.min_level, m.type into v_min, v_type
  from public.missions m where m.id = p_mission_id;
  if not found then
    raise exception 'المهمة غير موجودة' using errcode = 'P0002';
  end if;

  if v_type = 'daily' then
    raise exception 'المهام اليومية تُعيَّن تلقائياً ولا تحتاج موافقة';
  end if;

  select greatest(coalesce(xp, 0), 0) into v_xp
  from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < v_min then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  v_interval := case v_type when 'weekly' then interval '7 days'
                            when 'challenge' then interval '14 days'
                            else interval '1 day' end;

  insert into public.user_missions (
    user_id, mission_id, status, request_status, assigned_date, started_at, due_at
  )
  values (
    v_user, p_mission_id, 'in_progress', 'approved', current_date, now(), now() + v_interval
  )
  on conflict (user_id, mission_id, assigned_date) do update
    set request_status = 'approved',
        status = case
          when public.user_missions.status = 'pending' then 'in_progress'
          else public.user_missions.status
        end,
        started_at = case
          when public.user_missions.status = 'pending' then now()
          else coalesce(public.user_missions.started_at, now())
        end,
        due_at = case
          when public.user_missions.status = 'pending' or public.user_missions.due_at is null
            then now() + v_interval
          else public.user_missions.due_at
        end,
        review_notes = case
          when public.user_missions.request_status in ('pending', 'rejected') then null
          else public.user_missions.review_notes
        end
  returning * into v_row;

  return jsonb_build_object(
    'success', true,
    'id', v_row.id,
    'requestStatus', v_row.request_status,
    'startedAt', v_row.started_at,
    'message', case
      when v_row.status = 'completed' then 'المهمة مكتملة بالفعل.'
      when v_row.status = 'expired' then 'انتهت مهلة هذه المهمة.'
      else 'تم قبول المهمة وبدأت. اكتب إثباتك بعد إتمامها.'
    end
  );
end;
$fn$;

revoke all on function public.request_mission_approval(uuid) from public, anon;
grant execute on function public.request_mission_approval(uuid) to authenticated;

create or replace function public.start_mission(p_user_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_row public.user_missions;
  v_min int;
  v_xp int;
  v_level int;
  v_type text;
  v_interval interval;
begin
  if v_user is null then raise exception 'Not authenticated' using errcode = '42501'; end if;

  select * into v_row
  from public.user_missions
  where id = p_user_mission_id and user_id = v_user;
  if not found then raise exception 'المهمة غير موجودة' using errcode = 'P0002'; end if;

  if v_row.request_status = 'rejected' then
    raise exception 'تم رفض طلب قبول هذه المهمة';
  end if;

  if v_row.status = 'completed' then return jsonb_build_object('success', true, 'alreadyCompleted', true); end if;
  if v_row.status = 'in_progress' then
    if v_row.request_status = 'pending' then
      select m.min_level, m.type into v_min, v_type
      from public.missions m where m.id = v_row.mission_id;
      v_interval := case v_type when 'weekly' then interval '7 days'
                                when 'challenge' then interval '14 days'
                                else interval '1 day' end;
      select greatest(coalesce(xp, 0), 0) into v_xp from public.profiles where id = v_user;
      v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
      if v_level < coalesce(v_min, 1) then
        raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
      end if;
      update public.user_missions
      set request_status = 'approved',
          due_at = now() + v_interval,
          review_notes = null
      where id = p_user_mission_id;
    end if;
    return jsonb_build_object('success', true, 'alreadyStarted', true);
  end if;
  if v_row.status = 'expired' then raise exception 'انتهت مهلة هذه المهمة'; end if;

  if v_row.request_status <> 'pending' and v_row.due_at is not null and now() > v_row.due_at then
    update public.user_missions set status = 'expired' where id = p_user_mission_id;
    raise exception 'انتهت مهلة هذه المهمة';
  end if;

  select m.min_level, m.type into v_min, v_type
  from public.missions m where m.id = v_row.mission_id;
  v_interval := case v_type when 'weekly' then interval '7 days'
                            when 'challenge' then interval '14 days'
                            else interval '1 day' end;

  select greatest(coalesce(xp, 0), 0) into v_xp from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < coalesce(v_min, 1) then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  update public.user_missions
  set status = 'in_progress',
      request_status = case when request_status = 'pending' then 'approved' else request_status end,
      started_at = now(),
      due_at = case
        when request_status = 'pending' or due_at is null then now() + v_interval
        else due_at
      end
  where id = p_user_mission_id;

  return jsonb_build_object('success', true, 'startedAt', now());
end;
$fn$;

revoke all on function public.start_mission(uuid) from public, anon;
grant execute on function public.start_mission(uuid) to authenticated;

-- ============================================================
-- FILE: 20261130110000_cleanup_legacy_episode_stubs.sql
-- ============================================================

-- Remove the temporary episode placeholders created by
-- 20261125140100_seed_legacy_episode_stubs.sql.
--
-- Every historical migration has now run, so the placeholders are no longer
-- needed. Deleting them makes the linked FKs behave the way they would have on
-- a database that never had these legacy episodes:
--   * learning_path_steps.linked_episode_id -> NULL (ON DELETE SET NULL)
--   * missions.linked_episode_id            -> NULL (ON DELETE SET NULL)
--   * episode_credits rows                  -> deleted (ON DELETE CASCADE)
--
-- The marker is the audio_url used only by the stub migration.

BEGIN;

DELETE FROM episodes WHERE audio_url = '__legacy_stub__';

COMMIT;

-- ============================================================
-- FILE: 20261201000000_seed_positive_addiction_catalog.sql
-- ============================================================

-- Idempotently seed the Positive Addiction host, podcast, and official RSS episodes.
-- ============================================================================
--  إدمان إيجابي | Positive Addiction — استيراد كل حلقات الخلاصة الرسمية (48 حلقة)
--  المصدر: https://media.rss.com/positiveaddiction/feed.xml
--  البودكاست: 7fcfc3e2-9c0d-45b8-89b4-e0a200c361db
--  آمن لإعادة التشغيل: يتخطى أي حلقة موجودة بنفس رابط الصوت.
--  ملاحظة: الحلقات تُستورد كحلقات صوتية حقيقية، وليست فيديوهات.
-- ============================================================================

begin;

-- Ensure this supplemental feed has a stable host and podcast before adding episodes.
INSERT INTO public.hosts (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, is_verified)
VALUES ('f871edd8-dbb1-4332-a686-8a014067020f'::uuid, 'عبدالرزاق الحاج سعيد', 'positive-addiction', '', '', '', 'تنمية ذات وعقل باطن', '', '', true)
ON CONFLICT DO NOTHING;

UPDATE public.podcasts p
SET host_id = h.id
FROM public.hosts h
WHERE h.slug = 'positive-addiction' AND p.host_id IS NULL
  AND p.host_name = 'عبدالرزاق الحاج سعيد'
  AND lower(btrim(p.title)) = lower(btrim('إدمان إيجابي'));

INSERT INTO public.podcasts (id, title, description, host_name, host_bio, host_id, type, cover_url)
SELECT '7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid, 'إدمان إيجابي', 'Official RSS feed for Positive Addiction.', 'عبدالرزاق الحاج سعيد', '', h.id, 'psychology', ''
FROM public.hosts h
WHERE h.slug = 'positive-addiction'
  AND NOT EXISTS (SELECT 1 FROM public.podcasts p WHERE p.host_id = h.id AND lower(btrim(p.title)) = lower(btrim('إدمان إيجابي')))
ON CONFLICT DO NOTHING;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.hosts WHERE slug = 'positive-addiction') THEN
    RAISE EXCEPTION 'Positive Addiction host could not be resolved by slug.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))) THEN
    RAISE EXCEPTION 'Positive Addiction podcast could not be resolved for the host.';
  END IF;
END $$;


with target_podcast as (
  select p.id from public.podcasts p join public.hosts h on h.id=p.host_id
  where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))
  order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc, p.created_at, p.id limit 1
), feed(title, description, audio_url, duration_seconds, published_at) as (
  values
  ('قصة ملهمة: كيف بدأ التحوّل الشخصي في حياة جو ديسبينزا؟', 'إدمان إيجابي | Positive Addiction قصة ملهمة: كيف بدأ التحوّل الشخصي في حياة جو ديسبينزا؟ رابط الحلقة على يوتيوب https://youtu.be/4Z6GDKZXZsA', 'https://content.rss.com/episodes/251694/1815125/positiveaddiction/2024_12_24_14_50_22_9bebb156-f466-43be-9875-e8c87e6bd09e.mp3', 295, '2024-12-26T18:00:13.000Z'::timestamptz),
  ('معجزة التأمّل | كيف خلق التأمّل معجزة ماليّة في حياة باميلا؟', 'إدمان إيجابي | Positive Addiction معجزة التأمّل | كيف خلق التأمّل معجزة ماليّة في حياة باميلا؟ رابط الحلقة على يوتيوب https://youtu.be/GPPCkJIxyV4', 'https://content.rss.com/episodes/251694/1815122/positiveaddiction/2024_12_24_14_46_30_839d0b7a-9189-4daa-ac27-ac032d0b9832.mp3', 345, '2024-12-24T14:46:34.000Z'::timestamptz),
  ('تحويل الطاقة المدمّرة إلى طاقة خلّاقة', 'إدمان إيجابي | Positive Addiction تحويل الطاقة المدمّرة إلى طاقة خلّاقة رابط الحلقة على يوتيوب https://youtu.be/XcvSy7uRr0c', 'https://content.rss.com/episodes/251694/1815119/positiveaddiction/2024_12_24_14_42_59_66f362a4-14a3-4c77-afb4-dbcc8aef0d8c.mp3', 497, '2024-12-24T14:43:06.000Z'::timestamptz),
  ('كيف يبدأ الإدمان؟ وماهي أسبابه؟', 'إدمان إيجابي | Positive Addiction كيف يبدأ الإدمان؟ وماهي أسبابه؟ رابط الحلقة على يوتيوب https://youtu.be/DX5aPNmSDi4', 'https://content.rss.com/episodes/251694/1815117/positiveaddiction/2024_12_24_14_39_29_5c963772-d5e8-4415-a108-11242b2af7a2.mp3', 676, '2024-12-24T14:39:35.000Z'::timestamptz),
  ('كيف يؤثّر التغيّر الشخصي على علاقاتنا مع الآخرين؟', 'إدمان إيجابي | Positive Addiction كيف يؤثّر التغيّر الشخصي على علاقاتنا مع الآخرين؟ رابط الحلقة على يوتيوب https://youtu.be/DeXJFAZVU4Q', 'https://content.rss.com/episodes/251694/1815114/positiveaddiction/2024_12_24_14_36_28_905d0348-145d-4f5d-ad5e-d9ec2d512890.mp3', 445, '2024-12-24T14:36:35.000Z'::timestamptz),
  ('ماهي حقيقة أزمة منتصف العمر؟', 'إدمان إيجابي | Positive Addiction ماهي حقيقة أزمة منتصف العمر؟ رابط الحلقة على يوتيوب https://youtu.be/SSkWMyEk1zk', 'https://content.rss.com/episodes/251694/1815110/positiveaddiction/2024_12_24_14_33_18_112700ad-038a-4c2a-aa0d-beff052fce2b.mp3', 553, '2024-12-24T14:33:26.000Z'::timestamptz),
  ('لماذا نخفي شخصيّتنا الحقيقية؟', 'إدمان إيجابي | Positive Addiction لماذا نخفي شخصيّتنا الحقيقية؟ رابط الحلقة على يوتيوب https://youtu.be/3I3d1PZ9_5c', 'https://content.rss.com/episodes/251694/1756775/positiveaddiction/2024_11_15_21_16_49_14850fa8-2731-4e2a-ab51-7a4a87528ac0.mp3', 543, '2024-11-15T21:17:23.000Z'::timestamptz),
  ('الحقيقة الجوهرية للتأمّل', 'إدمان إيجابي | Positive Addiction الحقيقة الجوهرية للتأمّل رابط الحلقة على يوتيوب https://youtu.be/GN-C_0f8ouo', 'https://content.rss.com/episodes/251694/1740490/positiveaddiction/2024_11_06_21_12_59_5caa6e76-f6df-4b84-9b96-f257dc850cc5.mp3', 895, '2024-11-07T18:00:16.000Z'::timestamptz),
  ('كيف نتحرّر من شعور الكراهية ونتحوّل إلى أشخاص متعاطفين؟', 'إدمان إيجابي | Positive Addiction كيف نتحرّر من شعور الكراهية ونتحوّل إلى أشخاص متعاطفين؟ رابط الحلقة على يوتيوب https://youtu.be/tvYH4ZHDpo8', 'https://content.rss.com/episodes/251694/1740487/positiveaddiction/2024_11_06_21_10_19_7e7910da-d81b-450f-949c-585296ae2460.mp3', 802, '2024-11-06T21:10:23.000Z'::timestamptz),
  ('الأدمغة الثلاثة | الانتقال من التفكير إلى الشعور إلى الوجود', 'إدمان إيجابي | Positive Addiction الأدمغة الثلاثة | الانتقال من التفكير إلى الشعور إلى الوجود رابط الحلقة على يوتيوب https://youtu.be/wFH32X5hfSw', 'https://content.rss.com/episodes/251694/1740483/positiveaddiction/2024_11_06_21_06_22_c3e9875a-e12f-4f34-bd8a-6a21797b0d14.mp3', 719, '2024-11-06T21:06:28.000Z'::timestamptz),
  ('دور الدماغ في عملية التأمّل | تغيير شكل الدماغ بالفكر وحده', 'إدمان إيجابي | Positive Addiction دور الدماغ في عملية التأمّل | تغيير شكل الدماغ بالفكر وحده رابط الحلقة على يوتيوب https://youtu.be/TiynJa-RLVA', 'https://content.rss.com/episodes/251694/1740474/positiveaddiction/2024_11_06_21_01_13_27870e80-ae38-4f8c-b4ae-ab3ec69262bd.mp3', 455, '2024-11-06T21:01:21.000Z'::timestamptz),
  ('تحرير الطاقة من الجسد | الانتقال من النجاة إلى الإبداع', 'إدمان إيجابي | Positive Addiction تحرير الطاقة من الجسد | الانتقال من النجاة إلى الإبداع رابط الحلقة على يوتيوب https://youtu.be/meTN2-XMHVg', 'https://content.rss.com/episodes/251694/1740465/positiveaddiction/2024_11_06_20_57_26_f04366b6-ff23-407a-b1f9-8123eeeaca43.mp3', 595, '2024-11-06T20:57:32.000Z'::timestamptz),
  ('تحويل الفكرة إلى تجربة | معجزة الفص الجبهي في الدماغ', 'إدمان إيجابي | Positive Addiction تحويل الفكرة إلى تجربة | معجزة الفص الجبهي في الدماغ رابط الحلقة على يوتيوب https://youtu.be/wz8zWeAUdis', 'https://content.rss.com/episodes/251694/1740462/positiveaddiction/2024_11_06_20_54_10_3b99640a-670f-4f3e-83d6-e4a85baeee76.mp3', 479, '2024-11-06T20:54:13.000Z'::timestamptz),
  ('الوعي بالذات | الخطوة الأولى لتكوين شخصية جديدة', 'إدمان إيجابي | Positive Addiction الوعي بالذات | الخطوة الأولى لتكوين شخصية جديدة رابط الحلقة على يوتيوب https://youtu.be/1rTxRKKtYEc', 'https://content.rss.com/episodes/251694/1740452/positiveaddiction/2024_11_06_20_48_52_dc42f968-0aa5-4614-99c2-897afa21b91a.mp3', 477, '2024-11-06T20:48:57.000Z'::timestamptz),
  ('قصة مدهشة: شخص تعافى من السرطان بالفكر وحده!', 'إدمان إيجابي | Positive Addiction قصة مدهشة: شخص تعافى من السرطان بالفكر وحده! رابط الحلقة على يوتيوب https://youtu.be/U1L1Pw5vn1A', 'https://content.rss.com/episodes/251694/1666540/positiveaddiction/2024_09_21_22_52_53_aa674930-cb8a-47e4-9887-a49082011c92.mp3', 485, '2024-09-21T22:53:10.000Z'::timestamptz),
  ('ماهو الإيغو؟ ومالفرق بين الذات الأنانية والذات العليا؟', 'إدمان إيجابي | Positive Addiction كيف نفكّر ونشعر ونتصرف في حالة الخطر؟ رابط الحلقة على يوتيوب https://youtu.be/GcXPDDOKVYE', 'https://content.rss.com/episodes/251694/1666539/positiveaddiction/2024_09_21_22_48_56_eb444e92-7d44-4430-abae-73742b5b921f.mp3', 450, '2024-09-21T22:48:59.000Z'::timestamptz),
  ('كيف نفكّر ونشعر ونتصرف في حالة الخطر؟', 'إدمان إيجابي | Positive Addiction كيف نفكّر ونشعر ونتصرف في حالة الخطر؟ رابط الحلقة على يوتيوب https://youtu.be/qElOubHHwFg', 'https://content.rss.com/episodes/251694/1620006/positiveaddiction/2024_08_20_16_21_18_59e10344-af9a-4a5a-8c9e-e45ec65830f2.mp3', 610, '2024-08-22T17:00:39.000Z'::timestamptz),
  ('التفسير العلمي للتجارب الروحية | تجاوز البيئة والجسد والزمن', 'إدمان إيجابي | Positive Addiction التفسير العلمي للتجارب الروحية | تجاوز البيئة والجسد والزمن رابط الحلقة على يوتيوب https://youtu.be/3Eb5zzpIo38', 'https://content.rss.com/episodes/251694/1619997/positiveaddiction/2024_08_20_16_15_26_d746b80b-6347-416a-a02a-5346daeb0744.mp3', 348, '2024-08-20T16:15:29.000Z'::timestamptz),
  ('كيف تتكوّن شخصية الإنسان؟ وهل يمكن تعديلها؟', 'إدمان إيجابي | Positive Addiction كيف تتكوّن شخصية الإنسان؟ وهل يمكن تعديلها؟ رابط الحلقة على يوتيوب https://youtu.be/Gt4DikZ_VB8', 'https://content.rss.com/episodes/251694/1619991/positiveaddiction/2024_08_20_16_11_20_52c89202-ef1a-4ad7-a431-cbed019a7613.mp3', 548, '2024-08-20T16:11:26.000Z'::timestamptz),
  ('لماذا نجد صعوبة في التعامل مع اللحظة الراهنة؟', 'إدمان إيجابي | Positive Addiction لماذا نجد صعوبة في التعامل مع اللحظة الراهنة؟ رابط الحلقة على يوتيوب https://youtu.be/B6674n21te8', 'https://content.rss.com/episodes/251694/1619980/positiveaddiction/2024_08_20_16_04_58_c6cb28ed-3432-4175-91f7-6c20f9fd6f51.mp3', 422, '2024-08-20T16:05:03.000Z'::timestamptz),
  ('هل نستطيع تغيير بيولوجيا الجسد بالفكر وحده؟', 'إدمان إيجابي | Positive Addiction هل نستطيع تغيير بيولوجيا الجسد بالفكر وحده؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=cmzXh4DZ10k&t=93s', 'https://content.rss.com/episodes/251694/1596832/positiveaddiction/2024_08_03_15_59_03_17bec991-8798-4f6b-95e1-95970cdb1da8.mp3', 440, '2024-08-03T15:59:09.000Z'::timestamptz),
  ('لماذا يؤثّر الماضي على حاضرنا ومستقبلنا؟', 'إدمان إيجابي | Positive Addiction لماذا يؤثّر الماضي على حاضرنا ومستقبلنا؟ رابط الحلقة على يوتيوب https://youtu.be/KqXk-SyZTy8', 'https://content.rss.com/episodes/251694/1557105/positiveaddiction/2024_07_05_17_11_29_5c588f3a-33dd-45e3-9c8d-e2cf829ae41c.mp3', 390, '2024-07-05T17:15:40.000Z'::timestamptz),
  ('الإدمان العاطفي | كيف تدمن على المشاعر السلبية؟', 'إدمان إيجابي | Positive Addiction الإدمان العاطفي | كيف تدمن على المشاعر السلبية؟ رابط الحلقة على يوتيوب https://youtu.be/lpEJ1TERMkE', 'https://content.rss.com/episodes/251694/1550077/positiveaddiction/2024_06_30_13_02_15_0ba788ca-3afd-456e-bef6-77260f87c8dc.mp3', 771, '2024-06-30T13:02:19.000Z'::timestamptz),
  ('هل يستطيع التفكير الايجابي لوحده أن يتغلب على المشاعر السلبية؟', 'إدمان إيجابي | Positive Addiction هل يستطيع التفكير الايجابي لوحده أن يتغلب على المشاعر السلبية؟ رابط الحلقة على يوتيوب https://youtu.be/eVFU4pVX80E', 'https://content.rss.com/episodes/251694/1550074/positiveaddiction/2024_06_30_12_58_42_8fa8ac20-62fc-4b4e-ac5a-e140ebc44dad.mp3', 389, '2024-06-30T12:58:44.000Z'::timestamptz),
  ('كيف يوثّر العقل الباطن على حياتنا؟', 'إدمان إيجابي | Positive Addiction كيف يوثّر العقل الباطن على حياتنا؟ رابط الحلقة على يوتيوب https://youtu.be/7fCHBCmOyak', 'https://content.rss.com/episodes/251694/1534093/positiveaddiction/2024_06_21_16_31_25_f555a825-8819-4c22-8ff9-8d4e1c5e3d81.mp3', 416, '2024-06-21T18:00:19.000Z'::timestamptz),
  ('حلقة التفكير والشعور | لماذا لايفكّر معظم البشر خارج مجال الجسد؟', 'Positive Addiction | إدمان إيجابي رابط الحلقة على يوتيوب https://youtu.be/jOF_tlwUyC4?si=201cPvTzgZfuSTrV', 'https://content.rss.com/episodes/251694/1529988/positiveaddiction/2024_06_18_16_17_56_ff7b3bc1-fc08-4797-b79d-de7a37f7f266.mp3', 385, '2024-06-18T16:17:59.000Z'::timestamptz),
  ('التأثير المتبادل بين العقل والجسد | فهم التأثير الكهروكيميائي بين الدماغ والجسد', 'Positive Addiction | إدمان إيجابي رابط الحلقة على يوتيوب https://youtu.be/glT4BUgRReg', 'https://content.rss.com/episodes/251694/1521387/positiveaddiction/2024_06_11_18_55_35_fd6792d0-10c7-4c25-9929-16285a18ec00.mp3', 353, '2024-06-12T16:00:24.000Z'::timestamptz),
  ('كيف يمكن أن تؤّثر أفكارنا على صحتنا الجسديّة | تحويل الفكرة إلى تجربة', 'إدمان إيجابي | Positive Addiction كيف يمكن أن تؤّثر أفكارنا على صحتنا الجسديّة | تحويل الفكرة إلى تجربة', 'https://content.rss.com/episodes/251694/1511972/positiveaddiction/2024_06_05_18_54_13_df8dfef7-5e66-4885-90b5-4e6076726f5f.mp3', 478, '2024-06-07T17:00:22.000Z'::timestamptz),
  ('أشخاص غيروا التاريخ بالفكر وحده | تجاوز البيئة عند العظماء', 'إدمان إيجابي | Positive Addiction أشخاص غيّروا التاريخ بالفكر وحده | تجاوز البيئة عند العظماء رابط الحلقة على يوتيوب https://youtu.be/ZqaxRAw8dWI', 'https://content.rss.com/episodes/251694/1502314/positiveaddiction/2024_05_30_15_57_55_2731f66d-a4b1-4405-8506-c79cd5c4b0b4.mp3', 378, '2024-05-31T17:00:52.000Z'::timestamptz),
  ('هل الإنسان مسيّر أم مخيّر؟ | علم الأعصاب يجيب على هذا السؤال', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=R8-5BMub_A0', 'https://content.rss.com/episodes/251694/1493386/positiveaddiction/2024_05_25_16_15_36_f52ee033-4a8a-4daf-bf80-d1159b2e4dba.mp3', 431, '2024-05-25T16:15:44.000Z'::timestamptz),
  ('لماذا تؤثّر البيئة الخارجية على أفكارنا ومشاعرنا؟ | تفسير النظرية الحديثة لعلم الأعصاب', 'إدمان إيجابي | Positive Addiction لماذا تؤثّر البيئة الخارجية على أفكارنا ومشاعرنا؟ | تفسير النظرية الحديثة لعلم الأعصاب رابط الحلقة على يوتيوب... https://youtu.be/k6NrL0cR6rA', 'https://content.rss.com/episodes/251694/1482200/positiveaddiction/2024_05_16_18_46_27_0b335854-7e7e-44b3-9675-a04bc6002103.mp3', 574, '2024-05-16T18:46:35.000Z'::timestamptz),
  ('قدرة التخيّل على خلق المعجزات | قصة مذهلة يرويها الدكتور جو ديسبينزا', 'إدمان إيجابي | Positive Addiction قدرة التخيّل على خلق المعجزات | قصة مذهلة يرويها الدكتور جو ديسبينزا رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=I_0a-BILTvM', 'https://content.rss.com/episodes/251694/1471444/positiveaddiction/2024_05_08_19_59_11_734a50d1-9072-4a1d-9c14-72ec5f4a6949.mp3', 417, '2024-05-08T19:59:18.000Z'::timestamptz),
  ('لماذا ندعوا الله ولا يستجيب؟! | سرّ الدخول إلى عالم الإمكانيات اللامتناهية', 'إدمان إيجابي | Positive Addiction لماذا ندعوا الله ولا يستجيب؟! | سرّ الدخول إلى عالم الإمكانيات اللامتناهية', 'https://content.rss.com/episodes/251694/1459093/positiveaddiction/2024_04_30_13_43_24_e8b2623c-d4c0-4ef1-b591-4681750c2b1a.mp3', 423, '2024-04-30T13:43:27.000Z'::timestamptz),
  ('الثواب والعقاب حسب فيزياء الكم | تفسير علمي للكارما', 'إدمان إيجابي | Positive Addiction الثواب والعقاب حسب فيزياء الكم | تفسير علمي للكارما رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=4VV0vsb-Aj0', 'https://content.rss.com/episodes/251694/1451018/positiveaddiction/2024_04_24_17_27_48_3ef76f58-d078-4441-a21b-1bd164e8be19.mp3', 393, '2024-04-24T17:27:51.000Z'::timestamptz),
  ('هل يمكن إثبات وجود الله من خلال فيزياء الكم؟', 'إدمان إيجابي | Positive Addiction هل يمكن إثبات وجود الله من خلال فيزياء الكم؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Q8F49KYOK5k', 'https://content.rss.com/episodes/251694/1436344/positiveaddiction/2024_04_14_14_48_50_de3ec872-3bff-40f8-a7af-866501ad8810.mp3', 400, '2024-04-14T15:04:47.000Z'::timestamptz),
  ('هل يملك الدعاء تأثير حقيقي حسب فيزياء الكم؟', 'إدمان إيجابي | Positive Addiction هل يملك الدعاء تأثير حقيقي حسب فيزياء الكم؟ رابط الحلقة على يوتيوب https://youtu.be/i60xDpfAaos', 'https://content.rss.com/episodes/251694/1422229/positiveaddiction/2024_04_04_13_30_59_4d5e40fb-cdba-403c-8059-08422d08b482.mp3', 461, '2024-04-04T13:31:01.000Z'::timestamptz),
  ('قانون كن فيكون في فيزياء الكم! | هل يملك الإنسان القدرة على جذب مايريد؟', 'إدمان إيجابي | Positive Addiction قانون كن فيكون في فيزياء الكم! | هل يملك الإنسان القدرة على جذب مايريد؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=D15SKZIa1mU', 'https://content.rss.com/episodes/251694/1405572/positiveaddiction/2024_03_24_21_25_29_da762cac-46a6-467d-967c-c25d426e547a.mp3', 438, '2024-03-24T21:25:34.000Z'::timestamptz),
  ('هل يمكن معرفة الحقيقة المطلقة بالاعتماد على فيزياء الكم؟!', 'إدمان إيجابي | Positive Addiction هل يمكن معرفة الحقيقة المطلقة بالاعتماد على فيزياء الكم؟! | الفصل الأول - الحلقة الخامسة رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=rnuSXv_-GyU', 'https://content.rss.com/episodes/251694/1341359/positiveaddiction/2024_02_11_21_05_20_409b3e58-6e4c-4937-bd32-04f999749620.mp3', 456, '2024-02-11T21:05:23.000Z'::timestamptz),
  ('هل يملك العقل البشري القدرة على تغيير الواقع؟!', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=xX4P4JTbZHc&t=66s', 'https://content.rss.com/episodes/251694/1339456/positiveaddiction/2024_02_10_00_41_57_b41fcd6f-7f22-47e7-bf67-5d35922753ab.mp3', 469, '2024-02-10T00:42:04.000Z'::timestamptz),
  ('هل يمكن إثبات وجود الروح من خلال فيزياء الكم؟!', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=PYTl06a4Xps&t=40s', 'https://content.rss.com/episodes/251694/1339453/positiveaddiction/2024_02_10_00_38_33_379e46dd-1b67-42a3-bc7d-64b71f5875fd.mp3', 366, '2024-02-10T00:38:43.000Z'::timestamptz),
  ('حصول اينشتاين على نوبل و ولادة علم فيزياء الكم', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=_o8JMM-Iy70&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=8 للأشخاص الي ما فهمو التأثير الكهروضوئي بشكل كامل، هاد فيديو لشرح التأثير الكهروضوئي بأبسط طريقة ممكنة https://www.youtube.com/watch?v=0WGIpytTLuA&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=9', 'https://content.rss.com/episodes/251694/1339158/positiveaddiction/2024_02_09_20_31_01_83484550-6e9f-484c-baed-fa49c94f77e1.mp3', 491, '2024-02-09T20:31:09.000Z'::timestamptz),
  ('هل الضوء جسيم أم موجة؟', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=LOVEB9cNYaY&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=7', 'https://content.rss.com/episodes/251694/1339154/positiveaddiction/2024_02_09_20_25_32_c9949d82-34cc-40c0-ae80-257fe1b6aedd.mp3', 240, '2024-02-09T20:25:37.000Z'::timestamptz),
  ('إزالة الغموض عن التأمّل', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=UtQICTfLSuo&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=7', 'https://content.rss.com/episodes/251694/1339147/positiveaddiction/2024_02_09_20_21_12_71550205-dbca-4358-a7bf-f2b6558d3553.mp3', 396, '2024-02-09T20:21:17.000Z'::timestamptz),
  ('تجاوز الجسد و البيئة و الزمن', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب', 'https://content.rss.com/episodes/251694/1339141/positiveaddiction/2024_02_09_20_16_15_38d28874-1cc5-4fb0-853c-add466046601.mp3', 485, '2024-02-09T20:16:25.000Z'::timestamptz),
  ('أعظم عادة يمكنك كسرها هي عادة أن تكون نفسك', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=4fpditWU7LA&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=4', 'https://content.rss.com/episodes/251694/1339124/positiveaddiction/2024_02_09_20_06_11_9dfab730-1549-4400-b9dd-db300e4d9400.mp3', 408, '2024-02-09T20:06:15.000Z'::timestamptz),
  ('الدماغ البشري مسؤول عن كل شيء في حياتنا', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Nh7e2VYTFIY&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=3', 'https://content.rss.com/episodes/251694/1339103/positiveaddiction/2024_02_09_19_54_39_568efc11-d074-4707-b06a-461eed3436e2.mp3', 304, '2024-02-09T19:54:43.000Z'::timestamptz),
  ('عن مؤلف كتاب Breaking The Habit Of Being Yourself | (د. جو ديسبينزا Dr. Joe Dispenza)', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Q9mWDETLBs8', 'https://content.rss.com/episodes/251694/1339095/positiveaddiction/2024_02_09_19_46_44_3cf95ef5-bd3f-436f-9d7e-2c00f9e7be23.mp3', 89, '2024-02-09T19:46:51.000Z'::timestamptz),
  ('هل توجد سعادة حقيقية بدون وجود عوامل خارجية؟', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=wqwQ49Q7zIQ', 'https://content.rss.com/episodes/251694/1339086/positiveaddiction/2024_02_09_19_37_50_0ae97a8b-fe15-4cc0-90d3-5d42bf98b1eb.mp3', 161, '2024-02-09T19:38:04.000Z'::timestamptz)
)
insert into public.episodes (podcast_id, title, description, audio_url, duration_seconds, published_at)
select target_podcast.id, f.title, f.description, f.audio_url, f.duration_seconds, f.published_at
from feed f cross join target_podcast
where f.audio_url <> ''
  and not exists (select 1 from public.episodes e where e.podcast_id=target_podcast.id and (e.audio_url=f.audio_url or e.title=f.title))
  and not exists (select 1 from public.episodes e where replace(coalesce(e.audio_url,''),'&amp;','&')=replace(coalesce(f.audio_url,''),'&amp;','&') and lower(btrim(e.title))=lower(btrim(f.title)));

update public.podcasts p
set episodes_count = (select count(*) from public.episodes e where e.podcast_id = p.id)
where p.id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1);

commit;

-- التحقق ---------------------------------------------------------------------
select count(*) as episodes, min(published_at) as oldest, max(published_at) as newest
from public.episodes
where podcast_id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1);

select title, duration_seconds, published_at
from public.episodes
where podcast_id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1)
order by published_at desc
limit 5;

-- ============================================================
-- FILE: 20261201010000_professional_learning_paths.sql
-- ============================================================

-- Rebuild evidence-based professional paths while preserving user progress.
-- ============================================================================
-- Professional learning paths upgrade
-- Idempotent: safe to run more than once.
-- 1) Removes 10 legacy duplicate paths with mismatched news episodes.
-- 2) Removes 4 redundant legacy paths (no enrollments) already covered by
--    the newer evidence-based paths.
-- 3) Rebuilds the 4 legacy paths that have real enrollments, preserving
--    progress by step_order, with 9 logically staged steps and real episodes.
-- 4) Adds an evidence summary to the 8 seeded professional paths.
-- ============================================================================

BEGIN;

-- Safety: refuse to delete any path that has real enrollments or progress.
DO $$
DECLARE bad int;
BEGIN
  SELECT count(*) INTO bad FROM public.user_path_enrollments WHERE path_id IN (
    '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
    'a9b71667-81e7-447b-ae14-94ddb912dee2',
    'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
    'f31c9df6-e634-4348-a020-53c8f4098c7c',
    'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
    'c1a04d89-2366-4393-8b9e-23f3ebb82355',
    'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
    'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
    '08a73c42-a57a-491e-a03c-a34c2f090b7e',
    'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
    'b1000001-0000-4000-8000-000000000002',
    'b1000001-0000-4000-8000-000000000005',
    'b1000001-0000-4000-8000-000000000006',
    'b1000001-0000-4000-8000-000000000007'
  );
  IF bad > 0 THEN
    RAISE EXCEPTION 'Refusing to delete % enrolled path(s).', bad;
  END IF;
  SELECT count(*) INTO bad
  FROM public.user_path_step_progress p
  JOIN public.learning_path_steps s ON s.id = p.step_id
  WHERE s.path_id IN (
    '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
    'a9b71667-81e7-447b-ae14-94ddb912dee2',
    'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
    'f31c9df6-e634-4348-a020-53c8f4098c7c',
    'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
    'c1a04d89-2366-4393-8b9e-23f3ebb82355',
    'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
    'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
    '08a73c42-a57a-491e-a03c-a34c2f090b7e',
    'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
    'b1000001-0000-4000-8000-000000000002',
    'b1000001-0000-4000-8000-000000000005',
    'b1000001-0000-4000-8000-000000000006',
    'b1000001-0000-4000-8000-000000000007'
  );
  IF bad > 0 THEN
    RAISE EXCEPTION 'Refusing to delete % path(s) with progress.', bad;
  END IF;
END $$;

-- Backup progress of the paths we rebuild, keyed by step_order.
-- SQL Editor requests may use different sessions, so keep this backup in a
-- private persistent table until the rebuilt steps are ready for restoration.
CREATE SCHEMA IF NOT EXISTS potkast_migration_internal;
REVOKE ALL ON SCHEMA potkast_migration_internal FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE IF NOT EXISTS potkast_migration_internal.professional_path_progress_backup (
  user_id uuid NOT NULL,
  path_id uuid NOT NULL,
  step_order integer NOT NULL,
  completed_at timestamptz,
  PRIMARY KEY (user_id, path_id, step_order)
);
ALTER TABLE potkast_migration_internal.professional_path_progress_backup ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE potkast_migration_internal.professional_path_progress_backup FROM PUBLIC, anon, authenticated, service_role;

INSERT INTO potkast_migration_internal.professional_path_progress_backup
  (user_id, path_id, step_order, completed_at)
SELECT p.user_id, s.path_id, s.step_order, p.completed_at
FROM public.user_path_step_progress p
JOIN public.learning_path_steps s ON s.id = p.step_id
WHERE s.path_id IN ('b1000001-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000008')
ON CONFLICT (user_id, path_id, step_order) DO NOTHING;

-- Remove legacy duplicates and redundant paths.
DELETE FROM public.learning_paths WHERE id IN (
  '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
  'a9b71667-81e7-447b-ae14-94ddb912dee2',
  'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
  'f31c9df6-e634-4348-a020-53c8f4098c7c',
  'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
  'c1a04d89-2366-4393-8b9e-23f3ebb82355',
  'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
  'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
  '08a73c42-a57a-491e-a03c-a34c2f090b7e',
  'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
  'b1000001-0000-4000-8000-000000000002',
  'b1000001-0000-4000-8000-000000000005',
  'b1000001-0000-4000-8000-000000000006',
  'b1000001-0000-4000-8000-000000000007'
);

-- الكفاءة المهنية والأداء العالي
UPDATE public.learning_paths SET
  title = 'الكفاءة المهنية والأداء العالي',
  description = 'مسار عملي من 6 أسابيع: تختار أولوياتك، تحمي وقت تركيزك، تتغلب على التسويف، وتحمي طاقتك من الاحتراق — بخطوات مرتبطة بحلقات حقيقية ومهام تطبيقية.',
  duration_weeks = 6,
  difficulty = 'intermediate',
  cover_emoji = '🎯',
  evidence_summary = 'مبني على مبادئ العمل العميق (كال نيوبورت)، وإدارة الطاقة بدل إدارة الوقت، وتصنيف منظمة الصحة العالمية للاحتراق الوظيفي، وأبحاث بناء العادات (جيمز كلير).'
WHERE id = 'b1000001-0000-4000-8000-000000000001';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000001';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000001-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000001', 1, 1, 'العمل العميق: كيف تستعيد تركيزك؟', 'لماذا صار التركيز ميزة نادرة؟ وكيف تبني جلسات عمل بلا مشتتات.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b240c482-1072-4981-972f-aba3b9b2ff0b'::uuid) THEN 'b240c482-1072-4981-972f-aba3b9b2ff0b'::uuid END, NULL, NULL, 20, 'العمل العميق يربط بين فترات التركيز المكثف وجودة الإنتاج؛ والخطوة تبدأ بالفهم قبل التطبيق.', 'Cal Newport — Deep Work', 'https://calnewport.com/books/deep-work/'),
  ('e1000001-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000001', 2, 1, 'الأولويات: احذر منطقة الـ 5%', 'معظم قراراتك اليومية لا تصنع الفرق؛ تعلّم كيف تختار القليل الذي يستحق.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '9eb8ac4e-14bd-49aa-ae0f-b4d73811c697'::uuid) THEN '9eb8ac4e-14bd-49aa-ae0f-b4d73811c697'::uuid END, NULL, NULL, 20, 'تحديد الأولويات يقلل تبديل المهام ويحمي الوقت من الأعمال منخفضة الأثر.', 'Harvard Business Review — Time Management', 'https://hbr.org/topic/subject/time-management'),
  ('e1000001-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000001', 3, 1, 'قاعدة الأولويات الثلاث', 'تمرين دقيقتين يحدد شكل يومك قبل أن يحدده الآخرون.', 'tip', NULL, NULL, 'قبل أن تفتح بريدك أو رسائل العمل، اكتب ثلاث مهام فقط تمثل 80% من قيمة يومك. لا تبدأ بأي شيء آخر قبل إنجاز الأولى.', 20, 'تقييد عدد المهام يقلل الحمل الذهني ويزيد احتمال الإنجاز.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000001-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000001', 4, 2, 'التسويف: افعلها اليوم', 'لماذا تؤجل ما تعرف أنه مهم؟ وكيف تكسر دائرة التأجيل بخطوة صغيرة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '10a6d46e-0b00-480d-84de-6d00652d12c7'::uuid) THEN '10a6d46e-0b00-480d-84de-6d00652d12c7'::uuid END, NULL, NULL, 20, 'تفكيك المهمة إلى خطوة أولى صغيرة يقلل حاجز البدء ويزيد فرص الاستمرار.', 'American Psychological Association — Procrastination', 'https://www.apa.org/topics/procrastination'),
  ('e1000001-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000001', 5, 2, 'إدارة الطاقة لا الوقت', 'الوقت ثابت، لكن طاقتك تتغير؛ تعلّم كيف توزّع أصعب المهام على أفضل ساعاتك.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e6e94bfa-ce79-4031-8992-62ea6355e637'::uuid) THEN 'e6e94bfa-ce79-4031-8992-62ea6355e637'::uuid END, NULL, NULL, 20, 'إدارة الطاقة تركز على الإيقاع اليومي والراحة المتقطعة بدل الضغط المستمر.', 'Harvard Business Review — Manage Your Energy, Not Your Time', 'https://hbr.org/2007/10/manage-your-energy-not-your-time'),
  ('e1000001-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000001', 6, 2, 'خطّط ليومك غداً', 'قبل النوم، اكتب مهام الغد الثلاث الأولى وحدد وقت أول جلسة تركيز.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '539ba027-041d-4948-baed-f09083b20046'::uuid) THEN '539ba027-041d-4948-baed-f09083b20046'::uuid END, NULL, 40, 'التخطيط المسبق يقلل قرارات الصباح ويزيد فرص البدء.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits'),
  ('e1000001-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000001', 7, 3, 'الاحتراق الوظيفي: متى تتوقف؟', 'الفرق بين التعب الطبيعي والاستنزاف المزمن، وعلامات تحتاج معها إلى تغيير.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '8895376e-08e9-4f0f-b55b-9bf5eca2857d'::uuid) THEN '8895376e-08e9-4f0f-b55b-9bf5eca2857d'::uuid END, NULL, NULL, 20, 'منظمة الصحة العالمية تصنف الاحتراق كظاهرة مرتبطة بالعمل وليست ضعفاً فردياً.', 'World Health Organization — Burn-out', 'https://www.who.int/news/item/28-05-2019-burn-out-an-occupational-phenomenon-international-classification-of-diseases'),
  ('e1000001-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000001', 8, 3, 'الإنتاجية بدون هوس', 'كيف تزيد إنتاجيتك دون أن تحوّل حياتك إلى قائمة مهام لا تنتهي؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '118a73f7-e64a-4192-a3ef-5bd01cd48d97'::uuid) THEN '118a73f7-e64a-4192-a3ef-5bd01cd48d97'::uuid END, NULL, NULL, 20, 'الإنتاجية المستدامة تربط النتيجة بالراحة والحدود الشخصية، لا بزيادة الساعات.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000001-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000001', 9, 3, 'مراجعة الأسبوع: ماذا أنجزت فعلاً؟', 'راجع أسبوعك في 5 دقائق: ما الذي أنجزته؟ ما الذي سرق وقتك؟ وما القرار الواحد للأسبوع القادم؟', 'reflection', NULL, NULL, 'اكتب ثلاثة أشياء: إنجاز واحد تفتخر به، عائق واحد تكرر، وقرار واحد ستغيّره.', 20, 'المراجعة الأسبوعية تحوّل التجربة إلى تعلّم وتكشف الفجوة بين النية والتنفيذ.', 'Harvard Business Review — The Feedback Fallacy', 'https://hbr.org/2019/03/the-feedback-fallacy');

-- مسار الصحة والعافية المتوازنة
UPDATE public.learning_paths SET
  title = 'مسار الصحة والعافية المتوازنة',
  description = '6 أسابيع لبناء أساس صحي واقعي: نوم أفضل، تغذية بلا خرافات، حركة يومية، وماء وعادات تصمد بعد انتهاء الحماس.',
  duration_weeks = 6,
  difficulty = 'beginner',
  cover_emoji = '🌿',
  evidence_summary = 'مبني على توصيات منظمة الصحة العالمية للنشاط البدني والتغذية، وإرشادات CDC للنوم والماء، ومبادئ بناء العادات.'
WHERE id = 'b1000001-0000-4000-8000-000000000003';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000003';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000003-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000003', 1, 1, 'عادات صحية من الخبراء', 'خمسة خبراء تغذية يلخصون ما يعمل فعلاً: طعام حقيقي، انتظام، وحركة يومية.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566'::uuid) THEN 'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566'::uuid END, NULL, NULL, 20, 'توصيات الخبراء تتقاطع مع إرشادات منظمة الصحة العالمية حول التنوع الغذائي والحد من السكريات المضافة.', 'World Health Organization — Healthy Diet', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('e1000003-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000003', 2, 1, 'نوم يستحق الاسم', 'كيف تحسن جودة نومك: التوقيت، بيئة الغرفة، وروتين ما قبل النوم.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a7ed96d4-bf69-4286-9a4f-88a9f320588e'::uuid) THEN 'a7ed96d4-bf69-4286-9a4f-88a9f320588e'::uuid END, NULL, NULL, 20, 'البالغون يحتاجون 7 ساعات نوم على الأقل بانتظام، وقلة النوم ترتبط بمخاطر صحية مزمنة.', 'CDC — How Much Sleep Do I Need?', 'https://www.cdc.gov/sleep/about_sleep/how_much_sleep.html'),
  ('e1000003-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000003', 3, 1, 'قاعدة 3-2-1 قبل النوم', 'ثلاث فواصل زمنية بسيطة تجهّز جسمك للنوم.', 'tip', NULL, NULL, 'أوقف الكافيين قبل 8 ساعات من النوم، والطعام الثقيل قبل 3 ساعات، والشاشات قبل ساعة. ثبّت وقت الاستيقاظ حتى في نهاية الأسبوع.', 20, 'روتين ثابت قبل النوم يحسن جودة النوم ومدة الاستمرار فيه.', 'CDC — Sleep', 'https://www.cdc.gov/sleep/index.html'),
  ('e1000003-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000003', 4, 2, 'قبل التمرين وبعده', 'أساسيات التمرين: تسخين، شدة مناسبة، وتعافٍ يمنع الإصابة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '123cb5d2-1319-4809-ac2e-e7d57fa83d8d'::uuid) THEN '123cb5d2-1319-4809-ac2e-e7d57fa83d8d'::uuid END, NULL, NULL, 20, 'منظمة الصحة العالمية توصي بـ150 دقيقة نشاط معتدل أسبوعياً للبالغين مع تمارين مقاومة مرتين أسبوعياً.', 'World Health Organization — Physical Activity', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('e1000003-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000003', 5, 2, 'التوتر والتغذية والتمرين', 'كيف يؤثر التوتر على اختياراتك الغذائية وقدرتك على الحركة؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '17eaefbc-39e9-4123-96ab-6fd7630cb448'::uuid) THEN '17eaefbc-39e9-4123-96ab-6fd7630cb448'::uuid END, NULL, NULL, 20, 'التوتر المزمن يؤثر على الشهية والنوم والطاقة، لذا تُعالج الصحة كمنظومة واحدة لا كأجزاء منفصلة.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000003-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000003', 6, 2, 'امشِ 20 دقيقة', 'مهمة واحدة اليوم: مشي متواصل 20 دقيقة، بلا هدف سوى الحركة.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '37e72030-65ad-4fac-912b-92124ba2aa72'::uuid) THEN '37e72030-65ad-4fac-912b-92124ba2aa72'::uuid END, NULL, 40, 'المشي اليومي أبسط شكل من النشاط المعتدل وأسهل عادة يمكن الالتزام بها.', 'World Health Organization — Physical Activity', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('e1000003-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000003', 7, 3, 'الماء: أبسط عادة صحية', 'كم تحتاج من الماء؟ وكيف تجعل شربه عادة تلقائية لا عبئاً يومياً؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bcb2b5a4-5f00-4ca9-8ca9-28e309173659'::uuid) THEN 'bcb2b5a4-5f00-4ca9-8ca9-28e309173659'::uuid END, NULL, NULL, 20, 'الماء يدعم الوظائف الحيوية، والجهات الصحية توصي بجعله المشروب الأساسي بدل المشروبات السكرية.', 'CDC — Water and Healthier Drinks', 'https://www.cdc.gov/healthy-weight-growth/water-healthy-drinks/index.html'),
  ('e1000003-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000003', 8, 3, 'العادات الذرية: كيف تصمد العادة؟', 'لماذا تفشل العادات الكبيرة؟ وكيف تبني عادة صغيرة تصمد بعد اختفاء الحماس؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'c16a1818-32af-4ea7-ae23-abc2fb71a8cc'::uuid) THEN 'c16a1818-32af-4ea7-ae23-abc2fb71a8cc'::uuid END, NULL, NULL, 20, 'العادات تصمد عندما تكون صغيرة ومرتبطة بإشارة واضحة ومكافأة فورية.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits'),
  ('e1000003-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000003', 9, 3, 'الجسم الذي تريد أن تعيش فيه', 'اختر عادة واحدة فقط وحدد متى وأين ستحدث بالضبط.', 'reflection', NULL, NULL, 'اكتب: العادة، الوقت، والمكان. مثال: «أمشي 20 دقيقة بعد صلاة العصر من باب المنزل».', 20, 'تحديد السياق الزماني والمكاني يضاعف احتمال تكرار العادة.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits');

-- الطمأنينة اليومية: أدوات سريعة
UPDATE public.learning_paths SET
  title = 'الطمأنينة اليومية: أدوات سريعة',
  description = '3 أسابيع من الأدوات الصغيرة: تنفّس، تسمية المشاعر، حدود واضحة، وامتنان — تمارين تستخدمها في اللحظة التي تحتاجها.',
  duration_weeks = 3,
  difficulty = 'beginner',
  cover_emoji = '💙',
  evidence_summary = 'مبني على إرشادات NIMH للقلق والتوتر، وتقنيات التنفس البطيء (NHS)، ومبادئ تقدير الذات والحدود الشخصية، وأبحاث الامتنان (APA).'
WHERE id = 'b1000001-0000-4000-8000-000000000004';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000004';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000004-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000004', 1, 1, 'القلق اليومي: كيف تتعامل معه؟', 'القلق العادي مقابل القلق الذي يعطّل يومك، وأول خطوة عملية لكل منهما.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '8a740c33-dd55-40cd-ba27-e00ea93a1ce2'::uuid) THEN '8a740c33-dd55-40cd-ba27-e00ea93a1ce2'::uuid END, NULL, NULL, 20, 'فهم طبيعة القلق يقلل الخوف منه ويساعد على اختيار استجابة بدل التجنب.', 'NIMH — Anxiety Disorders', 'https://www.nimh.nih.gov/health/topics/anxiety-disorders'),
  ('e1000004-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000004', 2, 1, 'فن إدارة التوتر', 'ما الذي يحدث في جسمك عند التوتر؟ وكيف تعيده إلى حالة الاتزان؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'd9852c32-9af8-4184-a6b7-43b4334a8ede'::uuid) THEN 'd9852c32-9af8-4184-a6b7-43b4334a8ede'::uuid END, NULL, NULL, 20, 'إدارة التوتر تبدأ من تنظيم التنفس والحركة والنوم، وليس من إنكار المشاعر.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress'),
  ('e1000004-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000004', 3, 1, 'تنفّس 4-7-8', 'تمرين دقيقة واحدة يمكنك استخدامه قبل المقابلة أو بعد خلاف.', 'tip', NULL, NULL, 'شهيق 4 ثوانٍ، حبس 7 ثوانٍ، زفير 8 ثوانٍ. كرر 4 مرات. لا تشعر بدوار؛ عُد إلى تنفسك الطبيعي.', 20, 'التنفس البطيء يحفز الجهاز العصبي الباراسمبثاوي ويهدئ استجابة الجسم للتوتر.', 'NHS — Breathing exercises for stress', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('e1000004-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000004', 4, 2, 'المشاعر: رسائل لا أعداء', 'لماذا لا تُحل المشاعر بالقمع؟ وكيف تسمّيها لتفهم ما تحتاجه؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '774f0a7a-8ef5-4b6e-9ea0-6739f9ff0c73'::uuid) THEN '774f0a7a-8ef5-4b6e-9ea0-6739f9ff0c73'::uuid END, NULL, NULL, 20, 'تسمية المشاعر بدقة (affect labeling) تقلل شدتها وتساعد على اختيار استجابة واعية.', 'American Psychological Association — Emotions', 'https://www.apa.org/topics/emotions'),
  ('e1000004-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000004', 5, 2, 'تقدير الذات: مواقف تبنيها', 'تقدير الذات ليس مدحاً للنفس، بل نتيجة مواقف صغيرة متكررة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '5f78b76c-470b-474f-b549-c1d2233674d6'::uuid) THEN '5f78b76c-470b-474f-b549-c1d2233674d6'::uuid END, NULL, NULL, 20, 'تقدير الذات يُبنى عبر أفعال قابلة للتحقق، لا عبر التأكيدات الإيجابية وحدها.', 'American Psychological Association — Self-Esteem', 'https://www.apa.org/topics/self-esteem'),
  ('e1000004-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000004', 6, 2, 'أعد صياغة فكرة سلبية', 'خذ فكرة واحدة تلاحقك اليوم، واكتب نسخة واقعية منها لا نسخة متشائمة ولا متفائلة زائفة.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '94810c3f-1f09-4d9f-a16e-a9d38de58587'::uuid) THEN '94810c3f-1f09-4d9f-a16e-a9d38de58587'::uuid END, NULL, 40, 'إعادة التقييم المعرفي تساعد على تغيير أثر الفكرة لا إنكار وجودها.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress'),
  ('e1000004-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000004', 7, 3, 'الحدود الشخصية ضرورية', 'كيف تقول «لا» دون عداء؟ وما الفرق بين الحدود والأنانية؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '010ed224-22e7-4ab7-b0d5-0e3897771abf'::uuid) THEN '010ed224-22e7-4ab7-b0d5-0e3897771abf'::uuid END, NULL, NULL, 20, 'الحدود الواضحة تحمي الطاقة النفسية وتقلل الاستياء المتراكم في العلاقات.', 'Mind — Relationships and boundaries', 'https://www.mind.org.uk/information-support/types-of-mental-health-problems/relationships/'),
  ('e1000004-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000004', 8, 3, 'الامتنان: تدريب يومي', 'لماذا لا يكفي أن تعرف أنك ممتن؟ وكيف يصبح الامتنان ممارسة لا شعوراً عابراً؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '772338fe-532f-4c14-affc-0f1dcc3325bc'::uuid) THEN '772338fe-532f-4c14-affc-0f1dcc3325bc'::uuid END, NULL, NULL, 20, 'تدريب الامتنان يرتبط بتحسن المزاج والرضا عند ممارسته بانتظام وبتفاصيل محددة.', 'American Psychological Association — Gratitude', 'https://www.apa.org/topics/gratitude'),
  ('e1000004-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000004', 9, 3, 'ما الذي تحتاجه اليوم؟', 'وقفة دقيقتين قبل النوم: شعور، احتياج، وخطوة صغيرة.', 'reflection', NULL, NULL, 'اكتب: شعور واحد أشعر به الآن، واحتياج واحد وراءه، وخطوة صغيرة تلبيته غداً.', 20, 'ربط المشاعر بالاحتياجات يحوّل التوتر إلى معلومات قابلة للعمل.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress');

-- التواصل والقيادة: مهارات التأثير
UPDATE public.learning_paths SET
  title = 'التواصل والقيادة: مهارات التأثير',
  description = '5 أسابيع لتطوير حضورك: استماع يفتح الناس، إقناع بلا تلاعب، قرارات أوضح، وتعامل ناضج مع الشخصيات الصعبة.',
  duration_weeks = 5,
  difficulty = 'intermediate',
  cover_emoji = '🎙️',
  evidence_summary = 'مبني على مبادئ العادات السبع (ستيفن كوفي)، وعلم الإقناع (تشالديني)، والذكاء العاطفي في القيادة (جولمان)، وأبحاث التواصل في فرق العمل.'
WHERE id = 'b1000001-0000-4000-8000-000000000008';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000008';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000008-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000008', 1, 1, 'العادات السبع: من الاعتماد إلى الاستقلال', 'لماذا تبدأ القيادة بقيادة الذات؟ وكيف تنتقل من رد الفعل إلى الاختيار؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b5811652-ba58-4e7c-9a78-424f5f727145'::uuid) THEN 'b5811652-ba58-4e7c-9a78-424f5f727145'::uuid END, NULL, NULL, 20, 'النموذج يبدأ بالاستقلال الشخصي قبل القدرة على القيادة والتعاون مع الآخرين.', 'FranklinCovey — The 7 Habits', 'https://www.franklincovey.com/the-7-habits/'),
  ('e1000008-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000008', 2, 1, 'الإقناع: التأثير بلا تلاعب', 'الفرق بين الإقناع والتلاعب، والمبادئ التي تجعل الناس يقولون «نعم» عن قناعة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '5e149bfe-968d-4906-be49-3bda98898f0c'::uuid) THEN '5e149bfe-968d-4906-be49-3bda98898f0c'::uuid END, NULL, NULL, 20, 'الإقناع المستدام يقوم على المعاملة بالمثل والالتزام والسلطة والمصداقية، لا على الضغط.', 'Robert Cialdini — Principles of Persuasion', 'https://www.influenceatwork.com/principles-of-persuasion/'),
  ('e1000008-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000008', 3, 1, 'قرار واحد لكل اجتماع', 'اجعل كل اجتماع ينتهي بقرار واضح ومسؤول محدد.', 'tip', NULL, NULL, 'ابدأ كل اجتماع بسؤال: ما القرار الذي نريد الخروج به؟ وأنهِه بمن يفعل ماذا ومتى. لا تغادر قبل كتابة الثلاثة.', 20, 'الاجتماعات الفعالة تُقاس بقراراتها لا بعدد الحاضرين أو طول النقاش.', 'Harvard Business Review — Running Meetings', 'https://hbr.org/topic/subject/meetings'),
  ('e1000008-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000008', 4, 2, 'من مدير إلى قائد', 'ما الذي يتغير عندما تنتقل من إدارة المهام إلى قيادة الناس؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '19caac63-8419-4a8e-b123-ef84ac31061e'::uuid) THEN '19caac63-8419-4a8e-b123-ef84ac31061e'::uuid END, NULL, NULL, 20, 'القيادة تركز على الرؤية وتمكين الفريق، بينما تركز الإدارة على التنفيذ والرقابة.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership'),
  ('e1000008-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000008', 5, 2, 'التفاوض: كيف تقنع؟', 'لماذا يفشل التفاوض عندما يتحول إلى معركة إرادات؟ وكيف تبحث عن مصلحة مشتركة؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a5229509-2680-4119-af1c-d15e7adc3019'::uuid) THEN 'a5229509-2680-4119-af1c-d15e7adc3019'::uuid END, NULL, NULL, 20, 'التفاوض الفعال يفصل الأشخاص عن المشكلة ويبحث عن خيارات تخدم الطرفين.', 'Harvard Program on Negotiation', 'https://www.pon.harvard.edu/'),
  ('e1000008-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000008', 6, 2, 'قُد اجتماعاً أو مبادرة', 'اختر اجتماعاً واحداً هذا الأسبوع وطبّق عليه قاعدة القرار الواحد.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '68eee29b-1087-427a-a668-04c273aa23d4'::uuid) THEN '68eee29b-1087-427a-a668-04c273aa23d4'::uuid END, NULL, 40, 'الممارسة في سياق عمل حقيقي هي التي تحوّل المهارة من معرفة إلى سلوك.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership'),
  ('e1000008-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000008', 7, 3, 'قوانين الكاريزما', 'الكاريزما ليست موهبة غامضة؛ إنها سلوكيات حضور يمكن تعلمها.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '7e863bc5-0e18-4966-985e-6f7428c75f84'::uuid) THEN '7e863bc5-0e18-4966-985e-6f7428c75f84'::uuid END, NULL, NULL, 20, 'الحضور والاستماع والتعبير عن القيمة يبنيان انطباعاً أقوى من الكلام الكثير.', 'Harvard Business Review — What Makes a Leader?', 'https://hbr.org/2004/01/what-makes-a-leader'),
  ('e1000008-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000008', 8, 3, 'التواصل مع الشخصيات الصعبة', 'كيف تتعامل مع من يقاطع أو يبالغ أو يهاجم دون أن تفقد موقفك؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e7ab7798-f824-478d-9e5c-37b144d57f45'::uuid) THEN 'e7ab7798-f824-478d-9e5c-37b144d57f45'::uuid END, NULL, NULL, 20, 'فهم أنماط الشخصيات يقلل الانفعال ويسمح باختيار استجابة تحافظ على الحدود والعلاقة.', 'Harvard Business Review — Difficult Conversations', 'https://hbr.org/topic/subject/difficult-conversations'),
  ('e1000008-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000008', 9, 3, 'أثرك على الفريق', 'مراجعة أسبوعية قصيرة: من شعر أنه مرئي بسببي؟ وما السلوك الذي سأكرره؟', 'reflection', NULL, NULL, 'اكتب: موقفاً أثرت فيه إيجاباً، وموقفاً تمنيت لو تعاملت فيه بشكل مختلف، وسلوكاً واحداً ستكرره.', 20, 'الوعي بالأثر الشخصي هو أول خطوة في تطوير القيادة والثقة.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership');

-- Restore progress on the rebuilt paths by step_order.
INSERT INTO public.user_path_step_progress (user_id, step_id, completed_at)
SELECT b.user_id, ns.id, b.completed_at
FROM potkast_migration_internal.professional_path_progress_backup b
JOIN public.learning_path_steps ns
  ON ns.path_id = b.path_id AND ns.step_order = b.step_order
ON CONFLICT (user_id, step_id) DO NOTHING;

-- Evidence summaries for the 8 seeded professional paths.
UPDATE public.learning_paths SET evidence_summary = 'مبني على تجارب مؤسسي مشاريع حقيقية في السوق العربي، ومبادئ دراسة الجدوى والتحول من الخدمة إلى المنتج، وإدارة المخزون والتسعير.' WHERE id = 'b1000002-0000-4000-8000-000000000001';
UPDATE public.learning_paths SET evidence_summary = 'مبني على تحليلات تقنية موثقة لتطورات الذكاء الاصطناعي، مع ربطها بأثرها على العمل والخصوصية والقرار اليومي.' WHERE id = 'b1000002-0000-4000-8000-000000000002';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ التنويع وإدارة المخاطر وحماية المستثمر، مع أمثلة من السوق العربي.' WHERE id = 'b1000002-0000-4000-8000-000000000003';
UPDATE public.learning_paths SET evidence_summary = 'مبني على إرشادات NIMH للتوتر والقلق، ومبادئ المرونة النفسية والامتنان وتقدير الذات.' WHERE id = 'b1000002-0000-4000-8000-000000000004';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ التواصل غير العنيف، وأبحاث العلاقات الزوجية (Gottman)، ولغات الحب الخمس.' WHERE id = 'b1000002-0000-4000-8000-000000000005';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ القراءة العميقة والتفكير النقدي والتعلم المستمر.' WHERE id = 'b1000002-0000-4000-8000-000000000006';
UPDATE public.learning_paths SET evidence_summary = 'مرجعه القرآن والسنة في الرقائق والعبادات، مع مبادئ التأمل والمراجعة الذاتية.' WHERE id = 'b1000002-0000-4000-8000-000000000007';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ اتخاذ القرار تحت عدم اليقين، والقيادة الاستراتيجية، والذكاء العاطفي.' WHERE id = 'b1000002-0000-4000-8000-000000000008';

DROP TABLE potkast_migration_internal.professional_path_progress_backup;

COMMIT;

-- ============================================================
-- FILE: 20261201020000_strong_personality_learning_path.sql
-- ============================================================

-- Create the category and its learning path without relying on unseeded episode UUIDs.
BEGIN;

-- 1) Create category if missing
insert into public.categories (id, name_ar, icon, color)
select gen_random_uuid(), 'الشخصية القوية', 'Sparkles', '#C2410C'
where not exists (
  select 1 from public.categories where name_ar = 'الشخصية القوية'
);

-- 2) Resolve category id
with cat as (
  select id from public.categories where name_ar = 'الشخصية القوية' limit 1
)
-- 3) Move selected podcasts into the category
update public.podcasts p
set category_id = cat.id
from cat
where p.id in (
  -- Core strong-personality shows
  '6e963e1b-c5ca-4ee8-8fe6-8e660735fa4e', -- سلسلة صوتية "الشخصية القوية" مع ياسر الحزيمي
  'b4a07d09-39a2-4e34-9c2a-e04215eb455f', -- دورة الشخصية القوية
  '706d66a3-c8d7-44cb-b65f-8d210d544b50', -- برادايم شفت
  '32ad9d4f-5882-4c42-b890-e3c68b6c7a95', -- خلك انت:رسالتي لكل شخص يحس انه مو كفاية
  '475bdd1d-c955-4398-ae2c-a6055f37d68e', -- Jur3a Podcast | بودكاست جرعة

  -- Expanded: strong relevance to confidence/self-esteem/assertiveness/boundaries
  '319998e9-7d7e-436a-b850-b5b1c53e09c5', -- من زكاها - تطوير الذات
  '0773749c-d302-4588-93f1-8e61b30c35ed', -- كلام وعي
  '430461d0-8db7-40d9-86ce-56511ae9aa07', -- بودكاست وعي| podcast@wahe4
  '98a32158-91ca-465d-8ff9-8feea1f5f270', -- مشورة

  -- Improvisation / quick wit / response skills (فن الرد وسرعة البديهة والارتجال)
  'edcf03e6-ba23-4d69-b125-c2907978b238', -- ارتجال بودكاست
  '05684a53-4ef3-4774-a466-08762e8c4af5'  -- أروقة (يتضمن حلقة "فن الرد")
);

-- 1) أعمدة الدليل والمصدر (موجودة غالباً، والإضافة آمنة) ----------------------
alter table public.learning_paths
  add column if not exists evidence_summary text;

alter table public.learning_path_steps
  add column if not exists evidence_text text,
  add column if not exists source_label text,
  add column if not exists source_url text;

-- 2) المسار -------------------------------------------------------------------
insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values
  (
    'd4000000-0000-4000-8000-000000000001',
    'الشخصية القوية: الرد والارتجال وفن الدفاع',
    'مسار عملي يبني شخصية واثقة من الداخل، ويعلّمك كيف تضع حدودك، تردّ بذكاء وهدوء، وتتصرّف بسرعة بديهة في المواقف الضاغطة — من الاستفزاز والإهانة إلى الحوار والارتجال. كل خطوة مرتبطة بحلقة حقيقية داخل صدى.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    8,
    'intermediate',
    '🛡️',
    'مسار مبني حصرياً على حلقات حقيقية من صدى: مشورة، برادايم شفت، من زكاها، أروقة، ملخص كتاب، حياتنا، أسمار، وارتجال بودكاست — مع إشارة للدورة الكاملة والسلسلة الصوتية للشخصية القوية. لا يحتوي على حلقات أو ادعاءات مُختلقة.'
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

-- 3) مهام تطبيقية مرتبطة بالحلقات ---------------------------------------------
insert into public.missions
  (id, title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id, min_level)
values
  (
    'd5000000-0000-4000-8000-000000000101',
    'ثلاث نقاط قوة وموقف واحد',
    'اكتب ثلاث نقاط قوة حقيقية في شخصيتك، وموقفاً واحداً استخدمتها فيه. الهدف: تقدير ذات مبني على دليل، لا على مجاملة.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'easy', 50, 10, 'daily',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid) THEN '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid END, 1
  ),
  (
    'd5000000-0000-4000-8000-000000000102',
    'قول «لا» باحترام مرة واحدة',
    'اختر موقفاً واحداً هذا الأسبوع وقل فيه «لا» بهدوء ووضوح، دون تبرير زائد. سجّل ما حدث وكيف شعرت بعدها.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'medium', 80, 15, 'weekly',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid) THEN '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid END, 2
  ),
  (
    'd5000000-0000-4000-8000-000000000103',
    'أعد كتابة ردك على موقف استفزازي',
    'تذكّر موقفاً استُفززت فيه، واكتب الرد الأول الذي جاء في بالك، ثم أعد صياغته بردّ هادئ وحاسم. قارن بين النسختين.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'medium', 90, 20, 'weekly',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid) THEN 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid END, 2
  ),
  (
    'd5000000-0000-4000-8000-000000000104',
    'تمرين ارتجال 3 دقائق يومياً',
    'اختر موضوعاً عشوائياً وتحدّث عنه 3 دقائق دون تحضير، مرة يومياً لخمسة أيام. سجّل ما تحسّن في سرعة البديهة والحضور.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'hard', 120, 15, 'daily',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid) THEN '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid END, 3
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  difficulty = excluded.difficulty,
  xp_reward = excluded.xp_reward,
  duration_minutes = excluded.duration_minutes,
  type = excluded.type,
  linked_episode_id = excluded.linked_episode_id,
  min_level = excluded.min_level;

-- 4) خطوات المسار -------------------------------------------------------------
-- المرحلة 1: التأسيس — الثقة والذات والحدود الأولى
-- المرحلة 2: التطبيق — الرد والدفاع في المواقف الحقيقية
-- المرحلة 3: الإتقان — سرعة البديهة والارتجال والحضور
DO $$
DECLARE merged_step_count int;
BEGIN
  SELECT count(*) INTO merged_step_count
  FROM public.learning_path_steps
  WHERE id IN (
    'd4000000-0000-4000-8000-000000000401',
    'd4000000-0000-4000-8000-000000000402'
  );

  IF merged_step_count = 0 THEN
insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url)
values
  -- ===================== المرحلة 1: التأسيس =====================
  ('d4000000-0000-4000-8000-000000000101', 'd4000000-0000-4000-8000-000000000001', 1, 1,
   'الشخصية القوية: صفة أم سلوك؟',
   'ابدأ من الفكرة المحورية: القوة ليست طبعاً ثابتاً، بل سلوك يمكن تعلّمه وتكراره.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid) THEN '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid END, null,
   'اختر سلوكاً واحداً صغيراً تريد أن تكرره هذا الأسبوع، بدل انتظار أن «تصبح» شخصاً قوياً فجأة.',
   20,
   'حلقة أصلية من بودكاست مشورة مع ياسر الحزيمي تعالج الشخصية القوية كسلوك لا كصفة موروثة.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000102', 'd4000000-0000-4000-8000-000000000001', 2, 1,
   'معادلة الثقة بالنفس',
   'افهم المكونات العملية للثقة: الكفاءة، التقبل، والاستحقاق — وكيف تتحرك كل واحدة منها.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid) THEN 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid END, null,
   'لا تنتظر الثقة لتبدأ؛ ابدأ بخطوة صغيرة قابلة للتكرار، وستأتي الثقة كأثر جانبي.',
   20,
   'حلقة أصلية من برادايم شفت تشرح معادلة الثقة بالنفس بشكل تطبيقي.',
   'برادايم شفت',
   'https://potkast-iota.vercel.app/podcasts/706d66a3-c8d7-44cb-b65f-8d210d544b50'),

  ('d4000000-0000-4000-8000-000000000103', 'd4000000-0000-4000-8000-000000000001', 3, 1,
   'أوقف جلد الذات',
   'تعرّف على الفرق بين مراجعة النفس وجلدها، وكيف تستعيد صوتاً داخلياً عادلاً.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bba8732a-14cd-4098-948f-56e5c94a49c2'::uuid) THEN 'bba8732a-14cd-4098-948f-56e5c94a49c2'::uuid END, null,
   'اسأل نفسك: «هل أقول هذا الكلام لصديق؟» إن كانت الإجابة لا، فغيّر طريقة حديثك مع نفسك.',
   20,
   'حلقة أصلية من من زكاها عن جلد الذات ولوم النفس المفرط.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000104', 'd4000000-0000-4000-8000-000000000001', 4, 1,
   'ثلاث نقاط قوة وموقف واحد',
   'طبّق مهمة بناء تقدير الذات: ثلاث نقاط قوة حقيقية، وموقف واحد استخدمتها فيه.',
   'mission', null, 'd5000000-0000-4000-8000-000000000101',
   'اكتب النقاط الثلاث بصيغة سلوك، لا صفة: «أهدأ عند الغضب» أفضل من «شخص هادئ».',
   30, null, null, null),

  ('d4000000-0000-4000-8000-000000000105', 'd4000000-0000-4000-8000-000000000001', 5, 1,
   'قول «لا» وتوكيد الذات',
   'التوكيد ليس عدوانية؛ إنه التعبير عن الحق والحدّ بوضوح، دون تجاوز حق الآخر.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid) THEN '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid END, null,
   'استخدم صيغة قصيرة: «أفهم طلبك، لكن لا أستطيع هذه المرة». لا تحتاج إلى محاضرة تبرير.',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن توكيد الذات وصعوبة قول «لا».',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000106', 'd4000000-0000-4000-8000-000000000001', 6, 1,
   'المطالبة بالحقوق والحدود',
   'لماذا نخاف المطالبة بحقنا؟ وكيف نضع حداً واضحاً بهدوء وثقة؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b0f83889-7766-4434-bc92-e374efb98762'::uuid) THEN 'b0f83889-7766-4434-bc92-e374efb98762'::uuid END, null,
   'الحدّ الجيد يصف سلوكاً لا شخصاً: «لا أتقبل رفع الصوت» أوضح من «أنت شخص سيئ».',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن الحدود والحقوق والخوف من المطالبة.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  -- ===================== المرحلة 2: التطبيق =====================
  ('d4000000-0000-4000-8000-000000000201', 'd4000000-0000-4000-8000-000000000001', 7, 2,
   'وداعاً لإرضاء الجميع',
   'تعرّف على تكلفة إرضاء الجميع، وكيف تخرج من شخصية الضعف إلى شخصية تختار.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '2550b973-78b2-4700-b5b1-703d9c95510e'::uuid) THEN '2550b973-78b2-4700-b5b1-703d9c95510e'::uuid END, null,
   'قبل أن توافق على طلب، اسأل: «هل أستطيع؟ هل أريد؟ ما الذي سأخسره؟»',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن التوقف عن إرضاء الجميع.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000202', 'd4000000-0000-4000-8000-000000000001', 8, 2,
   'قول «لا» باحترام مرة واحدة',
   'حوّل الفهم إلى فعل: موقف واحد هذا الأسبوع تقول فيه «لا» بهدوء ووضوح.',
   'mission', null, 'd5000000-0000-4000-8000-000000000102',
   'سجّل الموقف، وجملتك، وردّ الطرف الآخر، وشعورك بعد 24 ساعة.',
   40, null, null, null),

  ('d4000000-0000-4000-8000-000000000203', 'd4000000-0000-4000-8000-000000000001', 9, 2,
   'فن الرد على المستفز',
   'كيف تسيطر على الحوار ولا تُسحب إلى معركة كلامية؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid) THEN 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid END, null,
   'لا ترد على الاستفزاز بنفس مستوى الانفعال؛ اخفض سرعتك وصوتك، وزد وضوحك.',
   20,
   'حلقة أصلية من بودكاست أروقة عن فن الرد والتعامل مع الشخص المستفز.',
   'أروقة',
   'https://potkast-iota.vercel.app/podcasts/05684a53-4ef3-4774-a466-08762e8c4af5'),

  ('d4000000-0000-4000-8000-000000000204', 'd4000000-0000-4000-8000-000000000001', 10, 2,
   'هندسة الردود: فن الرد القاتل',
   'افهم بنية الردّ الفعّال: متى تتجاهل، ومتى تواجه، ومتى تُنهي الحوار.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b99c217f-9ee3-4bae-8b37-d6b8495f38ef'::uuid) THEN 'b99c217f-9ee3-4bae-8b37-d6b8495f38ef'::uuid END, null,
   'الرد القوي ليس أطول رد؛ أحياناً أقوى رد هو جملة قصيرة تضع الحد وتغلق الموضوع.',
   20,
   'ملخص كتاب فن الرد القاتل: هندسة الردود للتعامل مع الاستفزازات.',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000205', 'd4000000-0000-4000-8000-000000000001', 11, 2,
   'فن الرد الدبلوماسي',
   'تعلّم كيف تدافع عن موقفك دون أن تحرق الجسر أو تخسر علاقة ضرورية.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e5aaf4ac-fcdc-452c-b14a-7e4ee4b83647'::uuid) THEN 'e5aaf4ac-fcdc-452c-b14a-7e4ee4b83647'::uuid END, null,
   'استخدم قاعدة: «أفهم وجهة نظرك… لكن موقفي هو…» — اعتراف + حد + بديل.',
   20,
   'ملخص كتاب فن الرد الدبلوماسي: دليل استراتيجي للمعارك اللفظية.',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000206', 'd4000000-0000-4000-8000-000000000001', 12, 2,
   'الرد على الإهانة والمواقف المحرجة',
   'ماذا تفعل عندما يضعك أحدهم في موقف محرج أمام الآخرين؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '6b9df476-eb6c-43fe-8268-8d7635b4d324'::uuid) THEN '6b9df476-eb6c-43fe-8268-8d7635b4d324'::uuid END, null,
   'لا تشرح ولا تعتذر تلقائياً؛ اسأل سؤالاً هادئاً يعيد الكرة للطرف الآخر.',
   20,
   'حلقة أصلية من من زكاها عن فن الرد على الإهانة والمواقف المحرجة.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000207', 'd4000000-0000-4000-8000-000000000001', 13, 2,
   'درعك النفسي: طيب لا ضعيف',
   'كيف تحافظ على طيبتك دون أن تتحوّل إلى شخص يُستغَل؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bafee10e-0b92-4a9c-8133-6f795f5c13fd'::uuid) THEN 'bafee10e-0b92-4a9c-8133-6f795f5c13fd'::uuid END, null,
   'الطيبة بلا حدّ ليست فضيلة؛ الحدّ هو ما يحمي الطيبة من أن تُستهلك.',
   20,
   'ملخص كتاب درعك النفسي: كيف تكون طيباً لا ضعيفاً؟',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000208', 'd4000000-0000-4000-8000-000000000001', 14, 2,
   'التعامل مع الشخصية الاستفزازية',
   'افهم دوافع الشخصية الاستفزازية، وكيف تخرج من فخّ الانفعال.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a1c392a9-c451-466e-b96e-c04636302583'::uuid) THEN 'a1c392a9-c451-466e-b96e-c04636302583'::uuid END, null,
   'لا تحاول «الفوز» على المستفز؛ اهدف إلى إنهاء الموقف بأقل خسارة.',
   20,
   'حلقة أصلية من حياتنا عن التعامل مع الشخصية الاستفزازية.',
   'حياتنا — سكاي نيوز عربية',
   'https://potkast-iota.vercel.app/podcasts/450f8bec-97cf-4f5b-bb8f-095cb3015922'),

  -- ===================== المرحلة 3: الإتقان =====================
  ('d4000000-0000-4000-8000-000000000301', 'd4000000-0000-4000-8000-000000000001', 15, 3,
   'قوة الصمت الاستراتيجي: 3 ثوانٍ قبل الرد',
   'لماذا يتوقف الأذكياء قبل الرد؟ تعلّم كيف تشتري لنفسك لحظة تفكير.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b33bc963-2642-4b28-a300-95367b8cd2ec'::uuid) THEN 'b33bc963-2642-4b28-a300-95367b8cd2ec'::uuid END, null,
   'عدّ ثلاثاً قبل الرد. الهدف ليس الصمت الدائم، بل منع الرد الانفعالي.',
   20,
   'ملخص كتاب قوة الصمت الاستراتيجي: لماذا يتوقف الأذكياء 3 ثوانٍ قبل الرد؟',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000302', 'd4000000-0000-4000-8000-000000000001', 16, 3,
   'أعد كتابة ردك على موقف استفزازي',
   'تمرين كتابي يحوّل الردّ الانفعالي إلى ردّ هادئ وحاسم.',
   'mission', null, 'd5000000-0000-4000-8000-000000000103',
   'اكتب الرد الأول، ثم احذف كل جملة هدفها الانتصار لا الحل.',
   40, null, null, null),

  ('d4000000-0000-4000-8000-000000000303', 'd4000000-0000-4000-8000-000000000001', 17, 3,
   'سرعة البديهة: فطرية أم مكتسبة؟',
   'افهم ما الذي يُدرَّب فعلاً في سرعة البديهة، وما الذي لا يُدرَّب.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'ef53b1c7-a4d5-45ce-be12-8ec27f91ab05'::uuid) THEN 'ef53b1c7-a4d5-45ce-be12-8ec27f91ab05'::uuid END, null,
   'ابدأ بتمارين قصيرة يومياً: موضوع عشوائي، 60 ثانية كلام، ثم مراجعة.',
   20,
   'حلقة أصلية من حياتنا عن سرعة البديهة: فطرية أم مكتسبة؟',
   'حياتنا — سكاي نيوز عربية',
   'https://potkast-iota.vercel.app/podcasts/450f8bec-97cf-4f5b-bb8f-095cb3015922'),

  ('d4000000-0000-4000-8000-000000000304', 'd4000000-0000-4000-8000-000000000001', 18, 3,
   'سرعة البديهة وارتجال الشعراء',
   'حلقة تكشف كيف يبني الشعراء سرعة الاستجابة والارتجال في المواقف الحيّة.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '56657192-9fa1-4733-acb8-235ff6caa94c'::uuid) THEN '56657192-9fa1-4733-acb8-235ff6caa94c'::uuid END, null,
   'لاحظ بنية الرد الارتجالي: فكرة مركزية + صورة + خاتمة قصيرة. تدرّب على الثلاثة.',
   20,
   'حلقة أصلية من أسمار عن سرعة البديهة وارتجال الشعراء.',
   'أسمار — مايكس',
   'https://potkast-iota.vercel.app/podcasts/12547e3c-e5b5-4835-abc6-c784afabebc2'),

  ('d4000000-0000-4000-8000-000000000305', 'd4000000-0000-4000-8000-000000000001', 19, 3,
   'ارتجال بودكاست: تدريب على الحضور',
   'استمع إلى حوار ارتجالي حقيقي، وراقب كيف يُبنى الكلام دون نصّ مسبق.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid) THEN '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid END, null,
   'سجّل لنفسك دقيقة ارتجال واحدة يومياً، وأعد الاستماع مرة واحدة فقط لرصد الحشو.',
   20,
   'حلقة أصلية من ارتجال بودكاست، حوار عفوي قائم على الارتجال.',
   'ارتجال بودكاست',
   'https://potkast-iota.vercel.app/podcasts/edcf03e6-ba23-4d69-b125-c2907978b238'),

  ('d4000000-0000-4000-8000-000000000306', 'd4000000-0000-4000-8000-000000000001', 20, 3,
   'طاقة الحضور: ما تطرحه لا ما تضيفه',
   'الحضور ليس تمثيلاً؛ إنه ما تطرحه من ثقل وهدوء ووضوح.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '39986f8d-d5d6-4efd-b2d0-0567d7533826'::uuid) THEN '39986f8d-d5d6-4efd-b2d0-0567d7533826'::uuid END, null,
   'قلّل ما تضيفه من حركات وكلام زائد؛ اترك مساحة للفكرة تصل.',
   20,
   'حلقة أصلية من برادايم شفت عن طاقة الحضور والكاريزما.',
   'برادايم شفت',
   'https://potkast-iota.vercel.app/podcasts/706d66a3-c8d7-44cb-b65f-8d210d544b50'),

  ('d4000000-0000-4000-8000-000000000307', 'd4000000-0000-4000-8000-000000000001', 21, 3,
   'أسرار الكاريزما والشخصية الجذابة',
   'اجمع الخيوط: الثقة، الحضور، الارتجال، والحدود — في شخصية واحدة متّسقة.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '9828d1ed-2e81-4b51-bbda-39e067a4bb9e'::uuid) THEN '9828d1ed-2e81-4b51-bbda-39e067a4bb9e'::uuid END, null,
   'الكاريزما ليست إعجاب الجميع؛ إنها وضوح الشخص مع نفسه ومع الآخرين.',
   20,
   'حلقة أصلية من من زكاها عن أسرار الكاريزما والشخصية الجذابة.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000308', 'd4000000-0000-4000-8000-000000000001', 22, 3,
   'تمرين ارتجال 3 دقائق يومياً',
   'حوّل المعرفة إلى مهارة: خمسة أيام من الارتجال القصير مع تسجيل التقدّم.',
   'mission', null, 'd5000000-0000-4000-8000-000000000104',
   'لا تصحّح أثناء الكلام؛ سجّل، ثم راجع مرة واحدة في نهاية اليوم.',
   50, null, null, null),

  ('d4000000-0000-4000-8000-000000000309', 'd4000000-0000-4000-8000-000000000001', 23, 3,
   'خطة 7 أيام: شخصية أقوى ورد أهدأ',
   'اختر ثلاث عادات من المسار وطبّقها سبعة أيام: حدّ صغير، وقفة قبل الرد، وتمرين ارتجال.',
   'reflection', null, null,
   'اكتب في نهاية الأسبوع: ما الذي تغيّر في ردودك؟ وما الموقف الذي تريد إعادة التدرب عليه؟',
   30,
   'خطوة تأملية تجمع مهارات المسار في روتين أسبوعي قابل للقياس.',
   'صدى — مسار الشخصية القوية',
   null),

  ('d4000000-0000-4000-8000-000000000310', 'd4000000-0000-4000-8000-000000000001', 24, 3,
   'للمزيد: دورة الشخصية القوية الكاملة',
   'لو حابب تغوص أعمق، دورة الشخصية القوية مع ياسر الحزيمي (٤ أجزاء) والسلسلة الصوتية (٦ أجزاء) متاحة كاملة داخل صدى تحت قسم الشخصية القوية.',
   'tip', null, null,
   'ابدأ بالدورة التدريبية (٤ أجزاء)، وبعدها السلسلة الصوتية للمراجعة والترسيخ.',
   10,
   'الدورة التدريبية والسلسلة الصوتية موجودتان داخل صدى كحلقات حقيقية مصنّفة تحت «الشخصية القوية»، وتم التحقق من معرّفاتها قبل الإضافة.',
   'دورة الشخصية القوية — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/b4a07d09-39a2-4e34-9c2a-e04215eb455f')
on conflict (id) do update set
  path_id = excluded.path_id,
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;
  ELSIF merged_step_count <> 2 THEN
    RAISE EXCEPTION 'The confidence-path merge is partially applied; expected both merged steps 401 and 402, found %.', merged_step_count;
  END IF;
END $$;

COMMIT;

-- ============================================================
-- FILE: 20261201030000_merge_confidence_path_safely.sql
-- ============================================================

-- Merge the confidence path safely and preserve user favorites/progress.
-- ============================================================================
--  دمج مسار «بناء الثقة بالنفس» داخل «الشخصية القوية»
--  + تنظيف بودكاست «إدمان إيجابي» بعد استيراد كل حلقاته الرسمية (48 حلقة)
--
--  ما يفعله هذا الملف:
--  1) يحذف نسختي مسار «بناء الثقة بالنفس» المكررتين. محتواهما الأصلي كان
--     مربوطاً بحلقات لا علاقة لها بالثقة (بودكاست «الفجر»)، فلم يكن صالحاً
--     للدمج كما هو.
--  2) يضيف للـمسار القوي الخطوتين الحقيقيتين الناقصتين من فكرة المسار القديم:
--     مهمة الخروج من منطقة الراحة، وحلقة تلقّي النقد من مشورة.
--  3) يحذف نسختي بودكاست «إدمان إيجابي» الفارغتين (0 حلقة) ويُبقي النسخة
--     الكاملة ذات الـ48 حلقة.
--
--  آمن لإعادة التشغيل: إعادة الترتيب تتم مرة واحدة فقط عبر وجود الخطوة 309.
-- ============================================================================

begin;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))) THEN
    RAISE EXCEPTION 'Cannot merge Positive Addiction duplicates before the canonical podcast exists.';
  END IF;
END $$;

INSERT INTO public.favorites (user_id, podcast_id, created_at)
SELECT f.user_id, target.id, f.created_at
FROM public.favorites f
CROSS JOIN LATERAL (SELECT p.id FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) ORDER BY (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) DESC,p.created_at,p.id LIMIT 1) target
WHERE f.podcast_id IN ('4ab0bbab-55a7-46af-818f-6182131e22a6','8dff4bb9-6e0c-4eb8-8d85-5da2367d79c1')
ON CONFLICT (user_id, podcast_id) DO NOTHING;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.user_path_enrollments WHERE path_id IN ('02b44b3e-2754-4be5-8f33-c8a892b6e496','8f9136aa-f258-47c9-8b6d-78b3972959d7'))
     OR EXISTS (SELECT 1 FROM public.user_path_step_progress p JOIN public.learning_path_steps s ON s.id=p.step_id WHERE s.path_id IN ('02b44b3e-2754-4be5-8f33-c8a892b6e496','8f9136aa-f258-47c9-8b6d-78b3972959d7')) THEN
    RAISE EXCEPTION 'Refusing to delete confidence paths that contain user enrollments or progress.';
  END IF;
END $$;


-- ---------------------------------------------------------------------------
-- 1) إدمان إيجابي: حذف البودكاستات الفارغة المكررة
-- ---------------------------------------------------------------------------
delete from public.podcasts p
where p.host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1)
  and p.id in (
    '4ab0bbab-55a7-46af-818f-6182131e22a6',
    '8dff4bb9-6e0c-4eb8-8d85-5da2367d79c1'
  )
  and not exists (
    select 1 from public.episodes e where e.podcast_id = p.id
  );

update public.podcasts p
set episodes_count = (
  select count(*) from public.episodes e where e.podcast_id = p.id
)
where p.host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1);

-- ---------------------------------------------------------------------------
-- 2) مهمة الخروج من منطقة الراحة (من المسار القديم، بصياغة تطبيقية)
-- ---------------------------------------------------------------------------
insert into public.missions (
  id, title, description, category_id, difficulty, xp_reward,
  duration_minutes, type, linked_episode_id, min_level
)
values (
  'd5000000-0000-4000-8000-000000000105',
  'اخرج من منطقة راحتك مرة واحدة',
  'اختر فعلاً واحداً تتجنّبه بسبب الخوف أو الإحراج — كلام أمام مجموعة، رفض طلب، أو بدء محادثة — ونفّذه هذا الأسبوع. الهدف: دليل حقيقي على أن الخوف لا يقرّر نيابةً عنك.',
  (SELECT id FROM public.categories WHERE name_ar = 'الشخصية القوية' LIMIT 1),
  'medium', 40, 20, 'daily',
  CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id='d5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid) THEN 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid END, 1
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  difficulty = excluded.difficulty,
  xp_reward = excluded.xp_reward,
  duration_minutes = excluded.duration_minutes,
  type = excluded.type,
  linked_episode_id = excluded.linked_episode_id,
  min_level = excluded.min_level;

-- ---------------------------------------------------------------------------
-- 3) إعادة ترتيب خطوات المسار القوي وإدراج الخطوتين الجديدتين
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from public.learning_path_steps
    where id = 'd4000000-0000-4000-8000-000000000401'
  ) then
    -- إزاحة مؤقتة لتجنّب تعارض المفتاح الفريد (path_id, step_order)
    update public.learning_path_steps
    set step_order = step_order + 1000
    where path_id = 'd4000000-0000-4000-8000-000000000001';

    with mapping(old_order, new_order) as (
      values
        (1, 1), (2, 2), (3, 3), (4, 4), (5, 5), (6, 6),
        (7, 8), (8, 9), (9, 10), (10, 11), (11, 12),
        (12, 13), (13, 14), (14, 15),
        (15, 17), (16, 18), (17, 19), (18, 20), (19, 21),
        (20, 22), (21, 23), (22, 24), (23, 25), (24, 26)
    )
    update public.learning_path_steps s
    set step_order = m.new_order
    from mapping m
    where s.path_id = 'd4000000-0000-4000-8000-000000000001'
      and s.step_order = m.old_order + 1000;

    insert into public.learning_path_steps (
      id, path_id, step_order, stage, title, description, step_type,
      linked_episode_id, linked_mission_id, tip_text, xp_reward,
      evidence_text, source_label, source_url
    )
    values
      (
        'd4000000-0000-4000-8000-000000000401',
        'd4000000-0000-4000-8000-000000000001',
        7, 1,
        'اخرج من منطقة راحتك مرة واحدة',
        'حوّل الكلام عن الثقة إلى فعل: مهمة واحدة تخرج بها عن منطقة راحتك هذا الأسبوع.',
        'mission',
        null,
        'd5000000-0000-4000-8000-000000000105',
        'اختر شيئاً صغيراً بما يكفي لتفعله، وكبيراً بما يكفي ليربكك قليلاً.',
        40, null, null, null
      ),
      (
        'd4000000-0000-4000-8000-000000000402',
        'd4000000-0000-4000-8000-000000000001',
        16, 2,
        'تلقّي النقد دون أن تنكسر',
        'افرق بين النقد الذي يصلحك والنقد الذي يهدمك، وتدرّب على الردّ عليه بهدوء ووضوح.',
        'podcast',
        CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id='a9b03173-b473-4291-8005-48f73265f63c'::uuid) THEN 'a9b03173-b473-4291-8005-48f73265f63c'::uuid END,
        null,
        'قبل أن تردّ على النقد، اسأل: «هل فيه جزء صحيح؟» خذ الجزء الصحيح فقط، واترك الباقي.',
        20,
        'حلقة أصلية من مشورة مع ياسر الحزيمي عن تقبّل الانتقاد بين المدح والذم.',
        'مشورة — ياسر الحزيمي',
        'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'
      );
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 4) حذف مساري «بناء الثقة بالنفس» المكررين (تُحذف خطواتهما تلقائياً)
-- ---------------------------------------------------------------------------
delete from public.learning_paths
where id in (
  '02b44b3e-2754-4be5-8f33-c8a892b6e496',
  '8f9136aa-f258-47c9-8b6d-78b3972959d7'
)
and title = 'بناء الثقة بالنفس';

commit;

-- ---------------------------------------------------------------------------
-- التحقق
-- ---------------------------------------------------------------------------
select
  count(*) as steps,
  count(*) filter (where stage = 1) as stage_1,
  count(*) filter (where stage = 2) as stage_2,
  count(*) filter (where stage = 3) as stage_3,
  sum(xp_reward) as total_xp
from public.learning_path_steps
where path_id = 'd4000000-0000-4000-8000-000000000001';

select step_order, stage, step_type, title
from public.learning_path_steps
where path_id = 'd4000000-0000-4000-8000-000000000001'
order by step_order;

select count(*) as confidence_paths_left
from public.learning_paths
where title = 'بناء الثقة بالنفس';

select id, title, episodes_count
from public.podcasts
where host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1)
order by episodes_count desc;

-- ============================================================
-- FILE: 20261201040000_learning_paths_evidence_patch.sql
-- ============================================================

-- Apply the evidence citations for seeded and supplemental learning paths.
BEGIN;
UPDATE public.learning_path_steps SET evidence_text='تقدير الذات يُبنى عبر أفعال قابلة للتحقق ومواقف ملموسة، لا عبر تأكيدات عامة.', source_label='American Psychological Association — Self-Esteem', source_url='https://www.apa.org/topics/self-esteem' WHERE id='d4000000-0000-4000-8000-000000000104';
UPDATE public.learning_path_steps SET evidence_text='الخروج التدريجي من منطقة الراحة يزيد الكفاءة الذاتية ويقلل التجنب.', source_label='American Psychological Association — Resilience', source_url='https://www.apa.org/topics/resilience' WHERE id='d4000000-0000-4000-8000-000000000401';
UPDATE public.learning_path_steps SET evidence_text='التوكيد الذاتي والحدود الواضحة تقلل الاستياء وتحسن جودة العلاقات.', source_label='Mind — Assertiveness', source_url='https://www.mind.org.uk/information-support/types-of-mental-health-problems/assertiveness/' WHERE id='d4000000-0000-4000-8000-000000000202';
UPDATE public.learning_path_steps SET evidence_text='إعادة الصياغة المكتوبة تساعد على الفصل بين الانفعال والرد المقصود.', source_label='American Psychological Association — Anger', source_url='https://www.apa.org/topics/anger/control' WHERE id='d4000000-0000-4000-8000-000000000302';
UPDATE public.learning_path_steps SET evidence_text='الممارسة المتكررة قصيرة المدة تبني الطلاقة والارتجال أفضل من التدريب المتقطع الطويل.', source_label='Harvard Business Review — Communication', source_url='https://hbr.org/topic/subject/communication' WHERE id='d4000000-0000-4000-8000-000000000308';
UPDATE public.learning_path_steps SET evidence_text='مراجعة السلوك بعد التطبيق تحول التجربة إلى عادة قابلة للتكرار.', source_label='James Clear — Atomic Habits', source_url='https://jamesclear.com/atomic-habits' WHERE id='d4000000-0000-4000-8000-000000000309';
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على تجارب مشاريع واقعية ومبادئ اختبار السوق وإدارة المخزون والتسعير.'), source_label=COALESCE(source_label, 'Harvard Business Review — Entrepreneurship'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/entrepreneurship') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'صياغة مشكلة العميل بوضوح هي أول اختبار لجدوى المنتج قبل الاستثمار.'), source_label=COALESCE(source_label, 'Harvard Business Review — Innovation'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/innovation') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'العرض القصير القابل للاختبار يقلل مخاطر بناء منتج لا يريده السوق.'), source_label=COALESCE(source_label, 'Y Combinator — Startup Library'), source_url=COALESCE(source_url, 'https://www.ycombinator.com/library') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'المراجعة الدورية تكشف انحراف المنتج أو السعر قبل أن يتحول إلى خسارة.'), source_label=COALESCE(source_label, 'Harvard Business Review — Strategy'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/strategy') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على تطورات موثقة في الذكاء الاصطناعي وتأثيرها على العمل والخصوصية.'), source_label=COALESCE(source_label, 'OECD — Artificial Intelligence'), source_url=COALESCE(source_url, 'https://www.oecd.org/en/topics/artificial-intelligence.html') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'فهم المصطلحات التقنية يمكّن المستخدم من تقييم الأداة لا مجرد استهلاكها.'), source_label=COALESCE(source_label, 'NIST — AI Risk Management Framework'), source_url=COALESCE(source_url, 'https://www.nist.gov/itl/ai-risk-management-framework') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التجربة العملية الصغيرة تعطي قراراً أدق من الآراء العامة حول الأدوات.'), source_label=COALESCE(source_label, 'OECD — Artificial Intelligence'), source_url=COALESCE(source_url, 'https://www.oecd.org/en/topics/artificial-intelligence.html') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة أثر التقنية على المهارة المهنية ضرورية لاتخاذ قرار تعلم واعٍ.'), source_label=COALESCE(source_label, 'World Economic Forum — Future of Jobs'), source_url=COALESCE(source_url, 'https://www.weforum.org/publications/series/future-of-jobs/') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ التنويع وإدارة المخاطر وحماية المستثمر من القرارات الاندفاعية.'), source_label=COALESCE(source_label, 'Investor.gov — Introduction to Investing'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التمييز بين سعر الأصل وقيمته الأساسية يقلل قرارات المضاربة العاطفية.'), source_label=COALESCE(source_label, 'Investor.gov — Introduction to Investing'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الميزانية البسيطة ذات الصناديق الواضحة تحسن التحكم في التدفق النقدي.'), source_label=COALESCE(source_label, 'CFPB — Budgeting'), source_url=COALESCE(source_url, 'https://www.consumerfinance.gov/consumer-tools/budgeting/') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'تحديد حد المخاطرة مسبقاً يحمي القرار المالي وقت التقلب.'), source_label=COALESCE(source_label, 'Investor.gov — Risk'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing/investing-basics/what-risk') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على إرشادات الصحة النفسية المرونة والتوتر ونمط الحياة الصحي.'), source_label=COALESCE(source_label, 'NIMH — Caring for Your Mental Health'), source_url=COALESCE(source_url, 'https://www.nimh.nih.gov/health/topics/caring-for-your-mental-health') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التنفس البطيء قبل الرد يقلل حدة الاستجابة الانفعالية ويمنح مساحة للتفكير.'), source_label=COALESCE(source_label, 'NHS — Breathing exercises for stress'), source_url=COALESCE(source_url, 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الحركة اليومية القصيرة تحسن المزاج والطاقة وتدعم الصحة النفسية.'), source_label=COALESCE(source_label, 'WHO — Physical Activity'), source_url=COALESCE(source_url, 'https://www.who.int/news-room/fact-sheets/detail/physical-activity') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'تسمية مصادر الاستنزاف خطوة أولى لتغييرها بوعي.'), source_label=COALESCE(source_label, 'NIMH — Stress'), source_url=COALESCE(source_url, 'https://www.nimh.nih.gov/health/publications/stress') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ التواصل الفعال والاستماع والعلاقات الأسرية الصحية.'), source_label=COALESCE(source_label, 'APA — Healthy Relationships'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/relationships') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الاستماع النشط يقلل سوء الفهم ويزيد الشعور بأن الطرف الآخر مُقدَّر.'), source_label=COALESCE(source_label, 'APA — Healthy Relationships'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/relationships') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الوقت المتصل بلا مشتتات يقوي جودة التواصل الأسري.'), source_label=COALESCE(source_label, 'APA — Families'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/families') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة عادة واحدة متكررة أكثر فاعلية من محاولة تغيير كل شيء دفعة واحدة.'), source_label=COALESCE(source_label, 'James Clear — Atomic Habits'), source_url=COALESCE(source_url, 'https://jamesclear.com/atomic-habits') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ القراءة الواعية والتفكير النقدي وفحص المعلومة.'), source_label=COALESCE(source_label, 'UNESCO — Media and Information Literacy'), source_url=COALESCE(source_url, 'https://www.unesco.org/en/media-information-literacy') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'القراءة بسؤال مسبق تزيد الفهم وتقلل التصفح السلبي.'), source_label=COALESCE(source_label, 'Harvard Library — Reading Strategies'), source_url=COALESCE(source_url, 'https://guides.library.harvard.edu/sixreadinghabits') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التلخيص القصير اختبار عملي للفهم وليس مجرد حفظ.'), source_label=COALESCE(source_label, 'Harvard Library — Reading Strategies'), source_url=COALESCE(source_url, 'https://guides.library.harvard.edu/sixreadinghabits') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة ما صدّقته سابقاً تنمي التفكير النقدي والمرونة الذهنية.'), source_label=COALESCE(source_label, 'UNESCO — Media and Information Literacy'), source_url=COALESCE(source_url, 'https://www.unesco.org/en/media-information-literacy') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مرجعه القرآن والسنة ومبادئ المداومة والمراجعة الذاتية.'), source_label=COALESCE(source_label, 'Quran.com — Tadabbur'), source_url=COALESCE(source_url, 'https://quran.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الانتظام الصغير في العبادة والتأمل أدوم أثرًا من الاندفاع المتقطع.'), source_label=COALESCE(source_label, 'Sunnah.com'), source_url=COALESCE(source_url, 'https://sunnah.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الورد اليومي الصغير يبني عادة روحية مستدامة قابلة للزيادة.'), source_label=COALESCE(source_label, 'Sunnah.com'), source_url=COALESCE(source_url, 'https://sunnah.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'المحاسبة الهادئة تحوّل النية إلى تغيير عملي.'), source_label=COALESCE(source_label, 'Quran.com'), source_url=COALESCE(source_url, 'https://quran.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ اتخاذ القرار والقيادة الاستراتيجية وإدارة عدم اليقين.'), source_label=COALESCE(source_label, 'Harvard Business Review — Decision Making'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/decision-making') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'كتابة القرار ومعاييره تقلل التحيز وتوضح المفاضلة.'), source_label=COALESCE(source_label, 'Harvard Business Review — Decision Making'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/decision-making') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'القرار المبني على بيانات قابلة للفحص يقلل أثر الانطباع الأول.'), source_label=COALESCE(source_label, 'Harvard Business Review — Analytics'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/analytics') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة القرارات السابقة تطور الحكم القيادي وتكشف أنماط الخطأ.'), source_label=COALESCE(source_label, 'Harvard Business Review — Leadership'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/leadership') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
COMMIT;

-- ============================================================
-- FILE: 20261202000000_grant_browser_table_access.sql
-- ============================================================

-- PostgREST requires SQL privileges in addition to RLS policies.
-- These grants expose only the operations already constrained by table RLS.

BEGIN;

GRANT SELECT ON TABLE
  public.categories,
  public.episodes,
  public.hosts,
  public.missions,
  public.podcasts
TO anon, authenticated;

GRANT SELECT ON TABLE public.tips TO authenticated;

GRANT SELECT ON TABLE public.profiles TO authenticated;
GRANT UPDATE (name, avatar, interests, daily_goal_minutes, reminder_time, onboarded, updated_at)
ON TABLE public.profiles TO authenticated;

GRANT SELECT ON TABLE public.notification_settings TO authenticated;
GRANT INSERT, UPDATE ON TABLE public.notification_settings TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.favorites,
  public.episode_favorites
TO authenticated;

GRANT SELECT ON TABLE
  public.listening_history,
  public.user_missions,
  public.user_path_step_progress,
  public.user_stats,
  public.category_progress,
  public.wheel_spins
TO authenticated;

GRANT SELECT ON TABLE public.notifications TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.episode_bookmarks,
  public.episode_notes,
  public.journal_entries
TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.life_wheel_assessments,
  public.leaderboard_opt_outs
TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_path_enrollments TO authenticated;

COMMIT;

-- ============================================================
-- FILE: 20261203000000_expand_catalog_categories.sql
-- ============================================================

BEGIN;

INSERT INTO public.categories (id, name_ar, icon, color)
SELECT gen_random_uuid(), requested.name_ar, requested.icon, requested.color
FROM (
  VALUES
    ('الرياضة', 'Trophy', '#F97316'),
    ('الأطفال والقصص', 'Baby', '#EC4899'),
    ('الكوميديا', 'Laugh', '#F59E0B'),
    ('التاريخ', 'Landmark', '#8B5CF6'),
    ('الفلسفة والفكر', 'Lightbulb', '#6366F1'),
    ('الأخبار والسياسة', 'Newspaper', '#0EA5E9'),
    ('السفر', 'Plane', '#14B8A6')
) AS requested(name_ar, icon, color)
WHERE NOT EXISTS (
  SELECT 1
  FROM public.categories existing
  WHERE btrim(existing.name_ar) = btrim(requested.name_ar)
)
ON CONFLICT DO NOTHING;

DO $$
DECLARE
  missing_names text;
BEGIN
  SELECT string_agg(required.name_ar, ', ')
  INTO missing_names
  FROM (
    VALUES
      ('الرياضة'),
      ('الأطفال والقصص'),
      ('الكوميديا'),
      ('التاريخ'),
      ('الفلسفة والفكر'),
      ('الأخبار والسياسة'),
      ('السفر')
  ) AS required(name_ar)
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.categories existing
    WHERE btrim(existing.name_ar) = btrim(required.name_ar)
  );

  IF missing_names IS NOT NULL THEN
    RAISE EXCEPTION 'Catalog categories could not be created: %', missing_names;
  END IF;
END $$;

COMMIT;

-- ============================================================
-- FILE: 20261205000000_relink_strong_personality_path_episodes.sql
-- ============================================================

BEGIN;

DO $repair$
DECLARE
  v_updated_rows integer;
BEGIN
  -- Keep the two unverified episode matches unlinked rather than assigning the wrong recording.
  IF EXISTS (
    SELECT 1
    FROM (
      VALUES
        ('d4000000-0000-4000-8000-000000000101'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '082c5138-2c63-46ec-ae74-9b660f3fbb88'::uuid),
        ('d4000000-0000-4000-8000-000000000102'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '8200d80a-8713-4a52-b6b0-c8242d53ecf4'::uuid),
        ('d4000000-0000-4000-8000-000000000103'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '5cdf5917-194e-4e25-8e24-c230111432b9'::uuid),
        ('d4000000-0000-4000-8000-000000000105'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '12219b64-99f6-4945-96a3-3022dd4a4f75'::uuid),
        ('d4000000-0000-4000-8000-000000000106'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '26f614b3-2b6e-43b2-8b9e-4381af43a2c7'::uuid),
        ('d4000000-0000-4000-8000-000000000201'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'f2c07ab3-a43f-4acb-ae79-7b8f34ef3951'::uuid),
        ('d4000000-0000-4000-8000-000000000203'::uuid, '9e90a0bf-13d4-4545-89e2-0fac4170e061'::uuid, 'ea45c761-2da0-480b-9d83-b3a7752a73b4'::uuid),
        ('d4000000-0000-4000-8000-000000000204'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, 'a2139390-d1cf-49f2-ac9d-f330393a84d3'::uuid),
        ('d4000000-0000-4000-8000-000000000205'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '28dbc934-e111-4767-98b6-f57ebb5bee47'::uuid),
        ('d4000000-0000-4000-8000-000000000206'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '1e988708-7b22-4573-8f2d-676bb7a421b0'::uuid),
        ('d4000000-0000-4000-8000-000000000207'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '8954d4f3-0953-40af-bb01-e5860f678899'::uuid),
        ('d4000000-0000-4000-8000-000000000208'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, NULL::uuid),
        ('d4000000-0000-4000-8000-000000000301'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '13d61854-5439-4515-b3fb-31b95cd9ef1a'::uuid),
        ('d4000000-0000-4000-8000-000000000303'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, '89fe1ac8-2f05-4dd2-bbe4-4b4f7964f85d'::uuid),
        ('d4000000-0000-4000-8000-000000000304'::uuid, 'd2c7566a-db21-4c21-be73-f7f5455d5614'::uuid, 'e41b3d14-222c-4f74-951a-1a4dc7c9e13a'::uuid),
        ('d4000000-0000-4000-8000-000000000305'::uuid, '7bc4556e-5145-4415-8128-a9800ddf4a03'::uuid, NULL::uuid),
        ('d4000000-0000-4000-8000-000000000306'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '98ecf7a4-4c5e-458e-bfde-13295a3fdbd7'::uuid),
        ('d4000000-0000-4000-8000-000000000307'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '72f46b25-5eed-4007-9247-f72c8c3a28a7'::uuid),
        ('d4000000-0000-4000-8000-000000000402'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'c526a7f9-dd4d-483a-bab3-74f445f54847'::uuid)
    ) AS links(step_id, podcast_id, episode_id)
    WHERE NOT EXISTS (
      SELECT 1
      FROM public.podcasts p
      WHERE p.id = links.podcast_id
    )
    OR (
      links.episode_id IS NOT NULL
      AND NOT EXISTS (
        SELECT 1
        FROM public.episodes e
        WHERE e.id = links.episode_id
          AND e.podcast_id = links.podcast_id
      )
    )
  ) THEN
    RAISE EXCEPTION 'A replacement podcast or episode for the strong-personality path is missing.';
  END IF;

  UPDATE public.learning_path_steps s
  SET source_url = '/podcasts/' || links.podcast_id::text,
      linked_episode_id = COALESCE(links.episode_id, s.linked_episode_id)
  FROM (
    VALUES
      ('d4000000-0000-4000-8000-000000000101'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '082c5138-2c63-46ec-ae74-9b660f3fbb88'::uuid),
      ('d4000000-0000-4000-8000-000000000102'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '8200d80a-8713-4a52-b6b0-c8242d53ecf4'::uuid),
      ('d4000000-0000-4000-8000-000000000103'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '5cdf5917-194e-4e25-8e24-c230111432b9'::uuid),
      ('d4000000-0000-4000-8000-000000000105'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '12219b64-99f6-4945-96a3-3022dd4a4f75'::uuid),
      ('d4000000-0000-4000-8000-000000000106'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '26f614b3-2b6e-43b2-8b9e-4381af43a2c7'::uuid),
      ('d4000000-0000-4000-8000-000000000201'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'f2c07ab3-a43f-4acb-ae79-7b8f34ef3951'::uuid),
      ('d4000000-0000-4000-8000-000000000203'::uuid, '9e90a0bf-13d4-4545-89e2-0fac4170e061'::uuid, 'ea45c761-2da0-480b-9d83-b3a7752a73b4'::uuid),
      ('d4000000-0000-4000-8000-000000000204'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, 'a2139390-d1cf-49f2-ac9d-f330393a84d3'::uuid),
      ('d4000000-0000-4000-8000-000000000205'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '28dbc934-e111-4767-98b6-f57ebb5bee47'::uuid),
      ('d4000000-0000-4000-8000-000000000206'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '1e988708-7b22-4573-8f2d-676bb7a421b0'::uuid),
      ('d4000000-0000-4000-8000-000000000207'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '8954d4f3-0953-40af-bb01-e5860f678899'::uuid),
      ('d4000000-0000-4000-8000-000000000208'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, NULL::uuid),
      ('d4000000-0000-4000-8000-000000000301'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '13d61854-5439-4515-b3fb-31b95cd9ef1a'::uuid),
      ('d4000000-0000-4000-8000-000000000303'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, '89fe1ac8-2f05-4dd2-bbe4-4b4f7964f85d'::uuid),
      ('d4000000-0000-4000-8000-000000000304'::uuid, 'd2c7566a-db21-4c21-be73-f7f5455d5614'::uuid, 'e41b3d14-222c-4f74-951a-1a4dc7c9e13a'::uuid),
      ('d4000000-0000-4000-8000-000000000305'::uuid, '7bc4556e-5145-4415-8128-a9800ddf4a03'::uuid, NULL::uuid),
      ('d4000000-0000-4000-8000-000000000306'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '98ecf7a4-4c5e-458e-bfde-13295a3fdbd7'::uuid),
      ('d4000000-0000-4000-8000-000000000307'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '72f46b25-5eed-4007-9247-f72c8c3a28a7'::uuid),
      ('d4000000-0000-4000-8000-000000000402'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'c526a7f9-dd4d-483a-bab3-74f445f54847'::uuid)
  ) AS links(step_id, podcast_id, episode_id)
  WHERE s.id = links.step_id
    AND s.path_id = 'd4000000-0000-4000-8000-000000000001'::uuid;

  GET DIAGNOSTICS v_updated_rows = ROW_COUNT;
  IF v_updated_rows <> 19 THEN
    RAISE EXCEPTION 'Expected to repair 19 learning-path steps, updated %.', v_updated_rows;
  END IF;
END;
$repair$;

COMMIT;

-- ============================================================
-- FILE: 20261205010000_weekly_xp_and_single_admin.sql
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.current_xp_week_start()
RETURNS timestamptz
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT (
    date_trunc(
      'week',
      (now() AT TIME ZONE 'Africa/Cairo') - interval '5 days'
    ) + interval '5 days'
  ) AT TIME ZONE 'Africa/Cairo';
$$;

REVOKE ALL ON FUNCTION public.current_xp_week_start() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.get_leaderboard(p_timeframe text DEFAULT 'alltime')
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
WITH RECURSIVE
viewer AS (
  SELECT auth.uid() AS uid
),
opt_outs AS (
  SELECT user_id FROM public.leaderboard_opt_outs
),
mission_days AS (
  SELECT
    user_id,
    (completed_at AT TIME ZONE 'UTC')::date AS day
  FROM public.user_missions
  WHERE status = 'completed' AND completed_at IS NOT NULL
  GROUP BY user_id, day
),
ordered_days AS (
  SELECT
    user_id,
    day,
    row_number() OVER (PARTITION BY user_id ORDER BY day DESC) AS rn
  FROM mission_days
),
streak_walk AS (
  SELECT user_id, day, rn, 1::int AS streak
  FROM ordered_days
  WHERE rn = 1 AND day >= ((now() AT TIME ZONE 'UTC')::date - 1)

  UNION ALL

  SELECT o.user_id, o.day, o.rn, s.streak + 1
  FROM streak_walk s
  JOIN ordered_days o
    ON o.user_id = s.user_id
   AND o.rn = s.rn + 1
   AND o.day = s.day - 1
),
streaks AS (
  SELECT user_id, max(streak)::int AS streak
  FROM streak_walk
  GROUP BY user_id
),
mission_stats AS (
  SELECT user_id, count(*)::int AS missions
  FROM public.user_missions
  WHERE status = 'completed'
  GROUP BY user_id
),
weekly_xp AS (
  SELECT l.user_id, greatest(coalesce(sum(l.amount), 0), 0)::int AS xp
  FROM public.xp_ledger l
  WHERE l.created_at >= public.current_xp_week_start()
    AND l.source_type <> 'legacy_balance'
  GROUP BY l.user_id
),
candidates AS (
  SELECT
    p.id AS user_id,
    coalesce(nullif(btrim(p.name), ''), 'مستخدم') AS name,
    p.avatar,
    greatest(coalesce(p.xp, 0), 0)::int AS total_xp,
    coalesce(ms.missions, 0)::int AS missions,
    coalesce(s.streak, 0)::int AS streak,
    coalesce(w.xp, 0)::int AS weekly_xp,
    (o.user_id IS NOT NULL) AS opted_out,
    (p.id = (SELECT uid FROM viewer)) AS is_me
  FROM public.profiles p
  LEFT JOIN mission_stats ms ON ms.user_id = p.id
  LEFT JOIN streaks s ON s.user_id = p.id
  LEFT JOIN weekly_xp w ON w.user_id = p.id
  LEFT JOIN opt_outs o ON o.user_id = p.id
),
eligible AS (
  SELECT *
  FROM candidates
  WHERE is_me
     OR (
       NOT opted_out
       AND CASE
         WHEN p_timeframe = 'weekly' THEN weekly_xp > 0
         ELSE total_xp > 0 OR missions > 0 OR weekly_xp > 0
       END
     )
),
ranked AS (
  SELECT
    *,
    CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END AS score,
    row_number() OVER (
      ORDER BY
        CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END DESC,
        total_xp DESC,
        missions DESC,
        streak DESC,
        name ASC
    )::int AS rank
  FROM eligible
)
SELECT jsonb_build_object(
  'timeframe', CASE WHEN p_timeframe = 'weekly' THEN 'weekly' ELSE 'alltime' END,
  'participants', (SELECT count(*) FROM ranked),
  'entries', coalesce((
    SELECT jsonb_agg(
      jsonb_build_object(
        'user_id', user_id,
        'name', name,
        'avatar', avatar,
        'total_xp', total_xp,
        'score', score,
        'missions', missions,
        'streak', streak,
        'rank', rank,
        'is_me', is_me
      )
      ORDER BY rank
    )
    FROM ranked
    WHERE rank <= 50 OR is_me
  ), '[]'::jsonb),
  'me', (
    SELECT jsonb_build_object(
      'user_id', user_id,
      'name', name,
      'avatar', avatar,
      'total_xp', total_xp,
      'score', score,
      'missions', missions,
      'streak', streak,
      'rank', rank,
      'is_me', true
    )
    FROM ranked
    WHERE is_me
  )
);
$fn$;

REVOKE ALL ON FUNCTION public.get_leaderboard(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text)
  TO authenticated, service_role, supabase_read_only_user;

INSERT INTO public.admin_emails (email, label, active)
VALUES ('mohammedibrahim12@gmail.com', 'مدير الموقع', true)
ON CONFLICT (email) DO UPDATE
SET label = EXCLUDED.label, active = true;

UPDATE public.admin_emails
SET active = (email = 'mohammedibrahim12@gmail.com')
WHERE active IS DISTINCT FROM (email = 'mohammedibrahim12@gmail.com');

CREATE OR REPLACE FUNCTION public.admin_set_admin_email(
  p_email text,
  p_active boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_email text := lower(btrim(coalesce(p_email, '')));
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  IF v_email <> 'mohammedibrahim12@gmail.com'
    OR p_active IS DISTINCT FROM true
  THEN
    RAISE EXCEPTION 'صلاحية الأدمن محصورة بالحساب الرئيسي';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'email', v_email,
    'active', true
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_admin_email(text, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_admin_email(text, boolean)
  TO authenticated, service_role;

COMMIT;
