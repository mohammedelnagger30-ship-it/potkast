BEGIN;

CREATE OR REPLACE FUNCTION public.current_xp_week_start()
RETURNS timestamptz
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT (
    date_trunc(
      'week',
      (now() AT TIME ZONE 'Africa/Cairo') - interval '5 days'
    ) + interval '5 days'
  ) AT TIME ZONE 'Africa/Cairo';
$$;

REVOKE ALL ON FUNCTION public.current_xp_week_start() FROM PUBLIC, anon, authenticated;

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
  SELECT l.user_id, greatest(coalesce(sum(l.amount), 0), 0)::int AS xp
  FROM public.xp_ledger l
  WHERE l.created_at >= public.current_xp_week_start()
    AND l.source_type <> 'legacy_balance'
  GROUP BY l.user_id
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
     OR (
       NOT opted_out
       AND CASE
         WHEN p_timeframe = 'weekly' THEN weekly_xp > 0
         ELSE total_xp > 0 OR missions > 0 OR weekly_xp > 0
       END
     )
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
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text)
  TO authenticated, service_role, supabase_read_only_user;

INSERT INTO public.admin_emails (email, label, active)
VALUES ('mohammedibrahim12@gmail.com', 'مدير الموقع', true)
ON CONFLICT (email) DO UPDATE
SET label = EXCLUDED.label, active = true;

UPDATE public.admin_emails
SET active = (email = 'mohammedibrahim12@gmail.com')
WHERE active IS DISTINCT FROM (email = 'mohammedibrahim12@gmail.com');

CREATE OR REPLACE FUNCTION public.admin_set_admin_email(
  p_email text,
  p_active boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_email text := lower(btrim(coalesce(p_email, '')));
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  IF v_email <> 'mohammedibrahim12@gmail.com'
    OR p_active IS DISTINCT FROM true
  THEN
    RAISE EXCEPTION 'صلاحية الأدمن محصورة بالحساب الرئيسي';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'email', v_email,
    'active', true
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_admin_email(text, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_admin_email(text, boolean)
  TO authenticated, service_role;

COMMIT;
