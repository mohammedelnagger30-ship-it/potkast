BEGIN;

CREATE TABLE IF NOT EXISTS public.episode_review_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  episode_id uuid NOT NULL REFERENCES public.episodes(id) ON DELETE CASCADE,
  score smallint NOT NULL CHECK (score BETWEEN 0 AND 3),
  answers smallint[] NOT NULL
    CHECK (cardinality(answers) = 3 AND answers[1] BETWEEN 1 AND 4 AND answers[2] BETWEEN 1 AND 4 AND answers[3] BETWEEN 1 AND 4),
  reflection_answer text,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.episode_review_attempts ADD COLUMN IF NOT EXISTS reflection_answer text;

ALTER TABLE public.episode_review_attempts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_manage_own_episode_review_attempts"
  ON public.episode_review_attempts;
CREATE POLICY "users_manage_own_episode_review_attempts"
  ON public.episode_review_attempts
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_episode_review_attempts_user
  ON public.episode_review_attempts (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_episode_review_attempts_episode
  ON public.episode_review_attempts (episode_id);

GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.episode_review_attempts TO authenticated;

CREATE TABLE IF NOT EXISTS public.guided_learning_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  planned_minutes integer NOT NULL CHECK (planned_minutes BETWEEN 10 AND 180),
  episode_id uuid REFERENCES public.episodes(id) ON DELETE SET NULL,
  mission_id uuid REFERENCES public.missions(id) ON DELETE SET NULL,
  path_id uuid REFERENCES public.learning_paths(id) ON DELETE SET NULL,
  reflection_prompt text NOT NULL CHECK (length(btrim(reflection_prompt)) BETWEEN 3 AND 1000),
  planned_payload jsonb NOT NULL DEFAULT '{}'::jsonb
    CHECK (jsonb_typeof(planned_payload) = 'object'),
  status text NOT NULL DEFAULT 'planned'
    CHECK (status IN ('planned', 'started', 'completed', 'skipped')),
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.guided_learning_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_manage_own_guided_learning_sessions"
  ON public.guided_learning_sessions;
CREATE POLICY "users_manage_own_guided_learning_sessions"
  ON public.guided_learning_sessions
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_guided_learning_sessions_user
  ON public.guided_learning_sessions (user_id, created_at DESC);

GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.guided_learning_sessions TO authenticated;

COMMIT;
