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
