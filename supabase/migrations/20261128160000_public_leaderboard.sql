-- Real, privacy-safe leaderboard.
--
-- The old page read `profiles` and `user_missions` directly with the anon
-- client. Both tables are owner-only under RLS, so every user only saw their
-- own row and believed they were rank #1. It also counted weekly XP from
-- mission rewards only, ignoring listening, learning steps and the wheel.
--
-- This SECURITY DEFINER function is the single public read path. It returns
-- only display-safe fields, honours leaderboard opt-outs on the server, and
-- ranks all-time by the canonical `profiles.xp` and the last 7 days by the
-- provenance ledger `xp_ledger` (excluding the one-off legacy backfill).

CREATE OR REPLACE FUNCTION public.get_leaderboard(p_timeframe text DEFAULT 'alltime')
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
WITH RECURSIVE
viewer AS (
  SELECT auth.uid() AS uid
),
opt_outs AS (
  SELECT user_id FROM public.leaderboard_opt_outs
),
mission_days AS (
  SELECT
    user_id,
    (completed_at AT TIME ZONE 'UTC')::date AS day
  FROM public.user_missions
  WHERE status = 'completed' AND completed_at IS NOT NULL
  GROUP BY user_id, day
),
ordered_days AS (
  SELECT
    user_id,
    day,
    row_number() OVER (PARTITION BY user_id ORDER BY day DESC) AS rn
  FROM mission_days
),
streak_walk AS (
  SELECT user_id, day, rn, 1::int AS streak
  FROM ordered_days
  WHERE rn = 1 AND day >= ((now() AT TIME ZONE 'UTC')::date - 1)

  UNION ALL

  SELECT o.user_id, o.day, o.rn, s.streak + 1
  FROM streak_walk s
  JOIN ordered_days o
    ON o.user_id = s.user_id
   AND o.rn = s.rn + 1
   AND o.day = s.day - 1
),
streaks AS (
  SELECT user_id, max(streak)::int AS streak
  FROM streak_walk
  GROUP BY user_id
),
mission_stats AS (
  SELECT user_id, count(*)::int AS missions
  FROM public.user_missions
  WHERE status = 'completed'
  GROUP BY user_id
),
weekly_xp AS (
  SELECT user_id, coalesce(sum(amount), 0)::int AS xp
  FROM public.xp_ledger
  WHERE created_at >= now() - interval '7 days'
    AND source_type <> 'legacy_balance'
  GROUP BY user_id
),
candidates AS (
  SELECT
    p.id AS user_id,
    coalesce(nullif(btrim(p.name), ''), 'مستخدم') AS name,
    p.avatar,
    greatest(coalesce(p.xp, 0), 0)::int AS total_xp,
    coalesce(ms.missions, 0)::int AS missions,
    coalesce(s.streak, 0)::int AS streak,
    coalesce(w.xp, 0)::int AS weekly_xp,
    (o.user_id IS NOT NULL) AS opted_out,
    (p.id = (SELECT uid FROM viewer)) AS is_me
  FROM public.profiles p
  LEFT JOIN mission_stats ms ON ms.user_id = p.id
  LEFT JOIN streaks s ON s.user_id = p.id
  LEFT JOIN weekly_xp w ON w.user_id = p.id
  LEFT JOIN opt_outs o ON o.user_id = p.id
),
eligible AS (
  SELECT *
  FROM candidates
  WHERE is_me
     OR (NOT opted_out AND (total_xp > 0 OR missions > 0 OR weekly_xp > 0))
),
ranked AS (
  SELECT
    *,
    CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END AS score,
    row_number() OVER (
      ORDER BY
        CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END DESC,
        total_xp DESC,
        missions DESC,
        streak DESC,
        name ASC
    )::int AS rank
  FROM eligible
)
SELECT jsonb_build_object(
  'timeframe', CASE WHEN p_timeframe = 'weekly' THEN 'weekly' ELSE 'alltime' END,
  'participants', (SELECT count(*) FROM ranked),
  'entries', coalesce((
    SELECT jsonb_agg(
      jsonb_build_object(
        'user_id', user_id,
        'name', name,
        'avatar', avatar,
        'total_xp', total_xp,
        'score', score,
        'missions', missions,
        'streak', streak,
        'rank', rank,
        'is_me', is_me
      )
      ORDER BY rank
    )
    FROM ranked
    WHERE rank <= 50 OR is_me
  ), '[]'::jsonb),
  'me', (
    SELECT jsonb_build_object(
      'user_id', user_id,
      'name', name,
      'avatar', avatar,
      'total_xp', total_xp,
      'score', score,
      'missions', missions,
      'streak', streak,
      'rank', rank,
      'is_me', true
    )
    FROM ranked
    WHERE is_me
  )
);
$fn$;

REVOKE ALL ON FUNCTION public.get_leaderboard(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text) TO authenticated, service_role, supabase_read_only_user;
