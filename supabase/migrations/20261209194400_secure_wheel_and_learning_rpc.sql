drop function if exists public.spin_daily_wheel(text, integer);

create or replace function public.spin_daily_wheel()
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_day date;
  v_roll double precision;
  v_segment_index integer;
  v_type text;
  v_amount integer;
  v_detail text := '';
  v_mission_id uuid;
  v_spin public.wheel_spins;
  v_existing jsonb;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtext('daily-wheel:' || v_user::text));
  v_day := public.user_local_date(v_user);

  select to_jsonb(w) into v_existing
  from public.wheel_spins w
  where w.user_id = v_user and w.spin_date = v_day
  limit 1;
  if v_existing is not null then
    return jsonb_build_object('success', false, 'reason', 'already_spun', 'spin', v_existing);
  end if;

  v_roll := random() * 110;
  with options(segment_index, reward_type, reward_amount, weight) as (
    values
      (0, 'xp', 50, 20),
      (1, 'tip', 0, 18),
      (2, 'xp', 100, 14),
      (3, 'mission', 0, 16),
      (4, 'xp', 25, 20),
      (5, 'streak_shield', 0, 8),
      (6, 'xp', 75, 8),
      (7, 'xp', 200, 6)
  ),
  weighted as (
    select
      segment_index,
      reward_type,
      reward_amount,
      sum(weight) over (order by segment_index) as cumulative_weight
    from options
  )
  select segment_index, reward_type, reward_amount
  into v_segment_index, v_type, v_amount
  from weighted
  where cumulative_weight > v_roll
  order by segment_index
  limit 1;

  if v_type = 'tip' then
    select t.text_ar || case when nullif(btrim(t.author_or_source), '') is null then '' else ' — ' || t.author_or_source end
    into v_detail
    from public.tips t
    order by random()
    limit 1;
    v_detail := coalesce(v_detail, '');
  elsif v_type = 'mission' then
    select m.id, m.title into v_mission_id, v_detail
    from public.missions m
    where m.type = 'daily'
      and not exists (
        select 1 from public.user_missions um
        where um.user_id = v_user and um.assigned_date = v_day and um.mission_id = m.id
      )
    order by random()
    limit 1;

    if v_mission_id is not null then
      insert into public.user_missions (user_id, mission_id, status, assigned_date)
      values (v_user, v_mission_id, 'pending', v_day)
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

  return jsonb_build_object(
    'success', true,
    'segment_index', v_segment_index,
    'spin', to_jsonb(v_spin)
  );
end;
$fn$;

revoke all on function public.spin_daily_wheel() from public, anon;
grant execute on function public.spin_daily_wheel() to authenticated;

create or replace function public.complete_learning_step(p_step_id uuid, p_completed boolean)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_step public.learning_path_steps;
  v_enrollment_id uuid;
  v_rows integer := 0;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select * into v_step
  from public.learning_path_steps
  where id = p_step_id;
  if not found then
    raise exception 'الخطوة غير موجودة' using errcode = 'P0002';
  end if;

  select e.id into v_enrollment_id
  from public.user_path_enrollments e
  where e.user_id = v_user and e.path_id = v_step.path_id
  for update;
  if not found then
    raise exception 'يجب التسجيل في المسار أولاً' using errcode = '42501';
  end if;

  if coalesce(p_completed, false) then
    if exists (
      select 1
      from public.learning_path_steps previous_step
      where previous_step.path_id = v_step.path_id
        and previous_step.step_order < v_step.step_order
        and not exists (
          select 1
          from public.user_path_step_progress progress
          where progress.user_id = v_user and progress.step_id = previous_step.id
        )
    ) then
      raise exception 'أكمل الخطوات السابقة أولاً' using errcode = '23514';
    end if;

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
    if exists (
      select 1
      from public.learning_path_steps next_step
      join public.user_path_step_progress progress
        on progress.step_id = next_step.id and progress.user_id = v_user
      where next_step.path_id = v_step.path_id
        and next_step.step_order > v_step.step_order
    ) then
      raise exception 'لا يمكن إلغاء خطوة بعد إكمال خطوات تالية' using errcode = '23514';
    end if;

    delete from public.user_path_step_progress
    where user_id = v_user and step_id = p_step_id;
  end if;

  return jsonb_build_object('success', true, 'completed', coalesce(p_completed, false));
end;
$fn$;

revoke all on function public.complete_learning_step(uuid, boolean) from public, anon;
grant execute on function public.complete_learning_step(uuid, boolean) to authenticated;
