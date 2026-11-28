-- Keep a real episode counter on each podcast so catalogue/read pages never
-- scan the 56k-row episodes table just to group counts by host.

ALTER TABLE public.podcasts
  ADD COLUMN IF NOT EXISTS episodes_count integer NOT NULL DEFAULT 0;

UPDATE public.podcasts p
SET episodes_count = (SELECT count(*)::int FROM public.episodes e WHERE e.podcast_id = p.id);

CREATE OR REPLACE FUNCTION public.sync_podcast_episodes_count()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') AND NEW.podcast_id IS NOT NULL THEN
    UPDATE public.podcasts
    SET episodes_count = (SELECT count(*)::int FROM public.episodes WHERE podcast_id = NEW.podcast_id)
    WHERE id = NEW.podcast_id;
  END IF;

  IF TG_OP = 'DELETE'
     OR (TG_OP = 'UPDATE' AND OLD.podcast_id IS DISTINCT FROM NEW.podcast_id) THEN
    IF OLD.podcast_id IS NOT NULL THEN
      UPDATE public.podcasts
      SET episodes_count = (SELECT count(*)::int FROM public.episodes WHERE podcast_id = OLD.podcast_id)
      WHERE id = OLD.podcast_id;
    END IF;
  END IF;

  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_podcast_episodes_count ON public.episodes;
CREATE TRIGGER trg_sync_podcast_episodes_count
AFTER INSERT OR DELETE OR UPDATE OF podcast_id ON public.episodes
FOR EACH ROW EXECUTE FUNCTION public.sync_podcast_episodes_count();

-- Rewrite the catalogue RPC to read the maintained counter instead of the
-- episodes table. Grants from the previous migration are preserved.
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
      'podcasts_count', coalesce(ps.podcasts_count, 0),
      'episodes_count', coalesce(ps.episodes_count, 0),
      'total_plays', coalesce(ps.total_plays, 0),
      'avg_rating', coalesce(ps.avg_rating, 0),
      'categories', coalesce(ps.categories, '[]'::jsonb)
    )
    ORDER BY h.name_ar
  ), '[]'::jsonb)
  FROM public.hosts h
  LEFT JOIN public.categories hc ON hc.id = h.category_id
  LEFT JOIN podcast_stats ps ON ps.host_id = h.id;
$$;
