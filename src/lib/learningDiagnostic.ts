export type LearningLevel = 'beginner' | 'intermediate' | 'advanced';

export interface DiagnosticQuestion {
  id: string;
  prompt: string;
  options: string[];
  correctOption?: number;
  explanation?: string;
  optionScores?: number[];
  sourceTitle?: string;
}

export interface LearningPathCandidate {
  id: string;
  title: string;
  category_id: string | null;
  difficulty: string;
}

export const selfAssessmentQuestions: DiagnosticQuestion[] = [
  {
    id: 'self-knowledge',
    prompt: 'في المجالات التي اخترتها، كيف تصف معرفتك بالأساسيات؟',
    options: ['أبدأ من الصفر تقريباً', 'أعرف بعض المفاهيم الأساسية', 'أفهم الأساسيات جيداً'],
    optionScores: [0, 1, 2],
  },
  {
    id: 'self-learning',
    prompt: 'عندما تواجه فكرة جديدة في هذه المجالات، ما الأنسب لك؟',
    options: ['شرح مبسط خطوة بخطوة', 'شرح متوسط مع أمثلة', 'تفاصيل متقدمة وتطبيقات'],
    optionScores: [0, 1, 2],
  },
  {
    id: 'self-practice',
    prompt: 'كم مرة طبّقت ما تعلمته عملياً في هذه المجالات؟',
    options: ['لم أطبقه بعد', 'جرّبته أحياناً', 'أطبقه بانتظام'],
    optionScores: [0, 1, 2],
  },
];

export function scoreLearningDiagnostic(
  questions: DiagnosticQuestion[],
  answers: Array<number | null>,
): { score: number; level: LearningLevel } | null {
  if (
    questions.length === 0
    || questions.length !== answers.length
    || answers.some((answer, index) =>
      answer === null
      || !Number.isInteger(answer)
      || answer < 1
      || answer > questions[index].options.length)
  ) return null;

  const score = questions.reduce((total, question, index) => {
    const answer = answers[index] as number;
    if (question.correctOption !== undefined) {
      return total + (answer === question.correctOption ? 2 : 0);
    }
    return total + (question.optionScores?.[answer - 1] ?? 0);
  }, 0);

  return {
    score,
    level: score <= 2 ? 'beginner' : score <= 4 ? 'intermediate' : 'advanced',
  };
}

export function recommendLearningPath(
  paths: LearningPathCandidate[],
  preferredCategoryIds: string[],
  level: LearningLevel,
): LearningPathCandidate | null {
  const interestOrder = new Map(preferredCategoryIds.map((id, index) => [id, index]));
  const candidates = paths
    .filter((path) => path.category_id && interestOrder.has(path.category_id))
    .sort((a, b) => {
      const aInterest = interestOrder.get(a.category_id as string) ?? Number.MAX_SAFE_INTEGER;
      const bInterest = interestOrder.get(b.category_id as string) ?? Number.MAX_SAFE_INTEGER;
      const aLevel = a.difficulty === level ? 0 : 1;
      const bLevel = b.difficulty === level ? 0 : 1;
      return aInterest - bInterest || aLevel - bLevel || a.title.localeCompare(b.title);
    });

  return candidates[0] ?? null;
}
