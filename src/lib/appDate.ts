import { supabase } from '@/lib/supabase';

/**
 * One day boundary for the whole app. UTC was used before, which made streaks,
 * daily missions, tips and the wheel flip in the middle of the evening for
 * users west of UTC. Every screen now uses the device timezone, and the same
 * value is mirrored to notification_settings.timezone so the database RPCs
 * compute the identical day key.
 */
export function appTimezone(): string {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
  } catch {
    return 'UTC';
  }
}

export function localDateKey(date: Date | number = new Date(), timezone = appTimezone()): string {
  const d = date instanceof Date ? date : new Date(date);
  if (Number.isNaN(d.getTime())) return '';
  try {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: timezone,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(d);
  } catch {
    return d.toISOString().split('T')[0];
  }
}

export function localDateKeyFromIso(iso: string | null | undefined, timezone = appTimezone()): string {
  if (!iso) return '';
  return localDateKey(new Date(iso), timezone);
}

export function previousLocalDateKey(date: Date | number = new Date(), timezone = appTimezone()): string {
  const d = date instanceof Date ? new Date(date.getTime()) : new Date(date);
  d.setDate(d.getDate() - 1);
  return localDateKey(d, timezone);
}

/** Persist the device timezone once per signed-in session so DB day logic agrees with the UI. */
export async function syncMyTimezone(): Promise<void> {
  const timezone = appTimezone();
  const { error } = await supabase.rpc('sync_my_timezone', { p_timezone: timezone });
  if (error) throw new Error(error.message);
}
