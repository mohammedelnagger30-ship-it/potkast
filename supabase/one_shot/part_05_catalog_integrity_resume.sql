-- Resume after the catalog-integrity migration failed on a pooled SQL Editor connection.
-- Run only when resuming from the first migration listed below.
-- Files in order:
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
