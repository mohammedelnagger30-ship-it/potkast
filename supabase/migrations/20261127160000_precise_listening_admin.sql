-- Precise listening accounting for the admin panel.
--
-- Why this migration exists:
--   The old mobile build credited `user_stats.total_listening_seconds` with the
--   ABSOLUTE playback position on every 5-second autosave. That inflated the
--   admin cell to "3 days" for a user who actually listened about an hour.
--   The authoritative value is the append-only `listening_sessions` ledger
--   introduced in 20261127140000_fix_listening_accounting.sql.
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

-- The SECURITY DEFINER function is owned by the table owner, so it keeps full
-- access even after the column-level revoke above.
revoke all on function public.record_listening_progress(uuid, integer, integer, boolean) from public, anon;
grant execute on function public.record_listening_progress(uuid, integer, integer, boolean) to authenticated, service_role;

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
