import { describe, expect, it } from 'vitest';
import {
  buildSmartDailyPlan,
  defaultTimeBudget,
  type SmartPlanEpisodeCandidate,
  type SmartPlanMissionCandidate,
  type SmartPlanPathInput,
} from './smartDailyPlan';

const makeMission = (overrides: Partial<SmartPlanMissionCandidate> = {}): SmartPlanMissionCandidate => ({
  missionId: 'm-1',
  title: 'مهمة تجريبية',
  description: 'وصف المهمة',
  difficulty: 'easy',
  xpReward: 40,
  durationMinutes: 8,
  minLevel: 1,
  categoryId: 'cat-health',
  linkedEpisodeId: null,
  ...overrides,
});

const makeEpisode = (overrides: Partial<SmartPlanEpisodeCandidate> = {}): SmartPlanEpisodeCandidate => ({
  id: 'ep-1',
  podcastId: 'pod-1',
  title: 'حلقة قصيرة',
  audioUrl: 'https://example.com/audio.mp3',
  durationSeconds: 360,
  categoryId: 'cat-health',
  audienceLevel: 'beginner',
  ...overrides,
});

const makePath = (overrides: Partial<SmartPlanPathInput> = {}): SmartPlanPathInput => ({
  path: {
    id: 'path-1',
    title: 'مسار النوم والصحة',
    description: 'وصف المسار',
    category_id: 'cat-health',
    duration_weeks: 4,
    difficulty: 'beginner',
    cover_emoji: '🌙',
    created_at: '2026-12-01T00:00:00Z',
  },
  steps: [
    {
      id: 'step-1',
      path_id: 'path-1',
      step_order: 1,
      stage: 1,
      title: 'حلقة التأسيس',
      description: 'استمع أولاً',
      step_type: 'podcast',
      linked_episode_id: 'ep-1',
      linked_mission_id: null,
      tip_text: null,
      xp_reward: 20,
    },
    {
      id: 'step-2',
      path_id: 'path-1',
      step_order: 2,
      stage: 2,
      title: 'تطبيق عملي',
      description: 'نفّذ المهمة',
      step_type: 'mission',
      linked_episode_id: null,
      linked_mission_id: 'm-app',
      tip_text: null,
      xp_reward: 30,
    },
    {
      id: 'step-3',
      path_id: 'path-1',
      step_order: 3,
      stage: 3,
      title: 'تأمل الإتقان',
      description: 'اكتب خلاصة الأسبوع في سطرين',
      step_type: 'reflection',
      linked_episode_id: null,
      linked_mission_id: null,
      tip_text: null,
      xp_reward: 25,
    },
  ],
  completedStepIds: new Set<string>(),
  enrolled: true,
  ...overrides,
});

describe('smartDailyPlan', () => {
  it('maps profile daily goal minutes to 15 or 30 minute plan budgets', () => {
    expect(defaultTimeBudget(5)).toBe(15);
    expect(defaultTimeBudget(15)).toBe(15);
    expect(defaultTimeBudget(25)).toBe(30);
    expect(defaultTimeBudget(30)).toBe(30);
    expect(defaultTimeBudget(null)).toBe(15);
  });

  it('picks a mission appropriate for user level and links its episode', () => {
    const easyMission = makeMission({
      userMissionId: 'um-easy',
      missionId: 'm-easy',
      title: 'مشي 6 دقائق',
      difficulty: 'easy',
      durationMinutes: 6,
      minLevel: 1,
      linkedEpisodeId: 'ep-linked',
      status: 'pending',
    });
    const hardLockedMission = makeMission({
      userMissionId: 'um-hard',
      missionId: 'm-hard',
      title: 'تحدي متقدم',
      difficulty: 'hard',
      durationMinutes: 25,
      minLevel: 8,
      linkedEpisodeId: null,
      status: 'pending',
    });

    const linkedEpisode = makeEpisode({
      id: 'ep-linked',
      title: 'حلقة مرتبطة بالمشي',
      durationSeconds: 360,
    });
    const otherEpisode = makeEpisode({
      id: 'ep-other',
      title: 'حلقة أخرى',
      durationSeconds: 1800,
    });

    const plan = buildSmartDailyPlan({
      dateKey: '2026-12-10',
      userLevel: 2,
      timeBudget: 15,
      missions: [hardLockedMission, easyMission],
      episodes: [otherEpisode, linkedEpisode],
      paths: [],
    });

    expect(plan.stage.name).toBe('التأسيس');
    expect(plan.mission?.missionId).toBe('m-easy');
    expect(plan.episode?.id).toBe('ep-linked');
    expect(plan.episode?.linkReason).toBe('مرتبطة مباشرة بمهمة اليوم');
    expect(plan.episode?.isPartialListen).toBe(false);
    expect(plan.totalEstimatedMinutes).toBeLessThanOrEqual(17);
  });

  it('uses active learning path stage (التطبيق / الإتقان) and reflection step', () => {
    const path = makePath({
      completedStepIds: new Set(['step-1']),
    });
    const appMission = makeMission({
      userMissionId: 'um-app',
      missionId: 'm-app',
      title: 'تطبيق النوم المنتظم',
      difficulty: 'medium',
      durationMinutes: 12,
      minLevel: 2,
      status: 'pending',
    });

    const planStage2 = buildSmartDailyPlan({
      dateKey: '2026-12-10',
      userLevel: 5,
      timeBudget: 30,
      missions: [makeMission({ missionId: 'm-other', title: 'مهمة عامة', difficulty: 'easy' }), appMission],
      episodes: [makeEpisode()],
      paths: [path],
    });

    expect(planStage2.stage.stage).toBe(2);
    expect(planStage2.stage.name).toBe('التطبيق');
    expect(planStage2.mission?.missionId).toBe('m-app');
    expect(planStage2.mission?.fromLearningPathId).toBe('path-1');

    const pathAtMastery = makePath({
      completedStepIds: new Set(['step-1', 'step-2']),
    });

    const planStage3 = buildSmartDailyPlan({
      dateKey: '2026-12-10',
      userLevel: 5,
      timeBudget: 30,
      missions: [appMission],
      episodes: [makeEpisode()],
      paths: [pathAtMastery],
    });

    expect(planStage3.stage.stage).toBe(3);
    expect(planStage3.stage.name).toBe('الإتقان');
    expect(planStage3.reflection.pathStepId).toBe('step-3');
    expect(planStage3.reflection.isPathStepUnlocked).toBe(true);
    expect(planStage3.reflection.title).toBe('تأمل الإتقان');
  });

  it('caps listening estimate cleanly when episode is longer than the 15-minute budget', () => {
    const longEpisode = makeEpisode({
      id: 'ep-long',
      title: 'حلقة طويلة',
      durationSeconds: 45 * 60,
    });
    const quickMission = makeMission({
      missionId: 'm-quick',
      durationMinutes: 6,
      linkedEpisodeId: 'ep-long',
      status: 'pending',
    });

    const plan = buildSmartDailyPlan({
      dateKey: '2026-12-10',
      userLevel: 1,
      timeBudget: 15,
      missions: [quickMission],
      episodes: [longEpisode],
      paths: [],
    });

    expect(plan.episode?.isPartialListen).toBe(true);
    expect(plan.episode?.actualMinutes).toBe(45);
    expect(plan.episode?.plannedListenMinutes).toBe(6);
    expect(plan.totalEstimatedMinutes).toBe(15);
  });

  it('attaches learningPathPlayback when the episode is an unlocked path step', () => {
    const path = makePath({ completedStepIds: new Set() });
    const plan = buildSmartDailyPlan({
      dateKey: '2026-12-10',
      userLevel: 1,
      timeBudget: 15,
      missions: [makeMission({ linkedEpisodeId: null })],
      episodes: [makeEpisode({ id: 'ep-1' })],
      paths: [path],
    });

    expect(plan.episode?.id).toBe('ep-1');
    expect(plan.episode?.learningPathPlayback).toEqual({
      pathId: 'path-1',
      stepId: 'step-1',
      episodeId: 'ep-1',
      nextStepId: 'step-2',
    });
  });
});
