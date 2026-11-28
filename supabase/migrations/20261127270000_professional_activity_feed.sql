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
