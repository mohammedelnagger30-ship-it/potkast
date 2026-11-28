import type { NotificationType } from '@/lib/notifications';

/**
 * One place for the wording and destination of every client-generated
 * notification. The server producers (daily-digest and the SQL triggers) use
 * the same wording in their own runtime — keep both in sync.
 *
 * Rules:
 * - The title says what happened, without filler or "test" wording.
 * - The body contains only facts the app can prove (version, count, name...).
 * - The link always points to the screen where the user can act on it.
 */

export interface NotificationCopy {
  title: string;
  body: string;
  link: string;
}

export const NOTIFICATION_LINKS: Record<NotificationType, string> = {
  tip: '/',
  reminder: '/missions',
  streak_lost: '/missions',
  mission_assigned: '/missions',
  mission_completed: '/missions',
  achievement: '/achievements',
  new_episode: '/podcasts',
  app_update: '/updates',
  admin: '/notifications',
};

export function appUpdateCopy(version: string): NotificationCopy {
  const safeVersion = version.trim() || 'جديدة';
  return {
    title: `تحديث سدى — النسخة ${safeVersion}`,
    body: `توفرت النسخة ${safeVersion} من سدى. افتح صفحة التحديثات لتنزيلها وتثبيتها.`,
    link: NOTIFICATION_LINKS.app_update,
  };
}

/** Arabic plural form for a factual count used inside notification bodies. */
export function countNoun(count: number, single: string, dual: string, plural: string): string {
  const n = Math.max(0, Math.floor(count));
  if (n === 1) return `1 ${single}`;
  if (n === 2) return `2 ${dual}`;
  if (n >= 3 && n <= 10) return `${n} ${plural}`;
  return `${n} ${single}`;
}
