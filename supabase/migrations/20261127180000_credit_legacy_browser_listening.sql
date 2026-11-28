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
