export type LearningStageNumber = 1 | 2 | 3;

export interface LearningStageMeta {
  stage: LearningStageNumber;
  ordinal: string;
  name: string;
  hint: string;
}

export const LEARNING_STAGE_META: Record<LearningStageNumber, LearningStageMeta> = {
  1: {
    stage: 1,
    ordinal: 'الأولى',
    name: 'التأسيس',
    hint: 'ابدأ بالأساسيات وافهم الفكرة من جذورها',
  },
  2: {
    stage: 2,
    ordinal: 'الثانية',
    name: 'التطبيق',
    hint: 'حوّل الفهم إلى ممارسة عملية',
  },
  3: {
    stage: 3,
    ordinal: 'الثالثة',
    name: 'الإتقان',
    hint: 'ثبّت ما تعلّمته وشاركه مع غيرك',
  },
};

export function normalizeLearningStage(value: number | null | undefined): LearningStageNumber {
  if (value === 2) return 2;
  if (value === 3) return 3;
  return 1;
}

export function getLearningStageMeta(value: number | null | undefined): LearningStageMeta {
  return LEARNING_STAGE_META[normalizeLearningStage(value)];
}
