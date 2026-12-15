export type GuidedSessionBudget = 15 | 30 | 45 | 60;

export interface GuidedSessionPlan {
  listeningMinutes: number;
  partialListen: boolean;
  missionMinutes: number;
  reflectionMinutes: number;
  reflectionPrompt: string;
  plannedMinutes: number;
}

export function buildGuidedSessionPlan(
  budget: GuidedSessionBudget,
  episodeDurationSeconds: number,
  episodeTitle: string,
  hasMission: boolean,
  pathTitle: string | null,
): GuidedSessionPlan {
  const episodeMinutes = episodeDurationSeconds > 0
    ? Math.ceil(episodeDurationSeconds / 60)
    : budget - (hasMission ? 8 : 5);
  const partialListen = episodeMinutes > Math.max(8, budget - (hasMission ? 13 : 7));
  const listeningMinutes = partialListen
    ? Math.max(8, budget - (hasMission ? 13 : 7))
    : episodeMinutes;
  const missionMinutes = hasMission ? Math.min(8, Math.max(5, budget - listeningMinutes - 5)) : 0;
  const reflectionMinutes = budget > listeningMinutes + missionMinutes
    ? budget - listeningMinutes - missionMinutes
    : 5;
  const prompt = pathTitle
    ? `بعد الاستماع إلى «${episodeTitle}»، ما فكرة واحدة سأطبقها في مسار «${pathTitle}»؟`
    : `بعد الاستماع إلى «${episodeTitle}»، ما خطوة عملية صغيرة أستطيع تنفيذها اليوم؟`;

  return {
    listeningMinutes,
    partialListen,
    missionMinutes,
    reflectionMinutes,
    reflectionPrompt: prompt,
    plannedMinutes: listeningMinutes + missionMinutes + reflectionMinutes,
  };
}
