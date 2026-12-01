-- Professional mission system:
--   1. Accepting a weekly/challenge mission starts it immediately.
--   2. Starting a mission is server-validated (level and deadline).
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
-- 2) Accept and start a weekly/challenge mission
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
-- 4) Start a previously accepted mission (server validates level and deadline)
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
  v_type text;
  v_interval interval;
begin
  if v_user is null then raise exception 'Not authenticated' using errcode = '42501'; end if;

  select * into v_row from public.user_missions where id = p_user_mission_id and user_id = v_user;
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
