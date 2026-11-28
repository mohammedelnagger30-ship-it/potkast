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
