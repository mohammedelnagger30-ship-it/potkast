-- Resume after the part 05 canonical-episode failure.
-- Run only when resuming from the first migration listed below.
-- Files in order:
--   20261129050000_remove_placeholder_episodes.sql
--   20261130000000_fill_empty_catalog_with_real_content.sql
--   20261130100000_accept_missions_immediately.sql
--   20261130110000_cleanup_legacy_episode_stubs.sql



-- ============================================================
-- FILE: 20261129050000_remove_placeholder_episodes.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261130000000_fill_empty_catalog_with_real_content.sql
-- ============================================================

-- Fill empty catalog surfaces with real content, never invented episodes.
--
-- Old seed migrations created presenter shells with generated podcast titles and
-- placeholder MP3s. The placeholder episodes were removed in
-- 20261129050000_remove_placeholder_episodes.sql, which left the shells empty.
-- This migration does not bring those fake rows back. Instead it:
--   1. links an empty shell to the same presenter's canonical host (the row that
--      really has imported episodes),
--   2. replaces placeholder cover art and empty host bios with that real host's
--      public details,
--   3. exposes a fallback feed of the presenter's real episodes, and
--   4. removes shells that have neither real episodes nor a canonical presenter.
--
-- Safe to re-run: the UPDATE is idempotent and the DELETE finds no rows twice.
-- Keep the temp table for the session: Supabase SQL Editor may commit between
-- statements, which would drop an ON COMMIT DROP table before it is reused.

drop table if exists pg_temp.sada_empty_canonical;

create temp table sada_empty_canonical as
with ec as (
  select podcast_id, count(*)::int as n
  from public.episodes
  group by podcast_id
), host_stats as (
  select
    h.id,
    h.name_ar,
    h.bio_ar,
    h.cover_url,
    h.photo_url,
    coalesce(sum(ec.n), 0)::int as eps
  from public.hosts h
  left join public.podcasts p on p.host_id = h.id
  left join ec on ec.podcast_id = p.id
  group by h.id, h.name_ar, h.bio_ar, h.cover_url, h.photo_url
), normalised_name as (
  select
    id,
    lower(translate(regexp_replace(coalesce(name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ')) as k
  from public.hosts
), alias(slug, canonical_slug) as (
  values
    ('tareq-al-suwaidan', 'tareq-alsuwaidan'),
    ('yasser-alhazimi', 'yasser-hizimi'),
    ('yasser-hazimi', 'yasser-hizimi'),
    ('mustafa-mahmoud', 'mostafa-mahmoud'),
    ('ahmad-al-shugairi', 'ahmed-al-shugairi')
), canonical as (
  select hs.id, hs.bio_ar, hs.cover_url, hs.photo_url, hs.eps, nn.k
  from host_stats hs
  join normalised_name nn on nn.id = hs.id
  where hs.eps > 0
), empty_podcasts as (
  select p.id, p.host_id
  from public.podcasts p
  left join ec on ec.podcast_id = p.id
  where coalesce(ec.n, 0) = 0
)
select
  ep.id,
  coalesce(by_alias.id, by_name.id) as canonical_id,
  coalesce(by_alias.bio_ar, by_name.bio_ar) as canonical_bio,
  coalesce(by_alias.cover_url, by_name.cover_url) as canonical_cover,
  coalesce(by_alias.photo_url, by_name.photo_url) as canonical_photo
from empty_podcasts ep
join public.hosts h on h.id = ep.host_id
left join alias a on a.slug = h.slug
left join public.hosts alias_host on alias_host.slug = a.canonical_slug
left join canonical by_alias on by_alias.id = alias_host.id
left join canonical by_name on by_name.k = (
  select nn.k from normalised_name nn where nn.id = h.id
);

-- Real presenter details are public data already stored on the canonical host.
update public.podcasts p
set
  host_bio = case
    when btrim(coalesce(p.host_bio, '')) = '' then coalesce(c.canonical_bio, p.host_bio, '')
    else p.host_bio
  end,
  cover_url = case
    when p.cover_url is null
      or btrim(p.cover_url) = ''
      or p.cover_url ilike '%picsum%'
      then coalesce(
        case
          when c.canonical_cover is not null
            and btrim(c.canonical_cover) <> ''
            and c.canonical_cover not ilike '%picsum%'
          then c.canonical_cover
        end,
        case
          when c.canonical_photo is not null
            and btrim(c.canonical_photo) <> ''
            and c.canonical_photo not ilike '%picsum%'
          then c.canonical_photo
        end,
        p.cover_url
      )
    else p.cover_url
  end
from pg_temp.sada_empty_canonical c
where p.id = c.id
  and c.canonical_id is not null;

-- Direct-content shows can also carry an empty copied bio. Use the same real
-- presenter record already stored on the host; never write invented text.
update public.podcasts p
set host_bio = h.bio_ar
from public.hosts h
where h.id = p.host_id
  and btrim(coalesce(p.host_bio, '')) = ''
  and btrim(coalesce(h.bio_ar, '')) <> '';

-- A shell with no real episodes, no saved show, and no presenter who exists in
-- the imported catalogue is only a placeholder. Remove it instead of showing a
-- permanently empty page. Favourited shells are always preserved.
delete from public.podcasts p
using pg_temp.sada_empty_canonical c
where p.id = c.id
  and c.canonical_id is null
  and not exists (select 1 from public.episodes e where e.podcast_id = p.id)
  and not exists (select 1 from public.favorites f where f.podcast_id = p.id);

update public.podcasts p
set
  episodes_count = (select count(*)::int from public.episodes e where e.podcast_id = p.id),
  plays_count = coalesce((select sum(e.plays_count) from public.episodes e where e.podcast_id = p.id), 0)::int,
  rating_avg = case
    when exists (select 1 from public.episodes e where e.podcast_id = p.id) then p.rating_avg
    else 0
  end;

-- A real feed for an otherwise empty shell: the same presenter's imported
-- episodes, with their original show attached so the UI can label them honestly.
create or replace function public.podcast_fallback_episodes(p_podcast_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  with target as (
    select p.host_id, h.slug, h.name_ar
    from public.podcasts p
    left join public.hosts h on h.id = p.host_id
    where p.id = p_podcast_id
  ), alias(slug, canonical_slug) as (
    values
      ('tareq-al-suwaidan', 'tareq-alsuwaidan'),
      ('yasser-alhazimi', 'yasser-hizimi'),
      ('yasser-hazimi', 'yasser-hizimi'),
      ('mustafa-mahmoud', 'mostafa-mahmoud'),
      ('ahmad-al-shugairi', 'ahmed-al-shugairi')
  ), normalised(text, k) as (
    select
      coalesce(name_ar, ''),
      lower(translate(regexp_replace(coalesce(name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ'))
    from target
  ), canonical_candidates as (
    select h.id
    from public.hosts h
    where h.slug = coalesce((select canonical_slug from alias where slug = (select slug from target)), (select slug from target))
       or (select k from normalised) <> '' and lower(translate(regexp_replace(coalesce(h.name_ar, ''), '[ًٌٍَُِّْـ]', '', 'g'), 'آإأىةؤئ', 'ااايهوئ')) = (select k from normalised)
  ), chosen as (
    select c.id
    from canonical_candidates c
    where exists (
      select 1
      from public.podcasts p
      join public.episodes e on e.podcast_id = p.id
      where p.host_id = c.id
    )
    order by (
      select count(*)
      from public.podcasts p
      join public.episodes e on e.podcast_id = p.id
      where p.host_id = c.id
    ) desc
    limit 1
  ), feed as (
    select
      e.id,
      e.podcast_id,
      e.title,
      e.description,
      e.audio_url,
      e.duration_seconds,
      e.published_at,
      e.plays_count,
      e.image_url,
      p.id as source_podcast_id,
      p.title as source_podcast_title,
      p.cover_url as source_podcast_cover
    from public.episodes e
    join public.podcasts p on p.id = e.podcast_id
    where p.host_id in (select id from chosen)
      and e.podcast_id <> p_podcast_id
    order by e.published_at desc nulls last, e.title
    limit 40
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', id,
    'podcast_id', podcast_id,
    'title', title,
    'description', description,
    'audio_url', audio_url,
    'duration_seconds', duration_seconds,
    'published_at', published_at,
    'plays_count', plays_count,
    'image_url', image_url,
    'source_podcast_id', source_podcast_id,
    'source_podcast_title', source_podcast_title,
    'source_podcast_cover', source_podcast_cover
  )), '[]'::jsonb)
  from feed;
$function$;

grant execute on function public.podcast_fallback_episodes(uuid) to anon, authenticated;

-- One read for the catalog list: how many real episodes each shell can show
-- from its presenter's imported catalogue. The client never invents a count.
create or replace function public.podcast_fallback_counts()
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  with ec as (
    select podcast_id, count(*)::int as n
    from public.episodes
    group by podcast_id
  ), empty_podcasts as (
    select p.id
    from public.podcasts p
    left join ec on ec.podcast_id = p.id
    where coalesce(ec.n, 0) = 0
  ), counted as (
    select
      e.id,
      jsonb_array_length(public.podcast_fallback_episodes(e.id))::int as n
    from empty_podcasts e
  )
  select coalesce(
    jsonb_agg(jsonb_build_object('id', id, 'count', n)) filter (where n > 0),
    '[]'::jsonb
  )
  from counted;
$function$;

grant execute on function public.podcast_fallback_counts() to anon, authenticated;

-- /hosts must not list duplicate shells with no imported content. Curated
-- presenters whose audio lives outside the catalog are merged into the page by
-- the client, so they stay visible without a fake database row.
create or replace function public.host_catalog()
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  WITH podcast_stats AS (
    SELECT
      p.host_id,
      count(*)::int AS podcasts_count,
      coalesce(sum(coalesce(p.plays_count, 0)), 0)::bigint AS total_plays,
      coalesce(avg(nullif(p.rating_avg, 0)), 0)::numeric AS avg_rating,
      coalesce(sum(coalesce(p.episodes_count, 0)), 0)::int AS episodes_count,
      coalesce(
        jsonb_agg(c.name_ar ORDER BY c.name_ar) FILTER (WHERE c.name_ar IS NOT NULL),
        '[]'::jsonb
      ) AS categories
    FROM public.podcasts p
    LEFT JOIN public.categories c ON c.id = p.category_id
    GROUP BY p.host_id
  )
  SELECT coalesce(jsonb_agg(
    jsonb_build_object(
      'id', h.id,
      'name_ar', h.name_ar,
      'slug', h.slug,
      'photo_url', h.photo_url,
      'cover_url', h.cover_url,
      'title_ar', h.title_ar,
      'specialty_ar', h.specialty_ar,
      'bio_ar', h.bio_ar,
      'country', h.country,
      'category_id', h.category_id,
      'is_verified', h.is_verified,
      'followers_count', h.followers_count,
      'followers_source_url', h.followers_source_url,
      'followers_source_label', h.followers_source_label,
      'followers_verified_at', h.followers_verified_at,
      'social_links', h.social_links,
      'created_at', h.created_at,
      'category', CASE
        WHEN hc.id IS NULL THEN NULL
        ELSE jsonb_build_object(
          'id', hc.id,
          'name_ar', hc.name_ar,
          'icon', hc.icon,
          'color', hc.color,
          'created_at', hc.created_at
        )
      END,
      'podcasts_count', ps.podcasts_count,
      'episodes_count', ps.episodes_count,
      'total_plays', ps.total_plays,
      'avg_rating', ps.avg_rating,
      'categories', ps.categories
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  JOIN podcast_stats ps ON ps.host_id = h.id
  WHERE ps.episodes_count > 0;
$function$;

-- Landing numbers must match /hosts: content-backed database presenters plus
-- the four verified curated presenters whose audio lives outside the catalog.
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
      ('hesham-esmat')
  ), all_slugs as (
    select slug from catalog_slugs
    union
    select slug from curated
  )
  select count(*)::integer from all_slugs;
$function$;

grant execute on function public.visible_host_count() to anon, authenticated;

-- ============================================================
-- FILE: 20261130100000_accept_missions_immediately.sql
-- ============================================================

-- Accepting a weekly or challenge mission starts it immediately.
-- Admin approval remains required for proof and XP awards.

create or replace function public.request_mission_approval(p_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_xp int;
  v_level int;
  v_min int;
  v_type text;
  v_interval interval;
  v_row public.user_missions;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select m.min_level, m.type into v_min, v_type
  from public.missions m where m.id = p_mission_id;
  if not found then
    raise exception 'المهمة غير موجودة' using errcode = 'P0002';
  end if;

  if v_type = 'daily' then
    raise exception 'المهام اليومية تُعيَّن تلقائياً ولا تحتاج موافقة';
  end if;

  select greatest(coalesce(xp, 0), 0) into v_xp
  from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < v_min then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  v_interval := case v_type when 'weekly' then interval '7 days'
                            when 'challenge' then interval '14 days'
                            else interval '1 day' end;

  insert into public.user_missions (
    user_id, mission_id, status, request_status, assigned_date, started_at, due_at
  )
  values (
    v_user, p_mission_id, 'in_progress', 'approved', current_date, now(), now() + v_interval
  )
  on conflict (user_id, mission_id, assigned_date) do update
    set request_status = 'approved',
        status = case
          when public.user_missions.status = 'pending' then 'in_progress'
          else public.user_missions.status
        end,
        started_at = case
          when public.user_missions.status = 'pending' then now()
          else coalesce(public.user_missions.started_at, now())
        end,
        due_at = case
          when public.user_missions.status = 'pending' or public.user_missions.due_at is null
            then now() + v_interval
          else public.user_missions.due_at
        end,
        review_notes = case
          when public.user_missions.request_status in ('pending', 'rejected') then null
          else public.user_missions.review_notes
        end
  returning * into v_row;

  return jsonb_build_object(
    'success', true,
    'id', v_row.id,
    'requestStatus', v_row.request_status,
    'startedAt', v_row.started_at,
    'message', case
      when v_row.status = 'completed' then 'المهمة مكتملة بالفعل.'
      when v_row.status = 'expired' then 'انتهت مهلة هذه المهمة.'
      else 'تم قبول المهمة وبدأت. اكتب إثباتك بعد إتمامها.'
    end
  );
end;
$fn$;

revoke all on function public.request_mission_approval(uuid) from public, anon;
grant execute on function public.request_mission_approval(uuid) to authenticated;

create or replace function public.start_mission(p_user_mission_id uuid)
returns jsonb language plpgsql security definer
set search_path = public, auth, pg_temp
as $fn$
declare
  v_user uuid := auth.uid();
  v_row public.user_missions;
  v_min int;
  v_xp int;
  v_level int;
  v_type text;
  v_interval interval;
begin
  if v_user is null then raise exception 'Not authenticated' using errcode = '42501'; end if;

  select * into v_row
  from public.user_missions
  where id = p_user_mission_id and user_id = v_user;
  if not found then raise exception 'المهمة غير موجودة' using errcode = 'P0002'; end if;

  if v_row.request_status = 'rejected' then
    raise exception 'تم رفض طلب قبول هذه المهمة';
  end if;

  if v_row.status = 'completed' then return jsonb_build_object('success', true, 'alreadyCompleted', true); end if;
  if v_row.status = 'in_progress' then
    if v_row.request_status = 'pending' then
      select m.min_level, m.type into v_min, v_type
      from public.missions m where m.id = v_row.mission_id;
      v_interval := case v_type when 'weekly' then interval '7 days'
                                when 'challenge' then interval '14 days'
                                else interval '1 day' end;
      select greatest(coalesce(xp, 0), 0) into v_xp from public.profiles where id = v_user;
      v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
      if v_level < coalesce(v_min, 1) then
        raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
      end if;
      update public.user_missions
      set request_status = 'approved',
          due_at = now() + v_interval,
          review_notes = null
      where id = p_user_mission_id;
    end if;
    return jsonb_build_object('success', true, 'alreadyStarted', true);
  end if;
  if v_row.status = 'expired' then raise exception 'انتهت مهلة هذه المهمة'; end if;

  if v_row.request_status <> 'pending' and v_row.due_at is not null and now() > v_row.due_at then
    update public.user_missions set status = 'expired' where id = p_user_mission_id;
    raise exception 'انتهت مهلة هذه المهمة';
  end if;

  select m.min_level, m.type into v_min, v_type
  from public.missions m where m.id = v_row.mission_id;
  v_interval := case v_type when 'weekly' then interval '7 days'
                            when 'challenge' then interval '14 days'
                            else interval '1 day' end;

  select greatest(coalesce(xp, 0), 0) into v_xp from public.profiles where id = v_user;
  v_level := least(20, greatest(1, floor(coalesce(v_xp, 0)::numeric / 50.0)::int + 1));
  if v_level < coalesce(v_min, 1) then
    raise exception 'هذه المهمة تتطلب المستوى % ومستواك الحالي %', v_min, v_level;
  end if;

  update public.user_missions
  set status = 'in_progress',
      request_status = case when request_status = 'pending' then 'approved' else request_status end,
      started_at = now(),
      due_at = case
        when request_status = 'pending' or due_at is null then now() + v_interval
        else due_at
      end
  where id = p_user_mission_id;

  return jsonb_build_object('success', true, 'startedAt', now());
end;
$fn$;

revoke all on function public.start_mission(uuid) from public, anon;
grant execute on function public.start_mission(uuid) to authenticated;

-- ============================================================
-- FILE: 20261130110000_cleanup_legacy_episode_stubs.sql
-- ============================================================

-- Remove the temporary episode placeholders created by
-- 20261125140100_seed_legacy_episode_stubs.sql.
--
-- Every historical migration has now run, so the placeholders are no longer
-- needed. Deleting them makes the linked FKs behave the way they would have on
-- a database that never had these legacy episodes:
--   * learning_path_steps.linked_episode_id -> NULL (ON DELETE SET NULL)
--   * missions.linked_episode_id            -> NULL (ON DELETE SET NULL)
--   * episode_credits rows                  -> deleted (ON DELETE CASCADE)
--
-- The marker is the audio_url used only by the stub migration.

BEGIN;

DELETE FROM episodes WHERE audio_url = '__legacy_stub__';

COMMIT;
