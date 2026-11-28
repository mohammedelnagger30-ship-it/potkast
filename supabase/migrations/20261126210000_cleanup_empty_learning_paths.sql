-- Remove learning paths that have no steps.
--
-- Repeated runs of the old seed migration created 5 copies of each original
-- path (30 rows total). The later "professional" seed added 8 paths with
-- fixed IDs and real steps, but the older empty copies still sort first and
-- render as cards saying "0 خطوات" with nowhere to go.
--
-- Safe to re-run: after the first run there are no step-less paths left.
-- Run in Supabase SQL Editor.
--
-- NOTE: this deliberately avoids a TEMP TABLE. Some SQL clients (including
-- Supabase's editor) commit between statements, so ON COMMIT DROP removed the
-- temp table before the INSERT could read it -> 42P01.

with retired_enrollments as (
  select e.user_id, e.enrolled_at, p.title
  from user_path_enrollments e
  join learning_paths p on p.id = e.path_id
  where not exists (
    select 1 from learning_path_steps s where s.path_id = p.id
  )
), remapped as (
  select
    user_id,
    enrolled_at,
    case
      when title like '%30 يوماً لعادات أفضل%' then 'b1000001-0000-4000-8000-000000000001'::uuid
      when title like '%بناء الثقة بالنفس%' then 'b1000001-0000-4000-8000-000000000004'::uuid
      when title like '%أساسيات المال الذكي%' then 'b1000001-0000-4000-8000-000000000002'::uuid
      when title like '%رحلة القيادة%' then 'b1000001-0000-4000-8000-000000000008'::uuid
      when title like '%نمو روحي عميق%' then 'b1000001-0000-4000-8000-000000000005'::uuid
      when title like '%طاقة وصحة%' then 'b1000001-0000-4000-8000-000000000003'::uuid
      else null::uuid
    end as path_id
  from retired_enrollments
)
insert into user_path_enrollments (user_id, path_id, enrolled_at)
select user_id, path_id, enrolled_at
from remapped
where path_id is not null
on conflict (user_id, path_id) do nothing;

-- Deleting the path cascades to its enrollments (and any step progress).
delete from learning_paths p
where not exists (
  select 1 from learning_path_steps s where s.path_id = p.id
);
