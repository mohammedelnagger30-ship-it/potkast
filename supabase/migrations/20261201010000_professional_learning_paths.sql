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
