BEGIN;

CREATE TABLE IF NOT EXISTS public.episode_transcript_segments (
  episode_id uuid NOT NULL REFERENCES public.episodes(id) ON DELETE CASCADE,
  start_ms integer NOT NULL CHECK (start_ms >= 0),
  end_ms integer NOT NULL CHECK (end_ms > start_ms),
  content text NOT NULL CHECK (length(btrim(content)) BETWEEN 1 AND 3000),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (episode_id, start_ms)
);

ALTER TABLE public.episode_transcript_segments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read_episode_transcript_segments"
  ON public.episode_transcript_segments;
CREATE POLICY "read_episode_transcript_segments"
  ON public.episode_transcript_segments
  FOR SELECT TO anon, authenticated
  USING (true);

GRANT SELECT ON public.episode_transcript_segments TO anon, authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.episode_transcript_segments
  FROM anon, authenticated;

CREATE INDEX IF NOT EXISTS idx_episode_transcript_search
  ON public.episode_transcript_segments
  USING gin (to_tsvector('simple', content));

CREATE OR REPLACE FUNCTION public.admin_replace_episode_transcript(
  p_episode_id uuid,
  p_segments jsonb
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_duration_seconds integer;
  v_inserted_count integer;
BEGIN
  IF NOT coalesce(public.admin_is_admin(), false) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  SELECT e.duration_seconds
    INTO v_duration_seconds
    FROM public.episodes e
    WHERE e.id = p_episode_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Episode not found' USING ERRCODE = 'P0002';
  END IF;

  IF p_segments IS NULL OR jsonb_typeof(p_segments) <> 'array' THEN
    RAISE EXCEPTION 'Transcript must be a JSON array';
  END IF;

  IF jsonb_array_length(p_segments) > 30000 THEN
    RAISE EXCEPTION 'Transcript must contain at most 30000 segments';
  END IF;

  IF EXISTS (
    SELECT 1
      FROM jsonb_to_recordset(p_segments) AS segment(
        start_ms integer,
        end_ms integer,
        content text
      )
      WHERE segment.start_ms IS NULL
        OR segment.end_ms IS NULL
        OR segment.start_ms < 0
        OR segment.end_ms <= segment.start_ms
        OR segment.content IS NULL
        OR length(btrim(segment.content)) NOT BETWEEN 1 AND 3000
        OR (
          v_duration_seconds > 0
          AND segment.end_ms::bigint > v_duration_seconds::bigint * 1000
        )
  ) THEN
    RAISE EXCEPTION 'Transcript contains invalid segments';
  END IF;

  DELETE FROM public.episode_transcript_segments
    WHERE episode_id = p_episode_id;

  INSERT INTO public.episode_transcript_segments (
    episode_id,
    start_ms,
    end_ms,
    content
  )
  SELECT
    p_episode_id,
    segment.start_ms,
    segment.end_ms,
    btrim(segment.content)
  FROM jsonb_to_recordset(p_segments) AS segment(
    start_ms integer,
    end_ms integer,
    content text
  );

  GET DIAGNOSTICS v_inserted_count = ROW_COUNT;
  RETURN v_inserted_count;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_replace_episode_transcript(uuid, jsonb)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_replace_episode_transcript(uuid, jsonb)
  TO authenticated;

CREATE TABLE IF NOT EXISTS public.user_player_state (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  snapshot jsonb NOT NULL CHECK (jsonb_typeof(snapshot) = 'object'),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.user_player_state ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_player_state" ON public.user_player_state;
CREATE POLICY "select_own_player_state"
  ON public.user_player_state
  FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_player_state" ON public.user_player_state;
CREATE POLICY "insert_own_player_state"
  ON public.user_player_state
  FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_player_state" ON public.user_player_state;
CREATE POLICY "update_own_player_state"
  ON public.user_player_state
  FOR UPDATE TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_player_state" ON public.user_player_state;
CREATE POLICY "delete_own_player_state"
  ON public.user_player_state
  FOR DELETE TO authenticated
  USING (auth.uid() = user_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_player_state TO authenticated;

COMMIT;
