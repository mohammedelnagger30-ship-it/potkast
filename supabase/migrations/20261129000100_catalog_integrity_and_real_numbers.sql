-- Evidence-based catalog cleanup. No deletion is based on a title alone.
--
-- Evidence gathered before writing this migration:
--   * 785 same-podcast/same-title rows all have DIFFERENT audio URLs, so they
--     are real episodes with repeated titles and must be kept.
--   * 463 episodes containing "سورة" are unique rows with unique audio; they
--     are real recitation/tafsir content, not duplicates.
--   * 253 rows are exact content duplicates after normalising HTML entities in
--     audio_url (&amp; -> &) and comparing a case-insensitive title.
--   * 8 podcast rows carry invented plays_count values (3.2M-8.5M) while their
--     real episode plays sum to 53k-167k. Those numbers are replaced by the
--     sum of the actual episode plays_count values.
--
-- The migration is idempotent: a second run finds no duplicate rows to delete.
-- Keep the temporary map and every use inside one statement because the SQL
-- Editor may execute statements through different pooled connections.

do $dedupe$
begin
create temp table if not exists sada_episode_dupe_map as
with normalised as (
  select
    id,
    replace(coalesce(audio_url, ''), '&amp;', '&') as audio_norm,
    lower(btrim(title)) as title_norm,
    published_at
  from public.episodes
  where audio_url is not null and btrim(title) <> ''
),
ranked as (
  select
    id,
    audio_norm,
    title_norm,
    row_number() over (
      partition by audio_norm, title_norm
      order by published_at asc nulls last, id asc
    ) as rn
  from normalised
),
keepers as (
  select id as keep_id, audio_norm, title_norm from ranked where rn = 1
)
select duplicates.id as delete_id, keepers.keep_id
from ranked duplicates
join keepers
  on keepers.audio_norm = duplicates.audio_norm
 and keepers.title_norm = duplicates.title_norm
where duplicates.rn > 1;

-- Preserve every real user action by repointing it to the canonical episode.
update public.listening_sessions s
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where s.episode_id = m.delete_id;

update public.listening_credit_events e
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where e.episode_id = m.delete_id;

-- Unique per user+episode tables: drop the redundant row only when the user
-- already has the canonical one; otherwise move it across.
delete from public.listening_history lh
 using sada_episode_dupe_map m
 where lh.episode_id = m.delete_id
   and exists (
     select 1 from public.listening_history keep
      where keep.user_id = lh.user_id and keep.episode_id = m.keep_id
   );

update public.listening_history lh
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where lh.episode_id = m.delete_id;

delete from public.episode_favorites f
 using sada_episode_dupe_map m
 where f.episode_id = m.delete_id
   and exists (
     select 1 from public.episode_favorites keep
      where keep.user_id = f.user_id and keep.episode_id = m.keep_id
   );

update public.episode_favorites f
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where f.episode_id = m.delete_id;

delete from public.listening_credit_state c
 using sada_episode_dupe_map m
 where c.episode_id = m.delete_id
   and exists (
     select 1 from public.listening_credit_state keep
      where keep.user_id = c.user_id and keep.episode_id = m.keep_id
   );

update public.listening_credit_state c
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where c.episode_id = m.delete_id;

update public.episode_bookmarks b
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where b.episode_id = m.delete_id;

update public.episode_notes n
   set episode_id = m.keep_id
  from sada_episode_dupe_map m
 where n.episode_id = m.delete_id;

delete from public.episodes e
 using sada_episode_dupe_map m
 where e.id = m.delete_id;

drop table sada_episode_dupe_map;
end
$dedupe$;

-- A duplicated podcast shell with no episodes left is not a separate show.
-- Podcast favourites are preserved; a shell with favourites is never deleted.
delete from public.podcasts p
 where not exists (select 1 from public.episodes e where e.podcast_id = p.id)
   and not exists (select 1 from public.favorites f where f.podcast_id = p.id)
   and exists (
     select 1 from public.podcasts other
      where other.id <> p.id
        and lower(btrim(other.title)) = lower(btrim(p.title))
   );

-- Replace invented seed play counts with the sum of real episode plays.
update public.podcasts p
   set plays_count = coalesce((
         select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id
       ), 0)::integer
 where p.plays_count > 10 * greatest(coalesce((
         select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id
       ), 0), 1)
   and p.plays_count > 10000;

update public.podcasts p
   set episodes_count = (select count(*) from public.episodes e where e.podcast_id = p.id)::integer;

-- Stop exact repeats entering the catalog again.
create unique index if not exists episodes_canonical_audio_idx
  on public.episodes (
    podcast_id,
    lower(btrim(title)),
    replace(coalesce(audio_url, ''), '&amp;', '&')
  );
