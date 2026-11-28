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
