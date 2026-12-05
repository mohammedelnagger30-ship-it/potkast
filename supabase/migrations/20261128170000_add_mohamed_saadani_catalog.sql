-- Mohamed Saadani / في الحضارة catalog addition and correction.
-- Adds the real presenter, reassigns his podcast to him, repairs the
-- escaped audio links, and adds three multi-stage learning paths built
-- only from verified episodes of the official RSS feed.
-- Safe to re-run: fixed UUIDs + ON CONFLICT DO UPDATE everywhere.

begin;

alter table learning_paths
  add column if not exists evidence_summary text;

alter table learning_path_steps
  add column if not exists stage integer not null default 1,
  add column if not exists evidence_text text,
  add column if not exists source_label text,
  add column if not exists source_url text;

-- 1) Presenter -------------------------------------------------------------
insert into public.hosts
  (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar,
   country, category_id, is_verified, followers_count, social_links)
values (
  'd3000000-0000-4000-8000-000000000001'::uuid,
  'محمد السعدني',
  'mohamed-saadani',
  'https://unavatar.io/x/MSaadanie',
  'https://image.simplecastcdn.com/images/333dd04a-10e0-4cdf-bfa7-42d6fee8d4ed/0f2b87a1-9212-4585-be86-a3ffd83ba071/3000x3000/1.jpg?aid=rss_feed',
  'صانع محتوى ومقدم برنامج',
  'تاريخ وثقافة',
  'محمد السعدني صانع محتوى وباحث في التاريخ والثقافة، يقدّم برنامج «في الحضارة» الذي يبسّط الأحداث والقضايا الإنسانية بأسلوب ساخر.',
  'مصر',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  true,
  0,
  '{"twitter":"https://x.com/MSaadanie","facebook":"https://www.facebook.com/elsa3dani","website":"https://draft-01-gdm.simplecast.com"}'::jsonb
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
  is_verified = excluded.is_verified,
  social_links = excluded.social_links;

-- The show was previously grouped under الدحيح only because both use the
-- same publisher. Remove it from that bio so the two profiles stay truthful.
update public.hosts
set bio_ar = replace(replace(bio_ar,
  '4 بودكاست وسلسلة بإجمالي 593 حلقة', '3 بودكاست وسلسلة بإجمالي 442 حلقة'),
  '«El Daheeh - الدحيح»، «Fe El Hadara - في الحضارة»، «Banknote Talks»',
  '«El Daheeh - الدحيح»، «Banknote Talks»')
where slug = 'el-daheeh';

-- 2) Podcast ---------------------------------------------------------------
update public.podcasts
set host_id = 'd3000000-0000-4000-8000-000000000001'::uuid,
    host_name = 'محمد السعدني',
    host_bio = 'محمد السعدني يقدّم «في الحضارة»: رحلة عبر أسرار الماضي وكواليس التاريخ الغامضة، بأسلوب يجمع السخرية والتحليل.',
    category_id = 'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
    type = 'cultural',
    cover_url = 'https://image.simplecastcdn.com/images/333dd04a-10e0-4cdf-bfa7-42d6fee8d4ed/0f2b87a1-9212-4585-be86-a3ffd83ba071/3000x3000/1.jpg?aid=rss_feed'
where id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid;

-- 3) Repair audio links ----------------------------------------------------
-- The seeded rows kept the XML entity &amp; inside the query string, which
-- makes the MP3 URL invalid. Unescape it in place; idempotent by construction.
update public.episodes
set audio_url = replace(replace(replace(audio_url, '&amp;', '&'), '&amp;', '&'), '&amp;', '&')
where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid
  and audio_url like '%&amp;%';

-- 4) Learning paths (courses) from verified episodes -----------------------
insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000011'::uuid,
  'التاريخ والروايات في في الحضارة',
  'رحلة في ثلاث مراحل من الفتنة الكبرى إلى السيرة الهلالية: كيف نقرأ الحدث التاريخي، ونفرّق بين الرواية والسياق، ونفهم لماذا تعيد كل حضارة حكايتها.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'beginner',
  '🏛️',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000101'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  1, 1,
  'الفتنة الكبرى',
  'استمع إلى الحلقة التي تناولت أخطر حقبة في التاريخ الإسلامي، وسجّل الفرق بين الحدث والرواية المتداولة.',
  'podcast',
  'd972a6d6-2ec2-4bfe-8f5d-73a5dde8fa3f'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» تناولت الفتنة الكبرى.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000102'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  2, 1,
  'كربلاء في الذاكرة',
  'حلقة عن الحسين في كربلاء: كيف تتحوّل الواقعة إلى ذاكرة جمعية عبر الأجيال؟',
  'podcast',
  '4274dd07-70b9-4ed3-90de-35f6ad154efe'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» تناولت كربلاء والفتنة الثانية.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000103'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  3, 1,
  'اكتب سؤالك',
  'اكتب سؤالاً واحداً تريد الإجابة عنه قبل الاستماع للمرحلة التالية، ثم قارنه بما سمعته.',
  'tip',
  null,
  null,
  'السؤال المسبق يحوّل الاستماع من تلقّي إلى قراءة ناقدة.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000104'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  4, 2,
  'ثورة عبدالله بن الزبير',
  'استمع إلى الحلقة الثانية في سلسلة الفتنة: كيف تختلف الرواية حين يتغيّر الراوي؟',
  'podcast',
  'f74b2ceb-cd73-477e-b555-6d4c49a953d0'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» تناولت ثورة عبدالله بن الزبير.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000105'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  5, 2,
  'المتنبي والادّعاء',
  'حلقة عن هل ادّعى المتنبي النبوة: كيف تُبنى الأسطورة حول شخصية تاريخية؟',
  'podcast',
  '8078726d-be11-4816-a15f-e6568d90401d'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» تناولت المتنبي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000106'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  6, 2,
  'قارن روايتين',
  'اختر حدثاً من الحلقتين السابقتين، واكتب روايتين مختلفتين له في خمسة أسطر لكل منهما.',
  'tip',
  null,
  null,
  'لا تحكم قبل أن تفهم لماذا يروي كل طرف قصته بطريقة مختلفة.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000107'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  7, 3,
  'السيرة الهلالية',
  'حلقة عن أسطورة أكبر من التاريخ: كيف تتدفق الحكاية بين الرواية الشفوية والتدوين؟',
  'podcast',
  '62c612e5-b718-4847-a046-77ddac37bd9d'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» تناولت السيرة الهلالية.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000108'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  8, 3,
  'الست والسلطانة',
  'حلقة عن اختيار مصر بين الست والسلطانة: ما الذي تكشفه الألقاب عن السلطة؟',
  'podcast',
  '9fbf3236-eb2a-4f2f-b7f8-303bdce83750'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» تناولت لقبَي الست والسلطانة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000109'::uuid,
  'd3000000-0000-4000-8000-000000000011'::uuid,
  9, 3,
  'خلاصة المسار',
  'اكتب فقرة واحدة: ما الذي تعلّمته عن صناعة الرواية التاريخية؟',
  'reflection',
  null,
  null,
  'التاريخ لا يُقرأ مرة واحدة؛ يُقرأ بأسئلة جديدة كل جيل.',
  25,
  'خطوة تأملية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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


insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000012'::uuid,
  'الفلسفة والأدب في في الحضارة',
  'من نجيب محفوظ وميكافيلي إلى دوستويفسكي وبيسوا: مسار يقرأ الأفكار كما تقرأ الحلقات، ويتدرّب على تحويل الفلسفة إلى سؤال يومي.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'intermediate',
  '📚',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000201'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  1, 1,
  'فلسفة نجيب محفوظ',
  'استمع إلى الحلقة واكتب فكرة واحدة تغيّرت لك بعدها عن الحارة أو المدينة.',
  'podcast',
  'f91912ad-81f9-42a4-9fea-4d33e75cf07d'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن فلسفة نجيب محفوظ.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000202'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  2, 1,
  'ميكافيلي ذو الوجهين',
  'حلقة عن ميكافيلي: هل يُقرأ كنصيحة للحاكم أم كتشريح للسلطة؟',
  'podcast',
  '422da298-50c4-40a3-b3ae-a8e4203031d4'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن ميكافيلي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000203'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  3, 1,
  'عرّف موقفك',
  'اكتب في ثلاثة أسطر: هل تقرأ الفلسفة للتطبيق أم للفهم؟ ولماذا؟',
  'tip',
  null,
  null,
  'الموقف من الفكرة يسبق الحكم عليها.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000204'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  4, 2,
  'نيتشه والإنسان الأعلى',
  'استمع إلى الحلقة وحدّد الفكرة التي بدت لك الأكثر إزعاجاً، لا الأكثر جمالاً.',
  'podcast',
  '1d955ae1-c980-494b-886c-60466f3899a0'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن نيتشه.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000205'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  5, 2,
  'دوستويفسكي',
  'حلقة عن العارف بالله: كيف يصبح الأدب سؤالاً أخلاقياً لا وعظاً مباشراً؟',
  'podcast',
  '102402c6-9119-488a-b805-f53ac01cf918'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن دوستويفسكي.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000206'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  6, 2,
  'سؤال أخلاقي',
  'اكتب سؤالاً أخلاقياً واحداً أثارته الحلقات، واربطه بموقف حقيقي في يومك.',
  'tip',
  null,
  null,
  'الفكرة لا تُختبر حتى تُقال في موقف واقعي.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000207'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  7, 3,
  'كونديرا والهزيمة',
  'حلقة عن التعامل مع الهزيمة: كيف نقرأ الخفة والثقل في النص الأدبي؟',
  'podcast',
  '6ad33a72-6998-4a78-b96b-958e858d332c'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن ميلان كونديرا.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000208'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  8, 3,
  'بيسوا: سبعون شخصية',
  'حلقة عن شخص واحد بسبعين شخصية: ما الذي تقوله عن هوية الكاتب والقارئ؟',
  'podcast',
  'c4e13773-a3cf-4085-aad1-36544f35daf1'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن فرناندو بيسوا.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000209'::uuid,
  'd3000000-0000-4000-8000-000000000012'::uuid,
  9, 3,
  'مكبث والقدر',
  'حلقة أخيرة عن النبوءات الثلاثة، ثم اكتب: أي قرار صنع مصير مكبث حقاً؟',
  'podcast',
  '3fa9e1bb-bce8-4e53-af86-a45848f33b7a'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن مكبث.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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


insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values (
  'd3000000-0000-4000-8000-000000000013'::uuid,
  'الإنسان المعاصر في في الحضارة',
  'مسار ثلاثي المراحل يقرأ الهوية والعلاقات والانتباه: متلازمة المحتال، الوحدة، النوم، ثقافة الإلغاء والإدمان، ثم يحوّل ذلك إلى عادة عملية.',
  'f26712fa-c904-43be-9f2a-a3f0f4860dd6'::uuid,
  6,
  'beginner',
  '🧭',
  'مرتكز على حلقات أصلية من بودكاست «في الحضارة» لمحمد السعدني، مع تطبيقات تقترحها المنصة بعد الاستماع. المصدر: RSS الرسمي للبرنامج.'
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000301'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  1, 1,
  'متلازمة المحتال',
  'استمع إلى الحلقة واكتب موقفاً شعرت فيه أنك لا تستحق منصبك، ثم اكتب دليلاً واحداً يناقض ذلك.',
  'podcast',
  'db977af4-6447-48fe-93d7-632ae316e0c5'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن متلازمة المحتال.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000302'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  2, 1,
  'قوة الصداقة',
  'حلقة عن أصحاب أنا وأنت: ما الذي يجعل الصداقة علاقة لا مجرد عادة؟',
  'podcast',
  '012e3f67-f7c9-470c-912a-4cfb8030ec32'::uuid,
  null,
  null,
  20,
  'حلقة أصلية من «في الحضارة» عن الصداقة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000303'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  3, 1,
  'سمِّ الشعور',
  'اكتب شعوراً يزورك كثيراً ومتى يظهر، دون أن تحكم عليه.',
  'tip',
  null,
  null,
  'تسمية الشعور بدقة أولى خطوات فهمه.',
  15,
  'خطوة تطبيقية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000304'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  4, 2,
  'الوحدة',
  'استمع إلى الحلقة، ثم حدّد فرقاً بين وحدة تختارها ووحدة تُفرض عليك.',
  'podcast',
  'd52aceb0-d131-49f4-9671-1d81a03c678f'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن الوحدة.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000305'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  5, 2,
  'لماذا النوم صعب؟',
  'حلقة عن صعوبة النوم في أيامنا، مع ملاحظة عادة واحدة تؤثر على نومك.',
  'podcast',
  'df1b87d3-59c2-4a4e-b275-74b5665ef3a5'::uuid,
  null,
  null,
  25,
  'حلقة أصلية من «في الحضارة» عن النوم.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000306'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  6, 2,
  'جرّب تعديلاً صغيراً',
  'غيّر عادة واحدة مرتبطة بنومك لمدة ٧ أيام، وسجّل الأثر كل صباح.',
  'tip',
  null,
  null,
  'التعديل الصغير المتكرر أفضل من الحل الكبير المؤجل.',
  30,
  'مهمة تطبيقية تقترحها المنصة بعد الاستماع.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000307'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  7, 3,
  'ثقافة الإلغاء',
  'حلقة عن حدود النقد والسخرية في المجتمع، ومتى يتحوّل الرأي إلى إقصاء.',
  'podcast',
  'd394ab16-1519-41aa-87cc-661ba3a74784'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن ثقافة الإلغاء.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000308'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  8, 3,
  'اكتشف إدمانك',
  'حلقة عن الإدمان الذي قد لا نلاحظه، خصوصاً إدمان الانتباه والشاشات.',
  'podcast',
  '5cf46807-08e5-4adf-a85a-c2ad565387f3'::uuid,
  null,
  null,
  30,
  'حلقة أصلية من «في الحضارة» عن الإدمان.',
  'في الحضارة',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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

insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type,
   linked_episode_id, linked_mission_id, tip_text, xp_reward,
   evidence_text, source_label, source_url)
values (
  'd3000000-0000-4000-8000-000000000309'::uuid,
  'd3000000-0000-4000-8000-000000000013'::uuid,
  9, 3,
  'ما الذي يسحب انتباهك؟',
  'اكتب ثلاثة أشياء سحبت انتباهك هذا الأسبوع، وواحداً تقرّر تقليله.',
  'reflection',
  null,
  null,
  'استعادة الانتباه تبدأ بمعرفة أين يذهب.',
  25,
  'خطوة تأملية تقترحها المنصة بناءً على حلقات المسار.',
  'تطبيق Sada',
  'https://feeds.simplecast.com/B04nbPKe'
)
on conflict (id) do update set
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


-- 5) Verification ----------------------------------------------------------
select
  (select name_ar from public.hosts where slug = 'mohamed-saadani') as presenter,
  (select count(*) from public.podcasts where host_id = 'd3000000-0000-4000-8000-000000000001'::uuid) as podcasts,
  (select count(*) from public.episodes where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid) as episodes,
  (select count(*) from public.episodes where podcast_id = '5be81f1d-dced-4872-95c6-b5fe349cdfbd'::uuid and audio_url like '%&amp;%') as broken_audio_links,
  (select count(*) from public.learning_paths where id::text like 'd3000000-0000-4000-8000-00000000001%') as courses;

commit;
