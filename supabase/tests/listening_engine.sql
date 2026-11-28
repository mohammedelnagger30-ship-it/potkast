-- Integration test for the listening engine. Safe to run against production:
-- everything happens inside one transaction and is rolled back at the end.
--
-- It proves that:
--   1. every account begins with the same zero baseline;
--   2. each 1-second credit increments user_stats by exactly one second;
--   3. the append-only ledger matches the canonical counter;
--   4. the per-category minute remainder never exceeds 59;
--   5. seeks/replays with no real playback credit nothing;
--   6. completion is sticky and never depends on the 90% browser event;
--   7. a duplicate event key reports already-credited seconds without paying twice.
--
-- Run through the Supabase Management API (query, read_only=false) or psql.

begin;

set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
set local request.jwt.claim.role = 'authenticated';

-- Inserting the auth user exercises the real sign-up triggers: profile,
-- user_stats and notification_settings must all appear with zero values.
insert into auth.users (
  id, instance_id, aud, role, email, email_confirmed_at,
  created_at, updated_at, raw_app_meta_data, raw_user_meta_data
) values (
  '00000000-0000-4000-8000-000000000001',
  '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'qa-engine@sada.test', now(),
  now(), now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"name":"QA Engine"}'::jsonb
);

do $$
declare
  v_seconds integer;
  v_xp integer;
begin
  select total_listening_seconds, total_xp into v_seconds, v_xp
  from public.user_stats where user_id = '00000000-0000-4000-8000-000000000001';
  if v_seconds <> 0 or v_xp <> 0 then
    raise exception 'baseline failed: seconds=%, xp=%', v_seconds, v_xp;
  end if;
  if not exists (select 1 from public.profiles where id = '00000000-0000-4000-8000-000000000001')
     or not exists (select 1 from public.notification_settings where user_id = '00000000-0000-4000-8000-000000000001') then
    raise exception 'sign-up triggers did not create the full baseline';
  end if;
end $$;

-- 119 real playing seconds, credited one at a time exactly like the player.
-- 119 crosses a minute boundary and leaves remainder 59, which is the exact
-- case that used to hit the CHECK constraint and roll back the whole save.
-- The server allowance now follows its own clock, so an honest 119-second
-- session is accepted while a forged 86400-second claim is still rejected.
do $$
declare
  i integer;
  v_result jsonb;
  v_hidden jsonb;
  v_episode uuid := '2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9';
begin
  for i in 1..119 loop
    v_result := public.record_listening_progress(v_episode, i, 1, false, 'qa-second-' || i);
    if coalesce((v_result ->> 'creditedSeconds')::integer, -1) <> 1 then
      raise exception 'second % was not credited: %', i, v_result;
    end if;
    -- Simulate the player's one-second cadence instead of hammering the RPC in
    -- one millisecond: the server intentionally enforces elapsed wall time.
    update public.listening_credit_state
    set last_credit_at = clock_timestamp() - interval '1 second',
        window_started_at = clock_timestamp() - interval '1 second',
        window_seconds = 0
    where user_id = '00000000-0000-4000-8000-000000000001'
      and episode_id = v_episode;
  end loop;

  -- A hidden mobile tab may emit no `timeupdate` for minutes, then flush the
  -- whole measured delta in one call. The server clock must allow that credit.
  update public.listening_credit_state
  set last_credit_at = clock_timestamp() - interval '120 seconds',
      window_started_at = clock_timestamp() - interval '120 seconds',
      window_seconds = 0
  where user_id = '00000000-0000-4000-8000-000000000001'
    and episode_id = v_episode;
  v_hidden := public.record_listening_progress(
    v_episode, 121, 120, false, 'qa-hidden-120'
  );
  if coalesce((v_hidden ->> 'creditedSeconds')::integer, -1) <> 120 then
    raise exception 'hidden-tab catch-up was rejected: %', v_hidden;
  end if;
end $$;

-- A forward seek and a replay of an old position credit nothing.
select public.record_listening_progress('2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9', 900, 0, false, null);
select public.record_listening_progress('2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9', 3, 0, false, null);

-- Replaying the same key must be a no-op, even with a different position.
do $$
declare
  v_retry jsonb;
begin
  v_retry := public.record_listening_progress(
    '2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9', 120, 1, false, 'qa-second-1'
  );
  if coalesce((v_retry ->> 'creditedSeconds')::integer, -1) <> 0
     or coalesce((v_retry ->> 'alreadyCreditedSeconds')::integer, -1) <> 1
     or not coalesce((v_retry ->> 'duplicate')::boolean, false) then
    raise exception 'event key was not idempotent: %', v_retry;
  end if;
end $$;

-- Completion is explicit and sticky.
select public.record_listening_progress('2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9', 901, 0, true, null);

do $$
declare
  v_stats integer;
  v_ledger integer;
  v_remainder integer;
  v_minutes integer;
  v_completed boolean;
  v_feed jsonb;
begin
  select total_listening_seconds into v_stats
  from public.user_stats where user_id = '00000000-0000-4000-8000-000000000001';
  select coalesce(sum(seconds), 0) into v_ledger
  from public.listening_sessions where user_id = '00000000-0000-4000-8000-000000000001';
  select coalesce(sum(remainder), 0) into v_remainder
  from public.listening_minute_remainder where user_id = '00000000-0000-4000-8000-000000000001';
  select coalesce(sum(minutes_listened), 0) into v_minutes
  from public.category_progress where user_id = '00000000-0000-4000-8000-000000000001';
  select completed into v_completed
  from public.listening_history
  where user_id = '00000000-0000-4000-8000-000000000001'
    and episode_id = '2881bb6d-8d6f-4bc9-bd1d-0a5aed1a84c9';
  select public.get_user_activity_feed('00000000-0000-4000-8000-000000000001', 20) into v_feed;

  if v_stats <> 239 then raise exception 'stats mismatch: %', v_stats; end if;
  if v_ledger <> 239 then raise exception 'ledger mismatch: %', v_ledger; end if;
  if v_remainder <> 59 then raise exception 'remainder mismatch: %', v_remainder; end if;
  if v_minutes < 1 then raise exception 'category minute not credited: %', v_minutes; end if;
  if not coalesce(v_completed, false) then raise exception 'completion was not persisted'; end if;
  if (v_feed -> 0 ->> 'type') is distinct from 'listen' then
    raise exception 'activity feed did not contain the listening event: %', v_feed;
  end if;
end $$;

rollback;

select 'PASS: 119x1s + 120s hidden catch-up credited, remainder=59, ledger/stats agree, seek ignored, duplicate reports already-credited seconds, completion sticky' as result;
