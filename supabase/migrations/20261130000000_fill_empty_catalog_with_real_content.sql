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
