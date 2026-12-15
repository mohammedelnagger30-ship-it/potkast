ALTER TABLE public.episodes
  ADD COLUMN IF NOT EXISTS intro_end_seconds integer,
  ADD COLUMN IF NOT EXISTS outro_start_seconds integer;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'episodes_intro_end_seconds_range'
      AND conrelid = 'public.episodes'::regclass
  ) THEN
    ALTER TABLE public.episodes
      ADD CONSTRAINT episodes_intro_end_seconds_range
      CHECK (
        intro_end_seconds IS NULL
        OR (
          intro_end_seconds >= 0
          AND (duration_seconds <= 0 OR intro_end_seconds < duration_seconds)
        )
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'episodes_outro_start_seconds_range'
      AND conrelid = 'public.episodes'::regclass
  ) THEN
    ALTER TABLE public.episodes
      ADD CONSTRAINT episodes_outro_start_seconds_range
      CHECK (
        outro_start_seconds IS NULL
        OR (
          outro_start_seconds >= 0
          AND (duration_seconds <= 0 OR outro_start_seconds < duration_seconds)
        )
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'episodes_skip_markers_order'
      AND conrelid = 'public.episodes'::regclass
  ) THEN
    ALTER TABLE public.episodes
      ADD CONSTRAINT episodes_skip_markers_order
      CHECK (
        intro_end_seconds IS NULL
        OR outro_start_seconds IS NULL
        OR intro_end_seconds < outro_start_seconds
      );
  END IF;
END;
$$;
