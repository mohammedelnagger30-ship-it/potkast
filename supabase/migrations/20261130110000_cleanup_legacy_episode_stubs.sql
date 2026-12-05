-- Remove the temporary episode placeholders created by
-- 20261125140100_seed_legacy_episode_stubs.sql.
--
-- Every historical migration has now run, so the placeholders are no longer
-- needed. Deleting them makes the linked FKs behave the way they would have on
-- a database that never had these legacy episodes:
--   * learning_path_steps.linked_episode_id -> NULL (ON DELETE SET NULL)
--   * missions.linked_episode_id            -> NULL (ON DELETE SET NULL)
--   * episode_credits rows                  -> deleted (ON DELETE CASCADE)
--
-- The marker is the audio_url used only by the stub migration.

BEGIN;

DELETE FROM episodes WHERE audio_url = '__legacy_stub__';

COMMIT;
