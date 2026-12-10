/** Highest level with a defined title/progress band. */
export const MAX_LEVEL = 20;

export function levelFromXp(xp: number): number {
  const safeXp = Math.max(0, Math.floor(xp || 0));
  // One source of truth: every surface caps at the same final level.
  return Math.min(MAX_LEVEL, Math.floor(Math.sqrt(safeXp / 50)) + 1);
}

export function xpForLevel(level: number): number {
  const capped = Math.min(MAX_LEVEL, Math.max(1, Math.floor(level)));
  return Math.pow(capped - 1, 2) * 50;
}

export function xpProgressInLevel(xp: number): { current: number; needed: number; percent: number } {
  const level = levelFromXp(xp);
  if (level >= MAX_LEVEL) {
    // Points still count after the cap, but there is no next level to show.
    return { current: 1, needed: 1, percent: 100 };
  }
  const levelStart = xpForLevel(level);
  const nextLevel = xpForLevel(level + 1);
  const needed = nextLevel - levelStart;
  const current = Math.max(0, xp - levelStart);
  return {
    current,
    needed,
    percent: Math.min((current / needed) * 100, 100),
  };
}

export interface LevelInfo {
  level: number;
  title: string;
  color: string;
}

const levelTitles: { level: number; title: string; color: string }[] = [
  { level: 1, title: 'مبتدئ', color: '#94A3B8' },
  { level: 2, title: 'مبتدئ', color: '#94A3B8' },
  { level: 3, title: 'مبتدئ', color: '#94A3B8' },
  { level: 4, title: 'متعلم', color: '#0EA5E9' },
  { level: 5, title: 'متعلم', color: '#0EA5E9' },
  { level: 6, title: 'متعلم', color: '#0EA5E9' },
  { level: 7, title: 'ممارس', color: '#10B981' },
  { level: 8, title: 'ممارس', color: '#10B981' },
  { level: 9, title: 'ممارس', color: '#10B981' },
  { level: 10, title: 'ملتزم', color: '#D4A017' },
  { level: 11, title: 'ملتزم', color: '#D4A017' },
  { level: 12, title: 'ملتزم', color: '#D4A017' },
  { level: 13, title: 'متقدم', color: '#F97316' },
  { level: 14, title: 'متقدم', color: '#F97316' },
  { level: 15, title: 'متقدم', color: '#F97316' },
  { level: 16, title: 'خبير', color: '#EF4444' },
  { level: 17, title: 'خبير', color: '#EF4444' },
  { level: 18, title: 'خبير', color: '#EF4444' },
  { level: 19, title: 'مرشد', color: '#8B5CF6' },
  { level: 20, title: 'ماستر', color: '#F59E0B' },
];

export function getLevelInfo(xp: number): LevelInfo {
  const level = levelFromXp(xp);
  const info = levelTitles[level - 1] || levelTitles[levelTitles.length - 1];
  return { level, title: info.title, color: info.color };
}

export interface Achievement {
  id: string;
  label: string;
  icon: string;
  unlocked: boolean;
  threshold: number;
  metric: 'missions' | 'streak' | 'xp' | 'podcasts';
}

export const achievementDefs: Omit<Achievement, 'unlocked'>[] = [
  { id: 'first_step', label: 'أول خطوة', icon: 'footprints', threshold: 1, metric: 'missions' },
  { id: 'streak_7', label: '7 أيام متتالية', icon: 'flame', threshold: 7, metric: 'streak' },
  { id: 'reader', label: 'قارئ نشط', icon: 'book-open', threshold: 5, metric: 'missions' },
  { id: 'disciplined', label: 'منضبط', icon: 'check-circle', threshold: 15, metric: 'missions' },
  { id: 'inspired', label: 'ملهم', icon: 'sparkles', threshold: 300, metric: 'xp' },
  { id: 'pro', label: 'محترف', icon: 'award', threshold: 1000, metric: 'xp' },
  { id: 'streak_30', label: '30 يوماً', icon: 'trophy', threshold: 30, metric: 'streak' },
  { id: 'listener', label: 'مستمع مميز', icon: 'mic', threshold: 10, metric: 'podcasts' },
  { id: 'missions_50', label: '50 مهمة', icon: 'target', threshold: 50, metric: 'missions' },
  { id: 'missions_100', label: '100 مهمة', icon: 'medal', threshold: 100, metric: 'missions' },
  { id: 'streak_14', label: '14 يوماً', icon: 'zap', threshold: 14, metric: 'streak' },
  { id: 'xp_5000', label: 'خبير', icon: 'crown', threshold: 5000, metric: 'xp' },
  { id: 'podcasts_25', label: '25 حلقة', icon: 'headphones', threshold: 25, metric: 'podcasts' },
  { id: 'xp_2500', label: 'متقدم', icon: 'star', threshold: 2500, metric: 'xp' },
  { id: 'missions_25', label: '25 مهمة', icon: 'rocket', threshold: 25, metric: 'missions' },
  { id: 'streak_3', label: '3 أيام', icon: 'leaf', threshold: 3, metric: 'streak' },
];

export interface AchievementProgress {
  missions: number;
  streak: number;
  xp: number;
  podcasts: number;
}

export function getLongestStreak(dateKeys: readonly string[]): number {
  const sortedDates = [...new Set(dateKeys)].sort();
  let longest = 0;
  let current = 0;
  let previousDay: number | null = null;

  for (const dateKey of sortedDates) {
    const timestamp = Date.parse(`${dateKey}T00:00:00Z`);
    if (!Number.isFinite(timestamp)) continue;
    current = previousDay !== null && timestamp - previousDay === 86400000 ? current + 1 : 1;
    longest = Math.max(longest, current);
    previousDay = timestamp;
  }

  return longest;
}

export function getUnlockedAchievements(progress: AchievementProgress): Achievement[] {
  return achievementDefs.map((definition) => ({
    ...definition,
    unlocked: progress[definition.metric] >= definition.threshold,
  }));
}

export const achievementColors: Record<string, { bg: string; ring: string; text: string }> = {
  first_step: { bg: 'from-emerald-400 to-emerald-600', ring: 'ring-emerald-300', text: 'text-emerald-600' },
  streak_7: { bg: 'from-orange-400 to-orange-600', ring: 'ring-orange-300', text: 'text-orange-600' },
  reader: { bg: 'from-blue-400 to-blue-600', ring: 'ring-blue-300', text: 'text-blue-600' },
  disciplined: { bg: 'from-teal-400 to-teal-600', ring: 'ring-teal-300', text: 'text-teal-600' },
  inspired: { bg: 'from-purple-400 to-purple-600', ring: 'ring-purple-300', text: 'text-purple-600' },
  pro: { bg: 'from-amber-400 to-amber-600', ring: 'ring-amber-300', text: 'text-amber-600' },
  streak_30: { bg: 'from-yellow-400 to-yellow-600', ring: 'ring-yellow-300', text: 'text-yellow-600' },
  listener: { bg: 'from-pink-400 to-pink-600', ring: 'ring-pink-300', text: 'text-pink-600' },
  missions_50: { bg: 'from-cyan-400 to-cyan-600', ring: 'ring-cyan-300', text: 'text-cyan-600' },
  missions_100: { bg: 'from-red-400 to-red-600', ring: 'ring-red-300', text: 'text-red-600' },
  streak_14: { bg: 'from-lime-400 to-lime-600', ring: 'ring-lime-300', text: 'text-lime-600' },
  xp_5000: { bg: 'from-indigo-400 to-indigo-600', ring: 'ring-indigo-300', text: 'text-indigo-600' },
  podcasts_25: { bg: 'from-rose-400 to-rose-600', ring: 'ring-rose-300', text: 'text-rose-600' },
  xp_2500: { bg: 'from-sky-400 to-sky-600', ring: 'ring-sky-300', text: 'text-sky-600' },
  missions_25: { bg: 'from-violet-400 to-violet-600', ring: 'ring-violet-300', text: 'text-violet-600' },
  streak_3: { bg: 'from-green-400 to-green-600', ring: 'ring-green-300', text: 'text-green-600' },
};

export function formatXp(xp: number): string {
  if (xp >= 1000) return `${(xp / 1000).toFixed(1)}k`;
  return xp.toString();
}

/**
 * Exact listening duration: hours, minutes AND seconds. The old formatter
 * dropped seconds once a minute or a day was reached, which made 24 h 1 m look
 * like exactly one day. Everywhere this is used is an accounting figure, so the
 * remainder must always be visible.
 */
export function formatListeningTime(seconds: number): string {
  const total = Math.max(0, Math.floor(seconds));
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const remSeconds = total % 60;
  if (hours > 0) return `${hours} س ${minutes} د ${remSeconds} ث`;
  if (minutes > 0) return `${minutes} د ${remSeconds} ث`;
  return `${remSeconds} ث`;
}

/** Kept as a named alias for callers that explicitly want exact admin totals. */
export function formatListeningTimePrecise(seconds: number): string {
  return formatListeningTime(seconds);
}
