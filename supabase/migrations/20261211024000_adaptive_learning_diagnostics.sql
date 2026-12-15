BEGIN;

CREATE TABLE IF NOT EXISTS public.user_learning_diagnostics (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  interests text[] NOT NULL DEFAULT '{}',
  level text NOT NULL CHECK (level IN ('beginner', 'intermediate', 'advanced')),
  score integer NOT NULL CHECK (score BETWEEN 0 AND 6),
  source text NOT NULL CHECK (source IN ('published_review', 'self_assessment')),
  recommended_path_id uuid REFERENCES public.learning_paths(id) ON DELETE SET NULL,
  completed_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.user_learning_diagnostics ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.user_learning_diagnostics FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_learning_diagnostics TO authenticated;

DROP POLICY IF EXISTS "users_manage_own_learning_diagnostic" ON public.user_learning_diagnostics;
CREATE POLICY "users_manage_own_learning_diagnostic"
  ON public.user_learning_diagnostics
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE TABLE IF NOT EXISTS public.user_learning_step_feedback (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  step_id uuid NOT NULL REFERENCES public.learning_path_steps(id) ON DELETE CASCADE,
  status text NOT NULL CHECK (status IN ('known', 'unclear')),
  progress_added boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, step_id)
);

ALTER TABLE public.user_learning_step_feedback ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.user_learning_step_feedback FROM anon, authenticated;
GRANT SELECT ON TABLE public.user_learning_step_feedback TO authenticated;

DROP POLICY IF EXISTS "users_read_own_learning_step_feedback" ON public.user_learning_step_feedback;
CREATE POLICY "users_read_own_learning_step_feedback"
  ON public.user_learning_step_feedback
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

CREATE OR REPLACE FUNCTION public.set_my_learning_step_feedback(
  p_step_id uuid,
  p_status text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $fn$
DECLARE
  v_user uuid := auth.uid();
  v_step public.learning_path_steps;
  v_feedback public.user_learning_step_feedback;
  v_has_feedback boolean := false;
  v_has_progress boolean := false;
  v_progress_added boolean := false;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING errcode = '42501';
  END IF;

  IF p_status IS NULL OR p_status NOT IN ('known', 'unclear', 'clear') THEN
    RAISE EXCEPTION 'حالة مراجعة غير صالحة' USING errcode = '22023';
  END IF;

  SELECT * INTO v_step
  FROM public.learning_path_steps
  WHERE id = p_step_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'الخطوة غير موجودة' USING errcode = 'P0002';
  END IF;

  PERFORM 1
  FROM public.user_path_enrollments e
  WHERE e.user_id = v_user AND e.path_id = v_step.path_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'يجب التسجيل في المسار أولاً' USING errcode = '42501';
  END IF;

  SELECT * INTO v_feedback
  FROM public.user_learning_step_feedback
  WHERE user_id = v_user AND step_id = p_step_id;
  v_has_feedback := FOUND;

  IF p_status = 'clear' THEN
    IF NOT v_has_feedback THEN
      RETURN jsonb_build_object('success', true, 'status', 'clear', 'changed', false);
    END IF;

    IF v_feedback.status = 'known' AND v_feedback.progress_added
      AND NOT EXISTS (
        SELECT 1
        FROM public.learning_path_steps next_step
        JOIN public.user_path_step_progress progress
          ON progress.user_id = v_user AND progress.step_id = next_step.id
        WHERE next_step.path_id = v_step.path_id
          AND next_step.step_order > v_step.step_order
      )
    THEN
      DELETE FROM public.user_path_step_progress
      WHERE user_id = v_user AND step_id = p_step_id;
    END IF;

    DELETE FROM public.user_learning_step_feedback
    WHERE user_id = v_user AND step_id = p_step_id;
    RETURN jsonb_build_object('success', true, 'status', 'clear', 'changed', true);
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.learning_path_steps previous_step
    WHERE previous_step.path_id = v_step.path_id
      AND previous_step.step_order < v_step.step_order
      AND NOT EXISTS (
        SELECT 1
        FROM public.user_path_step_progress progress
        WHERE progress.user_id = v_user AND progress.step_id = previous_step.id
      )
  ) THEN
    RAISE EXCEPTION 'أكمل الخطوات السابقة أولاً' USING errcode = '23514';
  END IF;

  IF p_status = 'known' THEN
    IF v_step.step_type NOT IN ('tip', 'reflection') THEN
      RAISE EXCEPTION 'يمكن تخطي الشروحات والنصائح فقط' USING errcode = '23514';
    END IF;

    SELECT EXISTS (
      SELECT 1
      FROM public.user_path_step_progress
      WHERE user_id = v_user AND step_id = p_step_id
    ) INTO v_has_progress;

    IF NOT v_has_progress THEN
      INSERT INTO public.user_path_step_progress (user_id, step_id, completed_at)
      VALUES (v_user, p_step_id, now());
      v_progress_added := true;
    END IF;

    INSERT INTO public.user_learning_step_feedback AS current_feedback
      (user_id, step_id, status, progress_added, updated_at)
    VALUES (v_user, p_step_id, 'known', v_progress_added, now())
    ON CONFLICT (user_id, step_id) DO UPDATE
      SET status = 'known',
          progress_added = current_feedback.progress_added OR excluded.progress_added,
          updated_at = now();
  ELSE
    INSERT INTO public.user_learning_step_feedback (user_id, step_id, status, progress_added, updated_at)
    VALUES (
      v_user,
      p_step_id,
      'unclear',
      CASE WHEN v_has_feedback THEN v_feedback.progress_added ELSE false END,
      now()
    )
    ON CONFLICT (user_id, step_id) DO UPDATE
      SET status = 'unclear',
          updated_at = now();
  END IF;

  RETURN jsonb_build_object('success', true, 'status', p_status, 'changed', true);
END;
$fn$;

REVOKE ALL ON FUNCTION public.set_my_learning_step_feedback(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_my_learning_step_feedback(uuid, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.complete_learning_step(p_step_id uuid, p_completed boolean)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $fn$
DECLARE
  v_user uuid := auth.uid();
  v_step public.learning_path_steps;
  v_enrollment_id uuid;
  v_rows integer := 0;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING errcode = '42501';
  END IF;

  SELECT * INTO v_step
  FROM public.learning_path_steps
  WHERE id = p_step_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'الخطوة غير موجودة' USING errcode = 'P0002';
  END IF;

  SELECT e.id INTO v_enrollment_id
  FROM public.user_path_enrollments e
  WHERE e.user_id = v_user AND e.path_id = v_step.path_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'يجب التسجيل في المسار أولاً' USING errcode = '42501';
  END IF;

  IF coalesce(p_completed, false) THEN
    IF EXISTS (
      SELECT 1
      FROM public.learning_path_steps previous_step
      WHERE previous_step.path_id = v_step.path_id
        AND previous_step.step_order < v_step.step_order
        AND NOT EXISTS (
          SELECT 1
          FROM public.user_path_step_progress progress
          WHERE progress.user_id = v_user AND progress.step_id = previous_step.id
        )
    ) THEN
      RAISE EXCEPTION 'أكمل الخطوات السابقة أولاً' USING errcode = '23514';
    END IF;

    INSERT INTO public.user_path_step_progress (user_id, step_id, completed_at)
    VALUES (v_user, p_step_id, now())
    ON CONFLICT (user_id, step_id) DO NOTHING;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows > 0 AND coalesce(v_step.xp_reward, 0) > 0 THEN
      PERFORM public.award_xp_trusted(
        v_user, v_step.xp_reward, 'learning_step', p_step_id, p_step_id::text,
        coalesce(v_step.title, 'خطوة تعليمية'), 'إكمال خطوة في مسار تعلّمي',
        'learning_step:' || v_user::text || ':' || p_step_id::text
      );
    END IF;
  ELSE
    IF EXISTS (
      SELECT 1
      FROM public.learning_path_steps next_step
      JOIN public.user_path_step_progress progress
        ON progress.step_id = next_step.id AND progress.user_id = v_user
      WHERE next_step.path_id = v_step.path_id
        AND next_step.step_order > v_step.step_order
    ) THEN
      RAISE EXCEPTION 'لا يمكن إلغاء خطوة بعد إكمال خطوات تالية' USING errcode = '23514';
    END IF;

    DELETE FROM public.user_path_step_progress
    WHERE user_id = v_user AND step_id = p_step_id;
    DELETE FROM public.user_learning_step_feedback
    WHERE user_id = v_user AND step_id = p_step_id;
  END IF;

  RETURN jsonb_build_object('success', true, 'completed', coalesce(p_completed, false));
END;
$fn$;

REVOKE ALL ON FUNCTION public.complete_learning_step(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_learning_step(uuid, boolean) TO authenticated;

COMMIT;
