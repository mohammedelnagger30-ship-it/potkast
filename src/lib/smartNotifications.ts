export interface SmartNotificationPreferences {
  paused_until?: string | null;
  snooze_until?: string | null;
  flexible_reminders?: boolean | null;
  flexible_window_minutes?: number | null;
  reminder_time?: string | null;
}

export function reminderMinutes(value: string | null | undefined): number {
  const match = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(value || '');
  if (!match) return 8 * 60;
  return Number(match[1]) * 60 + Number(match[2]);
}

export function isNotificationPaused(
  preferences: SmartNotificationPreferences,
  now = new Date(),
): boolean {
  const deadlines = [preferences.paused_until, preferences.snooze_until]
    .filter((value): value is string => typeof value === 'string' && value.length > 0)
    .map((value) => Date.parse(value))
    .filter((value) => Number.isFinite(value));
  return deadlines.some((deadline) => deadline > now.getTime());
}

export function isReminderDue(
  preferences: SmartNotificationPreferences,
  localMinutes: number,
  now = new Date(),
): boolean {
  if (isNotificationPaused(preferences, now)) return false;
  const base = reminderMinutes(preferences.reminder_time);
  const window = Math.min(
    240,
    Math.max(15, Number(preferences.flexible_window_minutes) || 60),
  );
  if (preferences.flexible_reminders === false) {
    return localMinutes >= base && localMinutes < base + 15;
  }
  return localMinutes >= base && localMinutes <= base + window;
}
