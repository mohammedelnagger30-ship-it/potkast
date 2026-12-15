BEGIN;

ALTER TABLE public.notification_settings
  ADD COLUMN IF NOT EXISTS paused_until timestamptz,
  ADD COLUMN IF NOT EXISTS snooze_until timestamptz,
  ADD COLUMN IF NOT EXISTS flexible_reminders boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS flexible_window_minutes integer NOT NULL DEFAULT 60;

ALTER TABLE public.notification_settings
  DROP CONSTRAINT IF EXISTS notification_settings_flexible_window_check;
ALTER TABLE public.notification_settings
  ADD CONSTRAINT notification_settings_flexible_window_check
  CHECK (flexible_window_minutes BETWEEN 15 AND 240);

CREATE INDEX IF NOT EXISTS idx_notification_settings_smart_controls
  ON public.notification_settings (paused_until, snooze_until)
  WHERE push_enabled;

COMMIT;
