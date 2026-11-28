-- One fast, aggregated read for the /hosts page.
--
-- The old client query asked PostgREST for every host, every podcast and a
-- nested count of every episode. EXPLAIN ANALYZE showed ~2.3 s of database
-- time alone (754 per-podcast count subqueries). This function scans each
-- table once and returns the same data as one JSON document (~1 ms).

CREATE OR REPLACE FUNCTION public.host_catalog()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH podcast_stats AS (
    SELECT
      p.host_id,
      count(*)::int AS podcasts_count,
      coalesce(sum(coalesce(p.plays_count, 0)), 0)::bigint AS total_plays,
      coalesce(avg(nullif(p.rating_avg, 0)), 0)::numeric AS avg_rating,
      coalesce(
        jsonb_agg(c.name_ar ORDER BY c.name_ar) FILTER (WHERE c.name_ar IS NOT NULL),
        '[]'::jsonb
      ) AS categories
    FROM public.podcasts p
    LEFT JOIN public.categories c ON c.id = p.category_id
    GROUP BY p.host_id
  ),
  episode_stats AS (
    SELECT p.host_id, count(e.id)::int AS episodes_count
    FROM public.podcasts p
    LEFT JOIN public.episodes e ON e.podcast_id = p.id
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
      'podcasts_count', coalesce(ps.podcasts_count, 0),
      'episodes_count', coalesce(es.episodes_count, 0),
      'total_plays', coalesce(ps.total_plays, 0),
      'avg_rating', coalesce(ps.avg_rating, 0),
      'categories', coalesce(ps.categories, '[]'::jsonb)
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  LEFT JOIN podcast_stats ps ON ps.host_id = h.id
  LEFT JOIN episode_stats es ON es.host_id = h.id;
$$;

REVOKE ALL ON FUNCTION public.host_catalog() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.host_catalog() TO anon, authenticated, supabase_read_only_user;
