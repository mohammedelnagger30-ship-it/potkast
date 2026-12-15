export interface WeeklyProgressReport {
  weekStart: string;
  weekEnd: string;
  listeningSeconds: number;
  topEpisode: {
    title: string;
    podcastTitle: string | null;
    seconds: number;
  } | null;
  completedMissions: string[];
  journalEntriesCount: number;
  episodeNotesCount: number;
  learningPaths: Array<{
    title: string;
    stepsCompletedThisWeek: number;
    completedSteps: number;
    totalSteps: number;
  }>;
}

export function getNextWeekPlan(report: WeeklyProgressReport): string {
  if (report.listeningSeconds === 0) {
    return 'ابدأ بخطوتين بسيطتين: جلستان للاستماع، مدة كل منهما 10 دقائق.';
  }

  if (report.completedMissions.length === 0) {
    return 'اختر مهمة واحدة صغيرة وأنهِها في بداية الأسبوع لتبني عليها.';
  }

  const completedPathSteps = report.learningPaths.reduce(
    (total, path) => total + path.stepsCompletedThisWeek,
    0,
  );
  if (report.learningPaths.length > 0 && completedPathSteps === 0) {
    return 'خصّص جلسة قصيرة لمسار تعلّم واحد، وابدأ بالخطوة التالية فقط.';
  }

  const listeningMinutes = Math.floor(report.listeningSeconds / 60);
  const sessionMinutes = Math.max(10, Math.round(listeningMinutes / 3));
  return `حافظ على نسقك بثلاث جلسات استماع قصيرة، نحو ${sessionMinutes} دقيقة للجلسة، مع متابعة خطوات التعلّم.`;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function safeCount(value: unknown): number {
  return typeof value === 'number' && Number.isFinite(value) ? Math.max(0, Math.floor(value)) : 0;
}

export function parseWeeklyProgressReport(value: unknown): WeeklyProgressReport {
  if (!isRecord(value) || value.success !== true) {
    throw new Error('تعذّر تحميل تقرير الأسبوع من الخادم.');
  }

  const topEpisode = isRecord(value.topEpisode) && typeof value.topEpisode.title === 'string'
    ? {
        title: value.topEpisode.title,
        podcastTitle: typeof value.topEpisode.podcastTitle === 'string'
          ? value.topEpisode.podcastTitle
          : null,
        seconds: safeCount(value.topEpisode.seconds),
      }
    : null;

  const completedMissions = Array.isArray(value.completedMissions)
    ? value.completedMissions.filter((title): title is string => typeof title === 'string')
    : [];
  const learningPaths = Array.isArray(value.learningPaths)
    ? value.learningPaths.filter(isRecord).map((path) => ({
        title: typeof path.title === 'string' ? path.title : 'مسار تعلّم',
        stepsCompletedThisWeek: safeCount(path.stepsCompletedThisWeek),
        completedSteps: safeCount(path.completedSteps),
        totalSteps: safeCount(path.totalSteps),
      }))
    : [];

  if (typeof value.weekStart !== 'string' || typeof value.weekEnd !== 'string') {
    throw new Error('بيانات فترة تقرير الأسبوع غير مكتملة.');
  }

  return {
    weekStart: value.weekStart,
    weekEnd: value.weekEnd,
    listeningSeconds: safeCount(value.listeningSeconds),
    topEpisode,
    completedMissions,
    journalEntriesCount: safeCount(value.journalEntriesCount),
    episodeNotesCount: safeCount(value.episodeNotesCount),
    learningPaths,
  };
}
