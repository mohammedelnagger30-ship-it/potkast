BEGIN;

CREATE TABLE IF NOT EXISTS public.episode_learning_reviews (
  episode_id uuid PRIMARY KEY REFERENCES public.episodes(id) ON DELETE CASCADE,
  key_point_1 text NOT NULL CHECK (length(btrim(key_point_1)) > 0),
  key_point_2 text NOT NULL CHECK (length(btrim(key_point_2)) > 0),
  key_point_3 text NOT NULL CHECK (length(btrim(key_point_3)) > 0),
  practical_idea text NOT NULL CHECK (length(btrim(practical_idea)) > 0),
  reflection_question text NOT NULL CHECK (length(btrim(reflection_question)) > 0),
  question_1 text NOT NULL CHECK (length(btrim(question_1)) > 0),
  options_1 text[] NOT NULL CHECK (
    cardinality(options_1) = 4
    AND options_1[1] IS NOT NULL AND length(btrim(options_1[1])) > 0
    AND options_1[2] IS NOT NULL AND length(btrim(options_1[2])) > 0
    AND options_1[3] IS NOT NULL AND length(btrim(options_1[3])) > 0
    AND options_1[4] IS NOT NULL AND length(btrim(options_1[4])) > 0
    AND array_to_string(options_1, '') <> ''
  ),
  correct_option_1 smallint NOT NULL CHECK (correct_option_1 BETWEEN 1 AND 4),
  explanation_1 text NOT NULL CHECK (length(btrim(explanation_1)) > 0),
  question_2 text NOT NULL CHECK (length(btrim(question_2)) > 0),
  options_2 text[] NOT NULL CHECK (
    cardinality(options_2) = 4
    AND options_2[1] IS NOT NULL AND length(btrim(options_2[1])) > 0
    AND options_2[2] IS NOT NULL AND length(btrim(options_2[2])) > 0
    AND options_2[3] IS NOT NULL AND length(btrim(options_2[3])) > 0
    AND options_2[4] IS NOT NULL AND length(btrim(options_2[4])) > 0
    AND array_to_string(options_2, '') <> ''
  ),
  correct_option_2 smallint NOT NULL CHECK (correct_option_2 BETWEEN 1 AND 4),
  explanation_2 text NOT NULL CHECK (length(btrim(explanation_2)) > 0),
  question_3 text NOT NULL CHECK (length(btrim(question_3)) > 0),
  options_3 text[] NOT NULL CHECK (
    cardinality(options_3) = 4
    AND options_3[1] IS NOT NULL AND length(btrim(options_3[1])) > 0
    AND options_3[2] IS NOT NULL AND length(btrim(options_3[2])) > 0
    AND options_3[3] IS NOT NULL AND length(btrim(options_3[3])) > 0
    AND options_3[4] IS NOT NULL AND length(btrim(options_3[4])) > 0
    AND array_to_string(options_3, '') <> ''
  ),
  correct_option_3 smallint NOT NULL CHECK (correct_option_3 BETWEEN 1 AND 4),
  explanation_3 text NOT NULL CHECK (length(btrim(explanation_3)) > 0),
  source_label text NOT NULL CHECK (length(btrim(source_label)) > 0),
  source_url text NOT NULL CHECK (source_url ~ '^https://[^[:space:]/]+([/?#].*)?$'),
  completion_threshold smallint NOT NULL DEFAULT 90
    CHECK (completion_threshold BETWEEN 50 AND 100),
  is_published boolean NOT NULL DEFAULT false,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.episode_learning_reviews ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_published_episode_reviews_anon" ON public.episode_learning_reviews;
CREATE POLICY "read_published_episode_reviews_anon"
  ON public.episode_learning_reviews
  FOR SELECT TO anon
  USING (is_published);

DROP POLICY IF EXISTS "read_episode_reviews_authenticated" ON public.episode_learning_reviews;
CREATE POLICY "read_episode_reviews_authenticated"
  ON public.episode_learning_reviews
  FOR SELECT TO authenticated
  USING (is_published OR public.admin_is_admin());

DROP POLICY IF EXISTS "admin_manage_episode_reviews" ON public.episode_learning_reviews;
CREATE POLICY "admin_manage_episode_reviews"
  ON public.episode_learning_reviews
  FOR ALL TO authenticated
  USING (public.admin_is_admin())
  WITH CHECK (public.admin_is_admin());

GRANT SELECT ON TABLE public.episode_learning_reviews TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.episode_learning_reviews TO authenticated;

COMMIT;
