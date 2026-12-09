-- Catalog completeness fixes (2026-12-05)
-- ============================================================================
-- 1) Restore the real presenter of «في الحضارة» (محمد السعدني) so he appears
--    on /hosts instead of being hidden behind the الدحيح publisher profile.
-- 2) Fix the الدحيح host bio, which carried the English bio of another show.
-- 3) Disambiguate real shows whose titles collided, so the catalogue's
--    duplicate filter no longer hides hundreds of reachable episodes.
-- 4) Backfill host names on shows that only had a host_id.
-- 5) Repair the 12 «لسن» episodes that had no artwork.
-- 6) Fill the empty bio of the «إدمان إيجابي» presenter (no photo is invented).
--
-- The live rows were already patched through the REST API where the service
-- role has write access (podcasts). The statements below are idempotent and
-- cover the tables only reachable by SQL (hosts, episodes), plus the optional
-- cleanup of empty duplicate shells at the very end.
-- ============================================================================

begin;

-- 1) Presenter attribution ---------------------------------------------------
update public.podcasts
set host_id = 'd3000000-0000-4000-8000-000000000001'::uuid,
    host_name = 'محمد السعدني',
    host_bio = 'محمد السعدني يقدّم «في الحضارة»: رحلة عبر أسرار الماضي وكواليس التاريخ الغامضة، بأسلوب يجمع السخرية والتحليل.',
    category_id = 'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
    type = 'cultural'
where id = 'c054bad2-4add-4b1f-af64-6e5da7025c76'::uuid;

-- 2) الدحيح host bio ---------------------------------------------------------
update public.hosts
set bio_ar = 'الدحيح — محتوى وثائقي وثقافي يقدّم قصصًا وأفكارًا من التاريخ والعلوم والمجتمع بأسلوب سردي مبسّط.'
where slug = 'el-daheeh'
  and (
    bio_ar is null
    or btrim(bio_ar) = ''
    or bio_ar ilike '%The Story Behind%'
  );

-- 3) Disambiguate colliding titles ------------------------------------------
-- These are separate feeds of the same programme (zero shared audio URLs).
-- Renaming keeps every episode reachable instead of dropping one of them.
update public.podcasts
set title = 'الطريق إلى النجاح — السلسلة الأولى'
where id = '445e4b76-66a4-43b6-b019-37c491eeb327'::uuid
  and title = 'الطريق إلى النجاح - د. إبراهيم الفقي';

update public.podcasts
set title = 'بودكاست يصير خير — الحلقة 84'
where id = '44a82897-157b-4d49-91c0-e0ed0be685d8'::uuid
  and title = 'بودكاست يصير خير';

update public.podcasts
set title = 'على بياض — الموسم الجديد'
where id = '386b344e-6f25-416d-85a9-9a168c63dc70'::uuid
  and title = 'على بياض';

update public.podcasts
set title = 'محطات مع منى العواني'
where id = '6b1a913c-037a-45e6-bf4c-ffbb70d6f19a'::uuid
  and title = 'محطات';

-- 4) Backfill host names on shows that only had a host_id -------------------
update public.podcasts p
set host_name = h.name_ar
from public.hosts h
where p.host_id = h.id
  and coalesce(btrim(p.host_name), '') = '';

-- 5) «لسن» episode artwork --------------------------------------------------
-- The show cover is a real, reachable image, so it is an honest fallback for
-- the 12 episodes that were imported without their own artwork.
update public.episodes e
set image_url = 'https://d3t3ozftmdmh3i.cloudfront.net/production/podcast_uploaded_nologo/690565/690565-1582864423938-efc797c4dfc22.jpg'
from public.podcasts p
where e.podcast_id = p.id
  and p.id = 'e9eda82d-8d29-5399-bdb2-294066ca2613'::uuid
  and (e.image_url is null or btrim(e.image_url) = '');

-- 6) «إدمان إيجابي» presenter bio -------------------------------------------
-- Only text that is already published on the show page; the missing photo is
-- left empty rather than filled with a podcast logo.
update public.hosts
set bio_ar = 'عبدالرزاق الحاج سعيد يقدّم «إدمان إيجابي»: محتوى عن العقل الباطن والتأمّل والتغيير الشخصي.'
where id = 'f871edd8-dbb1-4332-a686-8a014067020f'::uuid
  and coalesce(btrim(bio_ar), '') = '';

-- 7) Optional cleanup: empty duplicate shells --------------------------------
-- Each row below has zero episodes and a duplicate title, so the catalogue
-- already hides it. Deleting only keeps the table honest; uncomment after
-- approval before running.
--
-- delete from public.podcasts p
-- where p.id in (
--     'aa0b66d9-9419-4f38-b6e8-c1ab8adcd619'::uuid, -- إدمان إيجابي
--     '7ea3c503-1722-4a4b-bcf4-d26d6b3247e3'::uuid, -- الطريق إلى النجاح
--     '8f24f77d-e594-469b-a4bd-3978bce02b30'::uuid, -- نجاة
--     'f3d77039-43fb-4dea-b54a-58803f0455aa'::uuid, -- DUPAMICAFFEINE
--     'ee4ad6ed-8f31-4841-894f-184191cae20a'::uuid  -- مصطفى محمود
--   )
--   and not exists (select 1 from public.episodes e where e.podcast_id = p.id);

commit;
