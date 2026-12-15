CREATE OR REPLACE FUNCTION public.get_my_weekly_progress_report()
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
  v_current_week_start date;
  v_week_start date;
  v_week_end date;
  v_start_at timestamptz;
  v_end_at timestamptz;
  v_listening_seconds bigint := 0;
  v_top_episode jsonb := NULL;
  v_completed_missions jsonb := '[]'::jsonb;
  v_journal_entries integer := 0;
  v_episode_notes integer := 0;
  v_learning_paths jsonb := '[]'::jsonb;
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
  v_current_week_start := v_today - extract(isodow FROM v_today)::integer + 1;
  v_week_start := v_current_week_start - 7;
  v_week_end := v_current_week_start;
  v_start_at := v_week_start::timestamp AT TIME ZONE v_timezone;
  v_end_at := v_week_end::timestamp AT TIME ZONE v_timezone;

  SELECT coalesce(sum(greatest(s.seconds, 0)), 0)
  INTO v_listening_seconds
  FROM public.listening_sessions s
  WHERE s.user_id = v_user
    AND s.seconds > 0
    AND s.created_at >= v_start_at
    AND s.created_at < v_end_at;

  SELECT jsonb_build_object(
    'title', e.title,
    'podcastTitle', p.title,
    'seconds', listened.seconds
  )
  INTO v_top_episode
  FROM (
    SELECT s.episode_id, sum(greatest(s.seconds, 0)) AS seconds
    FROM public.listening_sessions s
    WHERE s.user_id = v_user
      AND s.episode_id IS NOT NULL
      AND s.seconds > 0
      AND s.created_at >= v_start_at
      AND s.created_at < v_end_at
    GROUP BY s.episode_id
    ORDER BY sum(greatest(s.seconds, 0)) DESC, max(s.created_at) DESC
    LIMIT 1
  ) listened
  JOIN public.episodes e ON e.id = listened.episode_id
  LEFT JOIN public.podcasts p ON p.id = e.podcast_id;

  SELECT coalesce(
    jsonb_agg(m.title ORDER BY um.completed_at DESC),
    '[]'::jsonb
  )
  INTO v_completed_missions
  FROM public.user_missions um
  JOIN public.missions m ON m.id = um.mission_id
  WHERE um.user_id = v_user
    AND um.status = 'completed'
    AND um.completed_at >= v_start_at
    AND um.completed_at < v_end_at;

  SELECT count(*)::integer
  INTO v_journal_entries
  FROM public.journal_entries j
  WHERE j.user_id = v_user
    AND j.entry_date >= v_week_start
    AND j.entry_date < v_week_end;

  SELECT count(*)::integer
  INTO v_episode_notes
  FROM public.episode_notes n
  WHERE n.user_id = v_user
    AND n.created_at >= v_start_at
    AND n.created_at < v_end_at;

  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'title', p.title,
        'stepsCompletedThisWeek', coalesce(progress.steps_completed_this_week, 0),
        'completedSteps', coalesce(progress.completed_steps, 0),
        'totalSteps', coalesce(step_totals.total_steps, 0)
      )
      ORDER BY p.title
    ),
    '[]'::jsonb
  )
  INTO v_learning_paths
  FROM public.user_path_enrollments enrollment
  JOIN public.learning_paths p ON p.id = enrollment.path_id
  LEFT JOIN LATERAL (
    SELECT
      count(*) FILTER (
        WHERE progress.completed_at >= v_start_at
          AND progress.completed_at < v_end_at
      )::integer AS steps_completed_this_week,
      count(*)::integer AS completed_steps
    FROM public.user_path_step_progress progress
    JOIN public.learning_path_steps step ON step.id = progress.step_id
    WHERE progress.user_id = v_user
      AND step.path_id = p.id
  ) progress ON true
  LEFT JOIN LATERAL (
    SELECT count(*)::integer AS total_steps
    FROM public.learning_path_steps step
    WHERE step.path_id = p.id
  ) step_totals ON true
  WHERE enrollment.user_id = v_user
    AND enrollment.enrolled_at < v_end_at
    AND (enrollment.completed_at IS NULL OR enrollment.completed_at >= v_start_at)
    AND EXISTS (
      SELECT 1
      FROM public.learning_path_steps step
      WHERE step.path_id = p.id
    );

  RETURN jsonb_build_object(
    'success', true,
    'weekStart', v_week_start::text,
    'weekEnd', (v_week_end - 1)::text,
    'listeningSeconds', v_listening_seconds,
    'topEpisode', v_top_episode,
    'completedMissions', v_completed_missions,
    'journalEntriesCount', v_journal_entries,
    'episodeNotesCount', v_episode_notes,
    'learningPaths', v_learning_paths
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_my_weekly_progress_report() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_my_weekly_progress_report() TO authenticated;
