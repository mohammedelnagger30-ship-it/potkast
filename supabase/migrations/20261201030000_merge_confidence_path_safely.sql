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
