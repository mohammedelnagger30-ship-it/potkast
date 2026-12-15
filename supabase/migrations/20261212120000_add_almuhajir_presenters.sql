-- Add verified YouTube-only presenters: "The Immigrant / المهاجر" and
-- "الشيخ عبدالحميد المهاجر".
--
-- Verified 2026-12-12:
-- - The Immigrant: https://www.youtube.com/@helfeki76 (309K subscribers shown
--   on channel page at verification time; Egyptian creator based in Canada for
--   more than 17 years; public social links: Instagram/TikTok/Facebook plus an
--   English sister channel @LifeQuest-v8j). No stable unsigned MP3/RSS feed
--   found, so no podcast/episode rows are inserted.
-- - Abdulhamid Al-Muhajir: https://www.youtube.com/@Al-muhajir (official
--   channel; 94.8K subscribers shown at verification time) and official site
--   https://al-muhajir.com. Archive of majalis/lectures described by channel as
--   1404–1437 AH. No stable unsigned MP3/RSS feed found, so no podcast/episode
--   rows are inserted.
--
-- Both catalogues are rendered client-side as verified YouTube videos (never
-- counted as Sada audio episodes/listening time).

insert into public.hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  followers_source_url,
  followers_source_label,
  social_links,
  created_at
)
values (
  '6d2a6f84-8d4b-4a3d-9d3f-2c3a9c1b7e10'::uuid,
  'المهاجر',
  'the-immigrant',
  'https://yt3.googleusercontent.com/Ure6SRXu6J9rAbn-gCSufN9sCt0VcN-RLaz8flt0B5U_4nI0loa-_gEoFincCmifOARpIMg=s900-c-k-c0x00ffffff-no-rj',
  'https://yt3.googleusercontent.com/Ure6SRXu6J9rAbn-gCSufN9sCt0VcN-RLaz8flt0B5U_4nI0loa-_gEoFincCmifOARpIMg=s900-c-k-c0x00ffffff-no-rj',
  '',
  'تطوير الذات والهجرة والعمل',
  'قناة "The Immigrant / المهاجر" يقدّمها مصري عربي هاجر إلى كندا قبل أكثر من 17 سنة، ويناقش فيها تحديات الحياة اليومية والهجرة والعمل والسفر وتطوير الذات من واقع تجربته وخبرته. محتواه منشور علناً على يوتيوب؛ ولا توجد ملفات صوت ثابتة منشورة باسم القناة يمكن تشغيلها هنا، لذلك لا تُضاف كحلقات صوت في صدى. تنبيه من القناة نفسها: أي جهة تدّعي أنها صفحته وتطلب مقابلًا ماديًا هي جهة محتالة.',
  'كندا',
  (select id from public.categories where name_ar = 'الشخصية القوية' order by created_at limit 1),
  true,
  309000,
  'https://www.youtube.com/@helfeki76',
  'قناته الرسمية على يوتيوب',
  '{"youtube":"https://www.youtube.com/@helfeki76","instagram":"https://www.instagram.com/helfeki76/","tiktok":"https://www.tiktok.com/@helfeki.76","facebook":"https://www.facebook.com/profile.php?id=61595214854841"}'::jsonb,
  '2026-12-12T00:00:00.000Z'::timestamptz
)
on conflict (slug) do update set
  name_ar = excluded.name_ar,
  photo_url = excluded.photo_url,
  cover_url = excluded.cover_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id,
  is_verified = true,
  followers_count = excluded.followers_count,
  followers_source_url = excluded.followers_source_url,
  followers_source_label = excluded.followers_source_label,
  social_links = excluded.social_links;

insert into public.hosts (
  id,
  name_ar,
  slug,
  photo_url,
  cover_url,
  title_ar,
  specialty_ar,
  bio_ar,
  country,
  category_id,
  is_verified,
  followers_count,
  followers_source_url,
  followers_source_label,
  social_links,
  created_at
)
values (
  'd0b8d9f5-3f7e-4f1a-8a6a-1f2e4d8c9b21'::uuid,
  'عبدالحميد المهاجر',
  'abdulhamid-almuhajir',
  'https://yt3.googleusercontent.com/9Mliu4nbcsuhJAOCnuzOaJEn439d2gBIitakb_yf1N_icS8AEQAhyarEYYrx1ktpsF5TrS1SWm4=s900-c-k-c0x00ffffff-no-rj',
  'https://yt3.googleusercontent.com/9Mliu4nbcsuhJAOCnuzOaJEn439d2gBIitakb_yf1N_icS8AEQAhyarEYYrx1ktpsF5TrS1SWm4=s900-c-k-c0x00ffffff-no-rj',
  'الشيخ',
  'فقه ومحاضرات حسينية وسيرة أهل البيت',
  'العلامة الفقيه الشيخ عبدالحميد المهاجر، خطيب حسيني من كربلاء المقدسة. يقدّم محاضرات ودروساً في الفقه واللغة والتفسير والآداب، ومؤلفات في سيرة أهل البيت عليهم السلام، مع أرشيف مجالس ومحاضرات يمتد من 1404 إلى 1437 هـ. محتواه المرئي منشور علناً على قناته الرسمية وموقعه؛ لا توجد ملفات صوت ثابتة منشورة يمكن تشغيلها هنا، لذلك لا تُضاف كحلقات صوت في صدى.',
  'العراق',
  (select id from public.categories where name_ar = 'روحاني / ديني' order by created_at limit 1),
  true,
  94800,
  'https://www.youtube.com/@Al-muhajir',
  'قناته الرسمية على يوتيوب',
  '{"youtube":"https://www.youtube.com/@Al-muhajir","website":"https://al-muhajir.com","facebook":"https://www.facebook.com/sheikhalmuhajir","twitter":"https://twitter.com/almuhajir"}'::jsonb,
  '2026-12-12T00:00:00.000Z'::timestamptz
)
on conflict (slug) do update set
  name_ar = excluded.name_ar,
  photo_url = excluded.photo_url,
  cover_url = excluded.cover_url,
  title_ar = excluded.title_ar,
  specialty_ar = excluded.specialty_ar,
  bio_ar = excluded.bio_ar,
  country = excluded.country,
  category_id = excluded.category_id,
  is_verified = true,
  followers_count = excluded.followers_count,
  followers_source_url = excluded.followers_source_url,
  followers_source_label = excluded.followers_source_label,
  social_links = excluded.social_links;

-- Keep landing/hosts counts aligned with curated video-only presenters.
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
      ('hesham-esmat'),
      ('the-immigrant'),
      ('abdulhamid-almuhajir')
  ), all_slugs as (
    select slug from catalog_slugs
    union
    select slug from curated
  )
  select count(*)::integer from all_slugs;
$function$;

grant execute on function public.visible_host_count() to anon, authenticated;
