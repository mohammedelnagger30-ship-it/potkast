export type WeeklyActivityType = 'reflection' | 'mission';

export interface WeeklyGoalPreferences {
  listeningMinutes: number;
  completedEpisodes: number;
  activityType: WeeklyActivityType;
  activityCount: number;
  listeningDays: number;
}

export interface WeeklyGoalProgress {
  listenedSeconds: number;
  completedEpisodes: number;
  reflections: number;
  missions: number;
  listeningDays: number;
}

export interface WeeklyGoalSummary {
  timezone: string;
  today: string;
  weekStart: string;
  weekEnd: string;
  missedDays: number;
  goals: WeeklyGoalPreferences;
  progress: WeeklyGoalProgress;
}

export function adjustedWeeklyTarget(target: number, missedDays: number): number {
  if (!Number.isFinite(target) || target <= 0) return 0;
  const baseTarget = Math.floor(target);
  if (baseTarget <= 0) return 0;
  const elapsedInactiveDays = Math.min(6, Math.max(0, Math.floor(missedDays)));
  const remainingDays = 7 - elapsedInactiveDays;
  return Math.min(baseTarget, Math.floor((baseTarget * remainingDays) / 7));
}

export function weeklyGoalPercent(current: number, target: number): number {
  if (!Number.isFinite(current) || !Number.isFinite(target) || target <= 0) return 0;
  return Math.min(100, Math.max(0, Math.round((current / target) * 100)));
}
