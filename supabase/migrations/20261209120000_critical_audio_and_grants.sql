-- Critical production fixes (2026-12-09)
-- ============================================================================
-- 1) 1,751 episodes still pointed at http://app.mixfm-sa.com and 101 at
--    http://dts.podtrac.com. Both hosts answer 206 Partial Content over TLS,
--    but on the https web app those URLs are blocked as mixed content and in
--    the Android WebView they are blocked as cleartext (see
--    res/xml/network_security_config.xml). Playback failed with no visible
--    reason. Upgrade the stored URLs in one idempotent pass.
-- 2) service_role had no SQL privileges on most public tables (PostgREST
--    returned 42501 for profiles, user_stats, user_missions, tips, missions,
--    learning_paths, favorites, journal_entries, ...). The daily-digest Edge
--    Function runs as service_role and could not read the very tables it needs.
-- 3) Seed app_secrets.cron_secret from the app.cron_secret GUC when the owner
--    has set it, so trigger_daily_digest() can authenticate against the Edge
--    Function. If the GUC is not set this is a no-op and the deploy checklist
--    must insert the value manually.
--
-- Safe to re-run.
-- ============================================================================

BEGIN;

-- 1) HTTPS audio URLs -------------------------------------------------------
UPDATE public.episodes
SET audio_url = regexp_replace(audio_url, '^http://', 'https://')
WHERE audio_url ~ '^http://';

-- Anything left with a malformed audio URL is visible here, not hidden.
DO $$
DECLARE
  v_insecure integer;
BEGIN
  SELECT count(*) INTO v_insecure
  FROM public.episodes
  WHERE audio_url ~ '^http://';

  IF v_insecure > 0 THEN
    RAISE WARNING 'Still % episodes with an http:// audio_url', v_insecure;
  END IF;
END;
$$;

-- 2) service_role privileges ------------------------------------------------
-- RLS still governs row visibility; these grants only restore the role's
-- ability to reach the tables at all. The edge function uses the service key.
GRANT USAGE ON SCHEMA public TO service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public TO service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT ALL ON SEQUENCES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT ALL ON ROUTINES TO service_role;

-- 3) Cron secret hand-off ---------------------------------------------------
INSERT INTO public.app_secrets (name, value)
SELECT 'cron_secret', current_setting('app.cron_secret')
WHERE current_setting('app.cron_secret', true) IS NOT NULL
  AND btrim(current_setting('app.cron_secret', true)) <> ''
  AND NOT EXISTS (SELECT 1 FROM public.app_secrets WHERE name = 'cron_secret');

COMMIT;

-- Verification (run after the transaction) ----------------------------------
-- Expect 0:
SELECT count(*) AS insecure_audio_urls
FROM public.episodes
WHERE audio_url ~ '^http://';

-- Expect every row to be true:
SELECT
  has_table_privilege('service_role', 'public.profiles', 'SELECT')       AS profiles,
  has_table_privilege('service_role', 'public.user_stats', 'SELECT')     AS user_stats,
  has_table_privilege('service_role', 'public.tips', 'SELECT')           AS tips,
  has_table_privilege('service_role', 'public.user_missions', 'SELECT')  AS user_missions,
  has_table_privilege('service_role', 'public.learning_paths', 'SELECT') AS learning_paths;

-- Expect 1 row once the secret is configured (deploy checklist step):
SELECT name, updated_at FROM public.app_secrets WHERE name = 'cron_secret';
