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
