-- Create "الشخصية القوية" category and move relevant podcasts into it.
-- Safe to run multiple times (idempotent where possible).

begin;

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

commit;

-- Verify
select c.id, c.name_ar, count(p.id) as podcasts_count
from public.categories c
left join public.podcasts p on p.category_id = c.id
where c.name_ar = 'الشخصية القوية'
group by c.id, c.name_ar;

select p.id, p.title, p.host_name, p.episodes_count
from public.podcasts p
join public.categories c on c.id = p.category_id
where c.name_ar = 'الشخصية القوية'
order by p.episodes_count desc;