BEGIN;

CREATE TABLE IF NOT EXISTS public.recommendation_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  item_type text NOT NULL CHECK (item_type IN ('episode', 'host')),
  item_id text NOT NULL CHECK (length(btrim(item_id)) > 0),
  reason text NOT NULL DEFAULT 'not_interested'
    CHECK (reason IN ('not_interested', 'already_know', 'wrong_topic')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, item_type, item_id)
);

ALTER TABLE public.recommendation_feedback ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_manage_own_recommendation_feedback"
  ON public.recommendation_feedback;
CREATE POLICY "users_manage_own_recommendation_feedback"
  ON public.recommendation_feedback
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_recommendation_feedback_user
  ON public.recommendation_feedback (user_id, created_at DESC);

GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.recommendation_feedback TO authenticated;

COMMIT;
