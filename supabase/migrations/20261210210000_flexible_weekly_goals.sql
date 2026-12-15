BEGIN;

CREATE TABLE IF NOT EXISTS public.user_weekly_goals (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  listening_minutes integer NOT NULL DEFAULT 120
    CHECK (listening_minutes BETWEEN 0 AND 1680),
  completed_episodes integer NOT NULL DEFAULT 2
    CHECK (completed_episodes BETWEEN 0 AND 70),
  activity_type text NOT NULL DEFAULT 'reflection'
    CHECK (activity_type IN ('reflection', 'mission')),
  activity_count integer NOT NULL DEFAULT 2
    CHECK (activity_count BETWEEN 0 AND 70),
  listening_days integer NOT NULL DEFAULT 2
    CHECK (listening_days BETWEEN 0 AND 7),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.user_weekly_goals ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_weekly_goals" ON public.user_weekly_goals;
CREATE POLICY "select_own_weekly_goals"
  ON public.user_weekly_goals FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_weekly_goals" ON public.user_weekly_goals;
CREATE POLICY "insert_own_weekly_goals"
  ON public.user_weekly_goals FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_weekly_goals" ON public.user_weekly_goals;
CREATE POLICY "update_own_weekly_goals"
  ON public.user_weekly_goals FOR UPDATE TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

GRANT SELECT, INSERT, UPDATE ON TABLE public.user_weekly_goals TO authenticated;

-- Keep the first completion timestamp stable when a completed episode is replayed.
ALTER TABLE public.listening_history
  ADD COLUMN IF NOT EXISTS completed_at timestamptz;

CREATE OR REPLACE FUNCTION public.set_listening_history_completed_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_completed_at timestamptz;
BEGIN
  IF NOT NEW.completed THEN
    RETURN NULL;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    v_completed_at := coalesce(OLD.completed_at, NEW.completed_at, now());
  ELSE
    v_completed_at := coalesce(NEW.completed_at, now());
  END IF;

  UPDATE public.listening_history
  SET completed_at = v_completed_at
  WHERE user_id = NEW.user_id
    AND episode_id = NEW.episode_id
    AND completed_at IS DISTINCT FROM v_completed_at;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS listening_history_completed_at ON public.listening_history;
CREATE TRIGGER listening_history_completed_at
  AFTER INSERT OR UPDATE OF completed
  ON public.listening_history
  FOR EACH ROW
  EXECUTE FUNCTION public.set_listening_history_completed_at();

UPDATE public.listening_history
SET completed_at = coalesce(updated_at, now())
WHERE completed AND completed_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_listening_history_completed_at
  ON public.listening_history (user_id, completed_at)
  WHERE completed;

CREATE OR REPLACE FUNCTION public.get_my_weekly_goal_summary()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_timezone text := 'UTC';
  v_today date;
  v_week_start date;
  v_start_at timestamptz;
  v_end_at timestamptz;
  v_listening_minutes integer;
  v_completed_episodes integer;
  v_activity_type text;
  v_activity_count integer;
  v_listening_days integer;
  v_listened_seconds integer := 0;
  v_episode_count integer := 0;
  v_reflection_count integer := 0;
  v_mission_count integer := 0;
  v_listening_day_count integer := 0;
  v_missed_days integer := 0;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT coalesce(nullif(btrim(ns.timezone), ''), 'UTC')
  INTO v_timezone
  FROM public.notification_settings ns
  WHERE ns.user_id = v_user;
  v_timezone := coalesce(v_timezone, 'UTC');
  IF NOT EXISTS (SELECT 1 FROM pg_timezone_names WHERE name = v_timezone) THEN
    v_timezone := 'UTC';
  END IF;

  v_today := (now() AT TIME ZONE v_timezone)::date;
  v_week_start := v_today - extract(isodow FROM v_today)::integer + 1;
  v_start_at := v_week_start::timestamp AT TIME ZONE v_timezone;
  v_end_at := (v_today + 1)::timestamp AT TIME ZONE v_timezone;

  SELECT g.listening_minutes, g.completed_episodes, g.activity_type,
         g.activity_count, g.listening_days
  INTO v_listening_minutes, v_completed_episodes, v_activity_type,
       v_activity_count, v_listening_days
  FROM public.user_weekly_goals g
  WHERE g.user_id = v_user;

  v_listening_minutes := coalesce(v_listening_minutes, 120);
  v_completed_episodes := coalesce(v_completed_episodes, 2);
  v_activity_type := coalesce(v_activity_type, 'reflection');
  v_activity_count := coalesce(v_activity_count, 2);
  v_listening_days := coalesce(v_listening_days, 2);

  SELECT coalesce(sum(greatest(s.seconds, 0)), 0)::integer
  INTO v_listened_seconds
  FROM public.listening_sessions s
  WHERE s.user_id = v_user
    AND s.seconds > 0
    AND s.created_at >= v_start_at
    AND s.created_at < v_end_at;

  SELECT count(*)::integer
  INTO v_episode_count
  FROM public.listening_history h
  WHERE h.user_id = v_user
    AND h.completed
    AND h.completed_at >= v_start_at
    AND h.completed_at < v_end_at;

  SELECT count(*)::integer
  INTO v_reflection_count
  FROM public.journal_entries j
  WHERE j.user_id = v_user
    AND j.entry_date BETWEEN v_week_start AND v_today;

  SELECT count(*)::integer
  INTO v_mission_count
  FROM public.user_missions m
  WHERE m.user_id = v_user
    AND m.status = 'completed'
    AND m.completed_at >= v_start_at
    AND m.completed_at < v_end_at;

  SELECT count(DISTINCT (s.created_at AT TIME ZONE v_timezone)::date)::integer
  INTO v_listening_day_count
  FROM public.listening_sessions s
  WHERE s.user_id = v_user
    AND s.seconds > 0
    AND s.created_at >= v_start_at
    AND s.created_at < v_end_at;

  WITH active_days AS (
    SELECT (s.created_at AT TIME ZONE v_timezone)::date AS activity_day
    FROM public.listening_sessions s
    WHERE s.user_id = v_user AND s.seconds > 0
      AND s.created_at >= v_start_at AND s.created_at < v_end_at
    UNION
    SELECT (h.completed_at AT TIME ZONE v_timezone)::date
    FROM public.listening_history h
    WHERE h.user_id = v_user AND h.completed
      AND h.completed_at >= v_start_at AND h.completed_at < v_end_at
    UNION
    SELECT (m.completed_at AT TIME ZONE v_timezone)::date
    FROM public.user_missions m
    WHERE m.user_id = v_user AND m.status = 'completed'
      AND m.completed_at >= v_start_at AND m.completed_at < v_end_at
    UNION
    SELECT j.entry_date
    FROM public.journal_entries j
    WHERE j.user_id = v_user
      AND j.entry_date BETWEEN v_week_start AND v_today
  )
  SELECT count(*)::integer
  INTO v_missed_days
  FROM generate_series(
    v_week_start::timestamp,
    (v_today - 1)::timestamp,
    interval '1 day'
  ) AS day_key(day_value)
  WHERE NOT EXISTS (
    SELECT 1 FROM active_days a
    WHERE a.activity_day = day_key.day_value::date
  );

  RETURN jsonb_build_object(
    'success', true,
    'timezone', v_timezone,
    'today', v_today::text,
    'weekStart', v_week_start::text,
    'weekEnd', (v_week_start + 6)::text,
    'missedDays', v_missed_days,
    'goals', jsonb_build_object(
      'listeningMinutes', v_listening_minutes,
      'completedEpisodes', v_completed_episodes,
      'activityType', v_activity_type,
      'activityCount', v_activity_count,
      'listeningDays', v_listening_days
    ),
    'progress', jsonb_build_object(
      'listenedSeconds', v_listened_seconds,
      'completedEpisodes', v_episode_count,
      'reflections', v_reflection_count,
      'missions', v_mission_count,
      'listeningDays', v_listening_day_count
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_my_weekly_goal_summary() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_my_weekly_goal_summary() TO authenticated;
REVOKE ALL ON FUNCTION public.set_listening_history_completed_at() FROM public, anon, authenticated;

COMMIT;
