import { getLearningStageMeta, normalizeLearningStage, type LearningStageMeta, type LearningStageNumber } from '@/lib/learningStages';
import { normalizePodcastLevel, type PodcastLevel } from '@/lib/podcastLevels';
import type { LearningPath, LearningPathStep } from '@/types/features';
import type {
  MissionDifficulty,
  MissionRequestStatus,
  MissionReviewStatus,
  UserMissionStatus,
} from '@/types/mission';
import type { Episode, Podcast } from '@/types/podcast';

export type PlanTimeBudget = 15 | 30;

export interface SmartPlanMissionCandidate {
  userMissionId?: string;
  missionId: string;
  title: string;
  description: string;
  difficulty: MissionDifficulty;
  xpReward: number;
  durationMinutes: number;
  minLevel: number;
  categoryId: string | null;
  linkedEpisodeId: string | null;
  status?: UserMissionStatus;
  requestStatus?: MissionRequestStatus;
  reviewStatus?: MissionReviewStatus;
}

export interface SmartPlanEpisodeCandidate {
  id: string;
  podcastId: string;
  title: string;
  description?: string;
  audioUrl: string;
  durationSeconds: number;
  publishedAt?: string;
  imageUrl?: string;
  podcastTitle?: string;
  podcastCoverUrl?: string;
  hostName?: string;
  categoryId?: string | null;
  audienceLevel?: string | null;
  progressSeconds?: number;
  completed?: boolean;
  rawEpisode?: Episode;
  rawPodcast?: Podcast;
}

export interface SmartPlanPathInput {
  path: LearningPath;
  steps: LearningPathStep[];
  completedStepIds: Set<string>;
  enrolled: boolean;
}

export interface SmartPlanMissionItem extends SmartPlanMissionCandidate {
  plannedMinutes: number;
  fitReason: string;
  fromLearningPathId?: string;
  fromPathStepId?: string;
}

export interface SmartPlanEpisodeItem extends SmartPlanEpisodeCandidate {
  actualMinutes: number;
  plannedListenMinutes: number;
  isPartialListen: boolean;
  linkReason: string;
  learningPathPlayback?: {
    pathId: string;
    stepId: string;
    episodeId: string;
    nextStepId: string | null;
  };
}

export interface SmartPlanReflectionItem {
  title: string;
  prompt: string;
  plannedMinutes: number;
  pathStepId?: string;
  isPathStepUnlocked?: boolean;
}

export interface SmartDailyPlanResult {
  dateKey: string;
  timeBudget: PlanTimeBudget;
  totalEstimatedMinutes: number;
  userLevel: number;
  stage: LearningStageMeta;
  activePath: {
    id: string;
    title: string;
    coverEmoji: string;
    completedSteps: number;
    totalSteps: number;
    enrolled: boolean;
    nextStepId: string | null;
  } | null;
  mission: SmartPlanMissionItem | null;
  episode: SmartPlanEpisodeItem | null;
  reflection: SmartPlanReflectionItem;
}

export interface BuildSmartDailyPlanInput {
  dateKey: string;
  userLevel: number;
  timeBudget: PlanTimeBudget;
  interestCategoryIds?: string[];
  missions: SmartPlanMissionCandidate[];
  episodes: SmartPlanEpisodeCandidate[];
  paths: SmartPlanPathInput[];
}

export function defaultTimeBudget(dailyGoalMinutes: number | null | undefined): PlanTimeBudget {
  if (typeof dailyGoalMinutes === 'number' && dailyGoalMinutes >= 25) return 30;
  return 15;
}

function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

/** Deterministic daily hash so ties stay stable throughout the same day. */
function stableHash(seed: string): number {
  let hash = 2166136261;
  for (let i = 0; i < seed.length; i++) {
    hash ^= seed.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return (hash >>> 0) % 1000;
}

function stageFromLevel(level: number): LearningStageNumber {
  if (level <= 3) return 1;
  if (level <= 7) return 2;
  return 3;
}

function targetPodcastLevelForUser(userLevel: number): PodcastLevel {
  if (userLevel <= 3) return 'beginner';
  if (userLevel <= 8) return 'intermediate';
  return 'expert';
}

function selectActivePath(paths: SmartPlanPathInput[], userLevel: number): {
  pathInput: SmartPlanPathInput | null;
  stageNumber: LearningStageNumber;
  nextIncompleteStep: LearningPathStep | null;
} {
  const withSortedSteps = paths
    .filter((entry) => entry.steps.length > 0)
    .map((entry) => ({
      ...entry,
      steps: [...entry.steps].sort((a, b) => a.step_order - b.step_order),
    }));

  const enrolledIncomplete = withSortedSteps
    .filter((entry) => entry.enrolled && entry.steps.some((step) => !entry.completedStepIds.has(step.id)))
    .sort((a, b) => {
      const aDone = a.steps.filter((s) => a.completedStepIds.has(s.id)).length;
      const bDone = b.steps.filter((s) => b.completedStepIds.has(s.id)).length;
      return bDone - aDone || a.path.title.localeCompare(b.path.title, 'ar');
    });

  if (enrolledIncomplete.length > 0) {
    const active = enrolledIncomplete[0];
    const nextStep = active.steps.find((s) => !active.completedStepIds.has(s.id)) ?? null;
    const stageNumber = normalizeLearningStage(nextStep?.stage);
    return { pathInput: active, stageNumber, nextIncompleteStep: nextStep };
  }

  // Fallback: suggest a path matching the user's level when they haven't enrolled yet.
  const desiredDifficulty = userLevel <= 3 ? 'beginner' : userLevel <= 8 ? 'intermediate' : 'advanced';
  const suggested =
    withSortedSteps.find((entry) => !entry.enrolled && entry.path.difficulty === desiredDifficulty)
    ?? withSortedSteps.find((entry) => !entry.enrolled)
    ?? null;

  return {
    pathInput: suggested,
    stageNumber: stageFromLevel(userLevel),
    nextIncompleteStep: suggested?.steps[0] ?? null,
  };
}

function scoreMissionCandidate(
  mission: SmartPlanMissionCandidate,
  opts: {
    dateKey: string;
    userLevel: number;
    timeBudget: PlanTimeBudget;
    stageNumber: LearningStageNumber;
    activePath: SmartPlanPathInput | null;
    pathMissionIdsInStage: Set<string>;
    episodeIds: Set<string>;
    interestCategorySet: Set<string>;
  },
): number {
  let score = 0;

  if (mission.status === 'completed') score -= 200;
  if (mission.status === 'in_progress') score += 28;
  if (mission.userMissionId) score += 24;

  // Level compatibility
  if (mission.minLevel <= opts.userLevel) {
    score += 30;
  } else {
    score -= 60 + (mission.minLevel - opts.userLevel) * 10;
  }

  // Difficulty alignment with current stage (التأسيس / التطبيق / الإتقان) & time budget
  if (opts.stageNumber === 1) {
    if (mission.difficulty === 'easy') score += 32;
    else if (mission.difficulty === 'medium') score += 12;
    else score -= 24;
  } else if (opts.stageNumber === 2) {
    if (mission.difficulty === 'medium') score += 32;
    else if (mission.difficulty === 'easy') score += opts.timeBudget === 15 ? 24 : 12;
    else score += opts.timeBudget === 30 ? 8 : -16;
  } else {
    if (opts.timeBudget === 30) {
      if (mission.difficulty === 'hard') score += 32;
      else if (mission.difficulty === 'medium') score += 22;
      else score += 6;
    } else {
      if (mission.difficulty === 'medium') score += 30;
      else if (mission.difficulty === 'easy') score += 20;
      else score += 6;
    }
  }

  // Time budget fit
  const dur = mission.durationMinutes > 0 ? mission.durationMinutes : 10;
  if (opts.timeBudget === 15) {
    if (dur <= 10) score += 26;
    else if (dur <= 15) score += 8;
    else score -= 26;
  } else {
    if (dur <= 20) score += 24;
    else if (dur <= 30) score += 14;
    else score -= 12;
  }

  // Learning path synergy
  if (opts.pathMissionIdsInStage.has(mission.missionId)) score += 45;
  if (opts.activePath?.path.category_id && mission.categoryId === opts.activePath.path.category_id) {
    score += 18;
  }

  // Directly linked episode available in catalogue
  if (mission.linkedEpisodeId && opts.episodeIds.has(mission.linkedEpisodeId)) {
    score += 26;
  }

  // User interests
  if (mission.categoryId && opts.interestCategorySet.has(mission.categoryId)) {
    score += 14;
  }

  // Deterministic daily tie-breaker
  score += stableHash(`${opts.dateKey}:${mission.missionId}:${opts.timeBudget}`) / 1000;
  return score;
}

function buildReflectionPrompt(opts: {
  stageNumber: LearningStageNumber;
  mission: SmartPlanMissionItem | null;
  episode: SmartPlanEpisodeItem | null;
  reflectionStep: LearningPathStep | null;
  isPathStepUnlocked: boolean;
  plannedMinutes: number;
}): SmartPlanReflectionItem {
  if (opts.reflectionStep) {
    return {
      title: opts.reflectionStep.title,
      prompt: opts.reflectionStep.description || 'اكتب خلاصة قصيرة لما تعلّمته اليوم وكيف تطبّقه.',
      plannedMinutes: opts.plannedMinutes,
      pathStepId: opts.reflectionStep.id,
      isPathStepUnlocked: opts.isPathStepUnlocked,
    };
  }

  const missionTitle = opts.mission?.title;
  const episodeTitle = opts.episode?.title;

  if (opts.stageNumber === 1) {
    return {
      title: 'تأمل مرحلة التأسيس',
      prompt: episodeTitle
        ? `ما الفكرة الأساسية التي التقطّها من «${episodeTitle}»؟ اكتب جملتين تربطها بيومك.`
        : missionTitle
          ? `ما الذي تعلّمته عن نفسك أثناء تنفيذ «${missionTitle}»؟ اكتب خلاصة في سطرين.`
          : 'ما الفكرة الواحدة التي تريد أن تبدأ بها يومك بوعي أكبر؟',
      plannedMinutes: opts.plannedMinutes,
    };
  }

  if (opts.stageNumber === 2) {
    return {
      title: 'تأمل مرحلة التطبيق',
      prompt: missionTitle
        ? `كيف طبّقت «${missionTitle}» عملياً اليوم؟ اكتب موقفاً واحداً لاحظت فيه فرقاً.`
        : 'ما الخطوة العملية التي حوّلت فيها فكرة سمعتها إلى فعل اليوم؟',
      plannedMinutes: opts.plannedMinutes,
    };
  }

  return {
    title: 'تأمل مرحلة الإتقان',
    prompt: missionTitle
      ? `ما القاعدة التي تود تثبيتها بعد «${missionTitle}»، وكيف تحافظ عليها غداً؟`
      : 'ما الخلاصة التي يمكنك مشاركتها مع غيرك لتثبيت ما تعلّمته اليوم؟',
    plannedMinutes: opts.plannedMinutes,
  };
}

export function buildSmartDailyPlan(input: BuildSmartDailyPlanInput): SmartDailyPlanResult {
  const userLevel = Math.max(1, Math.floor(input.userLevel || 1));
  const reflectionMinutes = input.timeBudget === 15 ? 3 : 5;
  const interestCategorySet = new Set(input.interestCategoryIds || []);
  const episodeMap = new Map(input.episodes.map((ep) => [ep.id, ep]));
  const episodeIds = new Set(episodeMap.keys());

  const { pathInput, stageNumber, nextIncompleteStep } = selectActivePath(input.paths, userLevel);
  const stageMeta = getLearningStageMeta(stageNumber);

  const pathMissionStepsInStage = pathInput
    ? pathInput.steps.filter(
        (step) =>
          step.step_type === 'mission'
          && Boolean(step.linked_mission_id)
          && !pathInput.completedStepIds.has(step.id)
          && normalizeLearningStage(step.stage) === stageNumber,
      )
    : [];
  const pathMissionIdsInStage = new Set(
    pathMissionStepsInStage.map((step) => step.linked_mission_id as string),
  );

  const eligibleMissions = input.missions.filter(
    (m) => m.status !== 'expired' && m.requestStatus !== 'rejected' && m.reviewStatus !== 'rejected',
  );

  const chosenMissionCandidate = eligibleMissions.length > 0
    ? [...eligibleMissions].sort((a, b) => {
        const diff =
          scoreMissionCandidate(b, {
            dateKey: input.dateKey,
            userLevel,
            timeBudget: input.timeBudget,
            stageNumber,
            activePath: pathInput,
            pathMissionIdsInStage,
            episodeIds,
            interestCategorySet,
          })
          - scoreMissionCandidate(a, {
            dateKey: input.dateKey,
            userLevel,
            timeBudget: input.timeBudget,
            stageNumber,
            activePath: pathInput,
            pathMissionIdsInStage,
            episodeIds,
            interestCategorySet,
          });
        return diff;
      })[0]
    : null;

  let chosenMission: SmartPlanMissionItem | null = null;
  if (chosenMissionCandidate) {
    const rawMinutes = chosenMissionCandidate.durationMinutes > 0
      ? chosenMissionCandidate.durationMinutes
      : input.timeBudget === 15
        ? 6
        : 12;
    const maxMissionMinutes = input.timeBudget === 15 ? 10 : 18;
    const plannedMinutes = clamp(rawMinutes, 3, maxMissionMinutes);
    const matchingStep = pathMissionStepsInStage.find(
      (step) => step.linked_mission_id === chosenMissionCandidate.missionId,
    );

    const fitReason = matchingStep
      ? `من مسار «${pathInput?.path.title}» (${stageMeta.name})`
      : chosenMissionCandidate.minLevel <= userLevel
        ? `مناسبة لمستواك (${userLevel}) ومرحلة ${stageMeta.name}`
        : `مقترحة لمرحلة ${stageMeta.name}`;

    chosenMission = {
      ...chosenMissionCandidate,
      plannedMinutes,
      fitReason,
      fromLearningPathId: matchingStep ? pathInput?.path.id : undefined,
      fromPathStepId: matchingStep?.id,
    };
  }

  const missionMinutes = chosenMission ? chosenMission.plannedMinutes : 0;
  const availableListenMinutes = Math.max(4, input.timeBudget - missionMinutes - reflectionMinutes);

  // Select linked podcast episode
  let chosenEpisodeCandidate: SmartPlanEpisodeCandidate | null = null;
  let episodeLinkReason = 'مقترحة لمستواك واهتماماتك';
  let episodePathStep: LearningPathStep | null = null;

  if (chosenMission?.linkedEpisodeId && episodeMap.has(chosenMission.linkedEpisodeId)) {
    chosenEpisodeCandidate = episodeMap.get(chosenMission.linkedEpisodeId) ?? null;
    episodeLinkReason = 'مرتبطة مباشرة بمهمة اليوم';
  }

  if (!chosenEpisodeCandidate && pathInput) {
    const candidatePathEpisodeStep =
      pathInput.steps.find(
        (step) =>
          step.step_type === 'podcast'
          && Boolean(step.linked_episode_id)
          && !pathInput.completedStepIds.has(step.id)
          && normalizeLearningStage(step.stage) === stageNumber
          && episodeMap.has(step.linked_episode_id as string),
      )
      ?? pathInput.steps.find(
        (step) =>
          step.step_type === 'podcast'
          && Boolean(step.linked_episode_id)
          && !pathInput.completedStepIds.has(step.id)
          && episodeMap.has(step.linked_episode_id as string),
      )
      ?? null;

    if (candidatePathEpisodeStep?.linked_episode_id) {
      chosenEpisodeCandidate = episodeMap.get(candidatePathEpisodeStep.linked_episode_id) ?? null;
      episodePathStep = candidatePathEpisodeStep;
      episodeLinkReason = `حلقة مسار «${pathInput.path.title}» — مرحلة ${stageMeta.name}`;
    }
  }

  if (!chosenEpisodeCandidate && input.episodes.length > 0) {
    const targetLevel = targetPodcastLevelForUser(userLevel);
    chosenEpisodeCandidate = [...input.episodes].sort((a, b) => {
      const scoreEpisode = (ep: SmartPlanEpisodeCandidate) => {
        let score = 0;
        if (!ep.completed) score += 25;
        if (chosenMission?.categoryId && ep.categoryId === chosenMission.categoryId) score += 38;
        if (pathInput?.path.category_id && ep.categoryId === pathInput.path.category_id) score += 24;
        if (ep.categoryId && interestCategorySet.has(ep.categoryId)) score += 16;
        if (normalizePodcastLevel(ep.audienceLevel) === targetLevel) score += 14;

        const epMins = ep.durationSeconds > 0 ? Math.round(ep.durationSeconds / 60) : 0;
        if (epMins > 0) {
          if (epMins <= availableListenMinutes + 2) score += 26;
          else if (epMins <= input.timeBudget) score += 12;
        }
        score += stableHash(`${input.dateKey}:${ep.id}:${input.timeBudget}`) / 1000;
        return score;
      };
      return scoreEpisode(b) - scoreEpisode(a);
    })[0];

    if (chosenMission?.categoryId && chosenEpisodeCandidate.categoryId === chosenMission.categoryId) {
      episodeLinkReason = 'مرتبطة بمجال مهمة اليوم';
    }
  }

  let chosenEpisode: SmartPlanEpisodeItem | null = null;
  if (chosenEpisodeCandidate) {
    const actualMinutes = chosenEpisodeCandidate.durationSeconds > 0
      ? Math.max(1, Math.round(chosenEpisodeCandidate.durationSeconds / 60))
      : availableListenMinutes;
    const fitsFully = actualMinutes <= availableListenMinutes + 2;
    const plannedListenMinutes = fitsFully ? actualMinutes : availableListenMinutes;

    // Also attach learningPathPlayback if this episode is the active path's current unlocked podcast step
    let learningPathPlayback: SmartPlanEpisodeItem['learningPathPlayback'];
    if (pathInput && pathInput.enrolled) {
      const matchingPodcastStep = episodePathStep
        ?? pathInput.steps.find(
          (step) =>
            step.step_type === 'podcast'
            && step.linked_episode_id === chosenEpisodeCandidate?.id
            && !pathInput.completedStepIds.has(step.id),
        );
      if (matchingPodcastStep) {
        const idx = pathInput.steps.findIndex((s) => s.id === matchingPodcastStep.id);
        const prevStep = idx > 0 ? pathInput.steps[idx - 1] : null;
        const unlocked = !prevStep || pathInput.completedStepIds.has(prevStep.id);
        if (unlocked) {
          learningPathPlayback = {
            pathId: pathInput.path.id,
            stepId: matchingPodcastStep.id,
            episodeId: chosenEpisodeCandidate.id,
            nextStepId: pathInput.steps[idx + 1]?.id ?? null,
          };
        }
      }
    }

    chosenEpisode = {
      ...chosenEpisodeCandidate,
      actualMinutes,
      plannedListenMinutes,
      isPartialListen: !fitsFully,
      linkReason: episodeLinkReason,
      learningPathPlayback,
    };
  }

  // Reflection step from active enrolled learning path in current stage
  let reflectionStep: LearningPathStep | null = null;
  let isReflectionStepUnlocked = false;
  if (pathInput && pathInput.enrolled) {
    reflectionStep =
      pathInput.steps.find(
        (step) =>
          step.step_type === 'reflection'
          && !pathInput.completedStepIds.has(step.id)
          && normalizeLearningStage(step.stage) === stageNumber,
      ) ?? null;

    if (reflectionStep) {
      const idx = pathInput.steps.findIndex((s) => s.id === reflectionStep!.id);
      const prevStep = idx > 0 ? pathInput.steps[idx - 1] : null;
      isReflectionStepUnlocked = !prevStep || pathInput.completedStepIds.has(prevStep.id);
    }
  }

  const reflection = buildReflectionPrompt({
    stageNumber,
    mission: chosenMission,
    episode: chosenEpisode,
    reflectionStep,
    isPathStepUnlocked: isReflectionStepUnlocked,
    plannedMinutes: reflectionMinutes,
  });

  const listenMinutes = chosenEpisode ? chosenEpisode.plannedListenMinutes : 0;
  const totalEstimatedMinutes = missionMinutes + listenMinutes + reflection.plannedMinutes;

  return {
    dateKey: input.dateKey,
    timeBudget: input.timeBudget,
    totalEstimatedMinutes,
    userLevel,
    stage: stageMeta,
    activePath: pathInput
      ? {
          id: pathInput.path.id,
          title: pathInput.path.title,
          coverEmoji: pathInput.path.cover_emoji || '🧭',
          completedSteps: pathInput.steps.filter((s) => pathInput.completedStepIds.has(s.id)).length,
          totalSteps: pathInput.steps.length,
          enrolled: pathInput.enrolled,
          nextStepId: nextIncompleteStep?.id ?? null,
        }
      : null,
    mission: chosenMission,
    episode: chosenEpisode,
    reflection,
  };
}
