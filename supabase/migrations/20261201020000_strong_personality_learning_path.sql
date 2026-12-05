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
