import { memo, useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Sparkles,
  Heart,
  FlaskConical,
  BookOpen,
  Dumbbell,
  Briefcase,
  Coins,
  Users,
  Brain,
  Crown,
  Cpu,
  Trophy,
  Baby,
  Laugh,
  Landmark,
  Lightbulb,
  Newspaper,
  Plane,
  ArrowLeft,
  ArrowRight,
  Check,
  Clock,
  Loader2,
  AlertCircle,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { supabase } from '@/lib/supabase';
import { Button } from '@/components/ui';
import { BrandMark } from '@/components/BrandMark';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { interestToCategoryMap } from '@/types/podcast';
import {
  recommendLearningPath,
  scoreLearningDiagnostic,
  selfAssessmentQuestions,
  type DiagnosticQuestion,
  type LearningPathCandidate,
} from '@/lib/learningDiagnostic';
import type { LucideIcon } from 'lucide-react';

interface CategoryRow {
  id: string;
  name_ar: string;
}

interface DiagnosticEpisodeRow {
  id: string;
  title: string;
  podcast: { category_id: string } | Array<{ category_id: string }> | null;
}

interface DiagnosticReviewRow {
  episode_id: string;
  question_1: string;
  options_1: string[];
  correct_option_1: number;
  explanation_1: string;
  question_2: string;
  options_2: string[];
  correct_option_2: number;
  explanation_2: string;
  question_3: string;
  options_3: string[];
  correct_option_3: number;
  explanation_3: string;
}

interface InterestOption {
  id: string;
  label: string;
  icon: LucideIcon;
}

const interestOptions: InterestOption[] = [
  { id: 'spiritual', label: 'روحاني / ديني', icon: Heart },
  { id: 'science', label: 'العلوم', icon: FlaskConical },
  { id: 'culture', label: 'ثقافة وأدب', icon: BookOpen },
  { id: 'health', label: 'الصحة واللياقة', icon: Dumbbell },
  { id: 'career', label: 'المسيرة المهنية', icon: Briefcase },
  { id: 'finance', label: 'المال والاستثمار', icon: Coins },
  { id: 'relationships', label: 'العلاقات والأسرة', icon: Users },
  { id: 'mental', label: 'الصحة النفسية', icon: Brain },
  { id: 'leadership', label: 'القيادة', icon: Crown },
  { id: 'technology', label: 'التقنية', icon: Cpu },
  { id: 'sports', label: 'الرياضة', icon: Trophy },
  { id: 'kids', label: 'الأطفال والقصص', icon: Baby },
  { id: 'comedy', label: 'الكوميديا', icon: Laugh },
  { id: 'history', label: 'التاريخ', icon: Landmark },
  { id: 'philosophy', label: 'الفلسفة والفكر', icon: Lightbulb },
  { id: 'news', label: 'الأخبار والسياسة', icon: Newspaper },
  { id: 'travel', label: 'السفر', icon: Plane },
];

const goalOptions = [
  { minutes: 5, label: '5 دقائق', subtitle: 'بداية خفيفة ولطيفة' },
  { minutes: 15, label: '15 دقيقة', subtitle: 'التزام متوازن' },
  { minutes: 30, label: '30 دقيقة', subtitle: 'جدّي وطموح' },
];

const timeSlots = [
  { value: '06:00', label: 'الصباح الباكر', subtitle: '6:00 صباحاً' },
  { value: '08:00', label: 'بعد الاستيقاظ', subtitle: '8:00 صباحاً' },
  { value: '12:00', label: 'منتصف اليوم', subtitle: '12:00 ظهراً' },
  { value: '17:00', label: 'العصر', subtitle: '5:00 مساءً' },
  { value: '20:00', label: 'المساء', subtitle: '8:00 مساءً' },
  { value: '22:00', label: 'قبل النوم', subtitle: '10:00 مساءً' },
];

function diagnosticLevelLabel(level: string) {
  if (level === 'advanced') return 'متقدم';
  if (level === 'intermediate') return 'متوسط';
  return 'مبتدئ';
}

const stepTitles = ['البداية', 'اهتماماتك', 'تحديد المستوى', 'هدفك اليومي', 'التذكير'] as const;

function StepProgress({ step }: { step: number }) {
  return (
    <div
      role="progressbar"
      aria-label="تقدّم خطوات التخصيص"
      aria-valuemin={1}
      aria-valuemax={stepTitles.length}
      aria-valuenow={step}
      className="flex gap-2"
    >
      {stepTitles.map((title, index) => {
        const current = index + 1;
        const isCurrent = current === step;
        return (
          <div key={title} className="min-w-0 flex-1">
            <div className={`h-1.5 rounded-full ${current <= step ? 'bg-primary-600' : 'bg-neutral-200 dark:bg-neutral-700'}`} />
            <span className={`mt-1.5 hidden truncate text-[11px] font-bold sm:block ${
              isCurrent
                ? 'text-primary-700 dark:text-primary-300'
                : current < step
                  ? 'text-neutral-600 dark:text-neutral-400'
                  : 'text-neutral-400 dark:text-neutral-600'
            }`}>
              {title}
            </span>
          </div>
        );
      })}
    </div>
  );
}

function StepHeading({ step, title, subtitle }: { step: number; title: string; subtitle: string }) {
  return (
    <header className="border-b border-neutral-200/80 px-5 py-5 dark:border-neutral-800 sm:px-8 sm:py-6">
      <span className="inline-flex items-center gap-1.5 rounded-full bg-primary-50 px-3 py-1 text-xs font-extrabold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
        <Sparkles size={13} aria-hidden="true" />
        الخطوة {step} من {stepTitles.length} · {stepTitles[step - 1]}
      </span>
      <h1 className="mt-3 font-display text-2xl font-extrabold leading-snug text-neutral-900 dark:text-white sm:text-[28px]">
        {title}
      </h1>
      <p className="mt-2 max-w-2xl text-sm leading-7 text-neutral-600 dark:text-neutral-400 sm:text-base">
        {subtitle}
      </p>
      <div className="mt-5">
        <StepProgress step={step} />
      </div>
    </header>
  );
}

type DiagnosticResult = ReturnType<typeof scoreLearningDiagnostic>;

const DiagnosticQuestionCard = memo(function DiagnosticQuestionCard({
  question,
  index,
  selected,
  result,
  onSelect,
}: {
  question: DiagnosticQuestion;
  index: number;
  selected: number | null;
  result: DiagnosticResult;
  onSelect: (questionIndex: number, optionValue: number) => void;
}) {
  const headingId = `diagnostic-q-${question.id}`;
  return (
    <div
      role="group"
      aria-labelledby={headingId}
      className="rounded-2xl border border-neutral-200 bg-white p-4 dark:border-neutral-800 dark:bg-neutral-900 sm:p-5"
    >
      <div className="flex items-start gap-3">
        <span className="flex h-8 w-8 flex-shrink-0 items-center justify-center rounded-lg bg-primary-100 text-sm font-extrabold text-primary-700 dark:bg-primary-900/40 dark:text-primary-300">
          {index + 1}
        </span>
        <div className="min-w-0 flex-1">
          <h3 id={headingId} className="text-base font-extrabold leading-7 text-neutral-900 dark:text-white">
            {question.prompt}
          </h3>
          {question.sourceTitle && (
            <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">
              من مراجعة حلقة: {question.sourceTitle}
            </p>
          )}
        </div>
      </div>

      <div className="mt-4 grid gap-2">
        {question.options.map((option, optionIndex) => {
          const optionValue = optionIndex + 1;
          const isSelected = selected === optionValue;
          return (
            <button
              key={`${question.id}-${optionIndex}`}
              type="button"
              aria-pressed={isSelected}
              onClick={() => onSelect(index, optionValue)}
              className={`group flex w-full items-center gap-3 rounded-xl border px-4 py-3 text-right transition-colors ${
                isSelected
                  ? 'border-primary-600 bg-primary-50 ring-1 ring-primary-600 dark:bg-primary-900/20'
                  : 'border-neutral-200 bg-white hover:border-primary-300 dark:border-neutral-700 dark:bg-neutral-900 dark:hover:border-primary-700'
              }`}
            >
              <span
                className={`flex h-6 w-6 flex-shrink-0 items-center justify-center rounded-full border-2 text-[11px] font-extrabold transition-colors ${
                  isSelected
                    ? 'border-primary-600 bg-primary-600 text-white'
                    : 'border-neutral-300 text-neutral-400 group-hover:border-primary-300 dark:border-neutral-600 dark:text-neutral-500'
                }`}
                aria-hidden="true"
              >
                {isSelected ? <Check size={12} strokeWidth={3} /> : optionValue}
              </span>
              <span className={`text-sm leading-6 ${isSelected ? 'font-bold text-primary-800 dark:text-primary-200' : 'font-medium text-neutral-700 dark:text-neutral-300'}`}>
                {option}
              </span>
            </button>
          );
        })}
      </div>

      {result && question.correctOption !== undefined && selected !== null && (
        <div className={`mt-4 rounded-xl px-4 py-3 text-sm ${
          selected === question.correctOption
            ? 'bg-success-50 text-success-800 dark:bg-success-900/20 dark:text-success-200'
            : 'bg-amber-50 text-amber-800 dark:bg-amber-900/20 dark:text-amber-200'
        }`}>
          <p className="font-bold">
            {selected === question.correctOption
              ? 'إجابة صحيحة'
              : `الإجابة الصحيحة: ${question.options[question.correctOption - 1]}`}
          </p>
          {question.explanation && <p className="mt-1 leading-6">{question.explanation}</p>}
        </div>
      )}
    </div>
  );
});

export default function OnboardingPage({ returnTo }: { returnTo?: string } = {}) {
  const { user, profile, refreshProfile } = useAuth();
  const navigate = useNavigate();
  usePageMetadata('تخصيص تجربتك', 'خطوات سريعة لضبط اهتماماتك ومستواك وهدفك اليومي في صدى.');

  const [step, setStep] = useState(1);
  const [selectedInterests, setSelectedInterests] = useState<string[]>([]);
  const [dailyGoal, setDailyGoal] = useState<number>(15);
  const [reminderTime, setReminderTime] = useState<string>('08:00');
  const [diagnosticQuestions, setDiagnosticQuestions] = useState<DiagnosticQuestion[]>([]);
  const [diagnosticAnswers, setDiagnosticAnswers] = useState<Array<number | null>>([]);
  const [diagnosticSource, setDiagnosticSource] = useState<'published_review' | 'self_assessment'>('self_assessment');
  const [diagnosticNotice, setDiagnosticNotice] = useState<string | null>(null);
  const [diagnosticLoading, setDiagnosticLoading] = useState(false);
  const [diagnosticReady, setDiagnosticReady] = useState(false);
  const [diagnosticInterestsKey, setDiagnosticInterestsKey] = useState('');
  const [diagnosticError, setDiagnosticError] = useState<string | null>(null);
  const [diagnosticRetry, setDiagnosticRetry] = useState(0);
  const [recommendationCandidates, setRecommendationCandidates] = useState<LearningPathCandidate[]>([]);
  const [preferredCategoryIds, setPreferredCategoryIds] = useState<string[]>([]);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const displayName = profile?.name || user?.email?.split('@')[0] || '';
  const diagnosticResult = useMemo(
    () => scoreLearningDiagnostic(diagnosticQuestions, diagnosticAnswers),
    [diagnosticAnswers, diagnosticQuestions],
  );
  const recommendedPath = useMemo(
    () => diagnosticResult
      ? recommendLearningPath(recommendationCandidates, preferredCategoryIds, diagnosticResult.level)
      : null,
    [diagnosticResult, preferredCategoryIds, recommendationCandidates],
  );

  useEffect(() => {
    if (step !== 3) return undefined;
    const interestsKey = selectedInterests.join('|');
    if (diagnosticReady && diagnosticInterestsKey === interestsKey) return undefined;

    let active = true;
    setDiagnosticLoading(true);
    setDiagnosticReady(false);
    setDiagnosticError(null);
    setDiagnosticNotice(null);
    setDiagnosticAnswers([]);

    void (async () => {
      try {
        const categoryNames = selectedInterests
          .map((interest) => interestToCategoryMap[interest])
          .filter(Boolean);
        const [categoriesResult, pathsResult, stepsResult] = await Promise.all([
          categoryNames.length
            ? supabase.from('categories').select('id,name_ar').in('name_ar', categoryNames)
            : Promise.resolve({ data: [], error: null }),
          supabase.from('learning_paths').select('id,title,difficulty,category_id'),
          supabase.from('learning_path_steps').select('path_id'),
        ]);
        if (categoriesResult.error) throw categoriesResult.error;
        if (pathsResult.error) throw pathsResult.error;
        if (stepsResult.error) throw stepsResult.error;

        const categories = (categoriesResult.data || []) as CategoryRow[];
        const categoryIdByName = new Map(categories.map((category) => [category.name_ar, category.id]));
        const nextPreferredCategoryIds = categoryNames
          .map((name) => categoryIdByName.get(name))
          .filter((id): id is string => Boolean(id));
        const pathIdsWithSteps = new Set(
          ((stepsResult.data || []) as Array<{ path_id: string }>).map((row) => row.path_id),
        );
        const candidates = ((pathsResult.data || []) as LearningPathCandidate[])
          .filter((path) => pathIdsWithSteps.has(path.id));

        let questions: DiagnosticQuestion[] = [];
        let notice: string | null = null;
        let source: 'published_review' | 'self_assessment' = 'self_assessment';

        if (nextPreferredCategoryIds.length > 0) {
          const { data: reviewData, error: reviewError } = await supabase
            .from('episode_learning_reviews')
            .select('episode_id,question_1,options_1,correct_option_1,explanation_1,question_2,options_2,correct_option_2,explanation_2,question_3,options_3,correct_option_3,explanation_3')
            .eq('is_published', true)
            .limit(500);
          const missingReviewTable = reviewError && (
            reviewError.code === 'PGRST205'
            || reviewError.code === '42P01'
          );
          if (reviewError && !missingReviewTable) throw reviewError;

          const reviews = (reviewData || []) as DiagnosticReviewRow[];
          if (reviews.length > 0) {
            const { data: episodeData, error: episodeError } = await supabase
              .from('episodes')
              .select('id,title,podcast:podcasts!inner(category_id)')
              .in('id', reviews.map((review) => review.episode_id));
            if (episodeError) throw episodeError;

            const episodes = (episodeData || []) as DiagnosticEpisodeRow[];
            const episodeById = new Map(episodes.map((episode) => {
              const podcast = Array.isArray(episode.podcast) ? episode.podcast[0] : episode.podcast;
              return [episode.id, { ...episode, categoryId: podcast?.category_id ?? '' }] as const;
            }));
            const categoryOrder = new Map(nextPreferredCategoryIds.map((id, index) => [id, index]));
            const relevantReviews = reviews
              .map((review) => ({ review, episode: episodeById.get(review.episode_id) }))
              .filter((entry) => entry.episode && categoryOrder.has(entry.episode.categoryId))
              .sort((a, b) =>
                (categoryOrder.get(a.episode!.categoryId) ?? Number.MAX_SAFE_INTEGER)
                - (categoryOrder.get(b.episode!.categoryId) ?? Number.MAX_SAFE_INTEGER)
                || a.episode!.title.localeCompare(b.episode!.title),
              );

            for (const { review, episode } of relevantReviews) {
              if (!episode) continue;
              for (const number of [1, 2, 3] as const) {
                const prompt = review[`question_${number}`];
                const options = review[`options_${number}`];
                if (!prompt || !Array.isArray(options) || options.length !== 4) continue;
                questions.push({
                  id: `${review.episode_id}-${number}`,
                  prompt,
                  options,
                  correctOption: review[`correct_option_${number}`],
                  explanation: review[`explanation_${number}`],
                  sourceTitle: episode.title,
                });
              }
            }
            questions = questions.slice(0, 3);
          }

          if (questions.length > 0) {
            source = 'published_review';
          } else {
            notice = missingReviewTable
              ? 'الاختبارات المعرفية المنشورة غير متاحة حالياً؛ سنستخدم تقييماً ذاتياً مبدئياً.'
              : 'لا توجد اختبارات معرفية منشورة في اهتماماتك بعد؛ سنستخدم تقييماً ذاتياً مبدئياً.';
          }
        } else {
          notice = 'لم نعثر على تصنيف مطابق لاهتماماتك؛ سنستخدم تقييماً ذاتياً مبدئياً.';
        }

        if (questions.length === 0) questions = selfAssessmentQuestions;
        if (!active) return;
        setDiagnosticQuestions(questions);
        setDiagnosticAnswers(Array(questions.length).fill(null));
        setDiagnosticSource(source);
        setDiagnosticNotice(notice);
        setRecommendationCandidates(candidates);
        setPreferredCategoryIds(nextPreferredCategoryIds);
        setDiagnosticInterestsKey(interestsKey);
        setDiagnosticReady(true);
      } catch (loadError) {
        if (!active) return;
        console.error('Failed to prepare onboarding learning diagnostic', loadError);
        setDiagnosticError(
          loadError instanceof Error ? loadError.message : 'تعذّر تجهيز اختبار تحديد المستوى.',
        );
      } finally {
        if (active) setDiagnosticLoading(false);
      }
    })();

    return () => { active = false; };
  }, [diagnosticInterestsKey, diagnosticReady, diagnosticRetry, selectedInterests, step]);

  const toggleInterest = (id: string) => {
    setSelectedInterests((prev) =>
      prev.includes(id) ? prev.filter((i) => i !== id) : [...prev, id]
    );
  };

  const handleDiagnosticSelect = useCallback((questionIndex: number, optionValue: number) => {
    setDiagnosticAnswers((current) => {
      const next = [...current];
      next[questionIndex] = optionValue;
      return next;
    });
  }, []);

  const canProceed = () => {
    if (step === 2) return selectedInterests.length > 0;
    if (step === 3) return diagnosticReady && diagnosticResult !== null;
    return true;
  };

  const handleNext = () => {
    if (step < 5) {
      setStep(step + 1);
    }
  };

  const handleBack = () => {
    if (step > 1) {
      setStep(step - 1);
    }
  };

  const saveProfileAndContinue = async (destination: string) => {
    if (!user) return;
    const { error: updateError } = await supabase
      .from('profiles')
      .update({
        interests: selectedInterests,
        daily_goal_minutes: dailyGoal,
        reminder_time: reminderTime,
        onboarded: true,
        updated_at: new Date().toISOString(),
      })
      .eq('id', user.id);

    if (updateError) {
      setError(updateError.message);
      setSubmitting(false);
      return;
    }

    await refreshProfile();
    navigate(destination, { replace: true });
  };

  const handleSkipOnboarding = async () => {
    if (!user || submitting) return;
    setSubmitting(true);
    setError(null);
    await saveProfileAndContinue(returnTo || '/');
  };

  const handleFinish = async () => {
    if (!user || submitting) return;
    setSubmitting(true);
    setError(null);

    if (diagnosticResult) {
      const { error: diagnosticSaveError } = await supabase
        .from('user_learning_diagnostics')
        .upsert({
          user_id: user.id,
          interests: selectedInterests,
          level: diagnosticResult.level,
          score: diagnosticResult.score,
          source: diagnosticSource,
          recommended_path_id: recommendedPath?.id ?? null,
          updated_at: new Date().toISOString(),
        }, { onConflict: 'user_id' });

      if (diagnosticSaveError) {
        setError(diagnosticSaveError.message);
        setSubmitting(false);
        return;
      }
    }

    const destination = returnTo
      || (recommendedPath ? `/learning-paths?recommended=${encodeURIComponent(recommendedPath.id)}` : '/');
    await saveProfileAndContinue(destination);
  };

  const stepCopy: Record<number, { title: string; subtitle: string }> = {
    1: {
      title: `أهلاً بك في صدى، ${displayName}`,
      subtitle: 'صدى منصّة عربية لتطوير الذات، تجمع بين البودكاست الملهم، المهام العملية، وتتبّع تقدّمك الشخصي — كل ما تحتاجه في رحلة نموّك على طريق واحد.',
    },
    2: { title: 'ما مجالات اهتمامك؟', subtitle: 'اختر ما يناسبك — يمكنك تعديله لاحقاً' },
    3: { title: 'لنحدد نقطة البداية المناسبة', subtitle: 'إجاباتك تساعدنا على اقتراح مستوى ومسار مناسبين لاهتماماتك.' },
    4: { title: 'ما هدفك اليومي؟', subtitle: 'كم دقيقة تريد تخصيصها يومياً لتطوير ذاتك؟' },
    5: { title: 'متى تذكيرك اليومي؟', subtitle: 'اختر الوقت المفضّل لتذكيرك بمهامك اليومية' },
  };

  return (
    <div className="flex min-h-dvh flex-col bg-neutral-50 dark:bg-neutral-950">
      <a href="#onboarding-main" className="sr-only focus:not-sr-only focus:fixed focus:top-4 focus:start-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white">
        تخطَّ إلى المحتوى
      </a>

      {/* Top bar — matches the rest of the website */}
      <div className="flex items-center justify-between gap-3 px-4 py-3 pt-[calc(0.75rem+env(safe-area-inset-top))] sm:px-6">
        <Link
          to="/"
          aria-label="العودة إلى الصفحة الرئيسية"
          className="inline-flex h-11 items-center rounded-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
        >
          <BrandMark size="sm" tagline />
        </Link>
        <button
          type="button"
          onClick={() => void handleSkipOnboarding()}
          disabled={submitting}
          className="inline-flex min-h-9 items-center rounded-xl px-3 text-sm font-bold text-neutral-600 transition-colors hover:bg-neutral-200/70 hover:text-neutral-900 disabled:opacity-50 dark:text-neutral-400 dark:hover:bg-neutral-800 dark:hover:text-neutral-100"
        >
          تخطّي
        </button>
      </div>

      {/* One bounded card instead of three detached full-width bands */}
      <main id="onboarding-main" tabIndex={-1} className="mx-auto flex w-full max-w-3xl flex-1 flex-col justify-center px-4 pb-[calc(1.5rem+env(safe-area-inset-bottom))] pt-2 outline-none sm:px-6 sm:py-8">
        <div className="card-base overflow-hidden border border-neutral-200/80 dark:border-neutral-800">
          <StepHeading step={step} title={stepCopy[step].title} subtitle={stepCopy[step].subtitle} />

          <div className="p-5 sm:p-8">
          {/* Step 1: Welcome */}
          {step === 1 && (
            <div className="space-y-6">
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
                {[
                  { icon: Sparkles, title: 'بودكاست ملهم', desc: 'حلقات في تطوير الذات' },
                  { icon: Check, title: 'مهام يومية', desc: 'خطوات صغيرة، أثر كبير' },
                  { icon: Brain, title: 'تتبّع التقدّم', desc: 'شاهد نموّك يوماً بيوم' },
                ].map((card) => (
                  <div key={card.title} className="rounded-2xl border border-neutral-200/80 bg-neutral-50/70 p-4 text-center dark:border-neutral-800 dark:bg-neutral-900/60">
                    <div className="mx-auto mb-3 flex h-11 w-11 items-center justify-center rounded-xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
                      <card.icon size={22} aria-hidden="true" />
                    </div>
                    <h2 className="text-sm font-bold text-neutral-900 dark:text-white">{card.title}</h2>
                    <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">{card.desc}</p>
                  </div>
                ))}
              </div>
              <p className="rounded-xl bg-primary-50/70 px-4 py-3 text-center text-sm font-semibold text-primary-800 dark:bg-primary-900/20 dark:text-primary-200">
                لنبدأ بتخصيص تجربتك في خطوات سريعة
              </p>
            </div>
          )}

          {/* Step 2: Interests */}
          {step === 2 && (
            <div className="space-y-4">
              <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
                {interestOptions.map((opt) => {
                  const selected = selectedInterests.includes(opt.id);
                  return (
                    <button
                      key={opt.id}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => toggleInterest(opt.id)}
                      className={`relative flex min-h-24 flex-col items-center justify-center gap-2 rounded-2xl border p-3.5 text-center transition-colors sm:min-h-28 sm:p-4 ${
                        selected
                          ? 'border-primary-600 bg-primary-50 ring-1 ring-primary-600 dark:bg-primary-900/20'
                          : 'border-neutral-200 bg-white hover:border-primary-300 dark:border-neutral-700 dark:bg-neutral-900 dark:hover:border-primary-700'
                      }`}
                    >
                      {selected && (
                        <span className="absolute top-2 left-2 flex h-5 w-5 items-center justify-center rounded-full bg-primary-600 text-white">
                          <Check size={12} strokeWidth={3} aria-hidden="true" />
                        </span>
                      )}
                      <span
                        className={`flex h-11 w-11 items-center justify-center rounded-xl transition-colors ${
                          selected
                            ? 'bg-primary-600 text-white'
                            : 'bg-neutral-100 text-neutral-500 dark:bg-neutral-800 dark:text-neutral-400'
                        }`}
                      >
                        <opt.icon size={22} aria-hidden="true" />
                      </span>
                      <span className="text-sm font-bold text-neutral-900 dark:text-white">
                        {opt.label}
                      </span>
                    </button>
                  );
                })}
              </div>

              <p aria-live="polite" className="text-center text-sm font-semibold text-primary-700 dark:text-primary-300">
                {selectedInterests.length > 0
                  ? `تم اختيار ${selectedInterests.length} ${selectedInterests.length === 1 ? 'مجال' : 'مجالات'}`
                  : 'اختر مجالاً واحداً على الأقل للمتابعة'}
              </p>
            </div>
          )}

          {/* Step 3: Diagnostic */}
          {step === 3 && (
            <div>
              {diagnosticLoading ? (
                <div className="flex items-center justify-center gap-3 rounded-2xl border border-neutral-200 bg-neutral-50/70 py-12 text-neutral-600 dark:border-neutral-800 dark:bg-neutral-900/60 dark:text-neutral-400" role="status">
                  <Loader2 size={20} className="animate-spin" aria-hidden="true" />
                  <span className="text-sm font-medium">نجهّز الأسئلة والمسار المناسب...</span>
                </div>
              ) : diagnosticError ? (
                <div className="rounded-2xl border border-error-200 bg-error-50 p-5 text-error-700 dark:border-error-900/40 dark:bg-error-900/10 dark:text-error-300">
                  <div className="flex items-start gap-3">
                    <div className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-xl bg-error-100 dark:bg-error-900/30">
                      <AlertCircle size={20} aria-hidden="true" />
                    </div>
                    <div className="flex-1">
                      <p className="font-bold">تعذّر تجهيز اختبار تحديد المستوى</p>
                      <p className="mt-1 text-sm leading-relaxed">{diagnosticError}</p>
                      <button
                        type="button"
                        onClick={() => setDiagnosticRetry((current) => current + 1)}
                        className="mt-3 inline-flex min-h-9 items-center text-sm font-bold underline underline-offset-2"
                      >
                        حاول مرة أخرى
                      </button>
                    </div>
                  </div>
                </div>
              ) : (
                <div className="space-y-4">
                  {diagnosticNotice && (
                    <div className="rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm leading-relaxed text-amber-800 dark:border-amber-900/40 dark:bg-amber-900/20 dark:text-amber-200">
                      {diagnosticNotice}
                    </div>
                  )}

                  {diagnosticQuestions.map((question, questionIndex) => (
                    <DiagnosticQuestionCard
                      key={question.id}
                      question={question}
                      index={questionIndex}
                      selected={diagnosticAnswers[questionIndex] ?? null}
                      result={diagnosticResult}
                      onSelect={handleDiagnosticSelect}
                    />
                  ))}

                  {diagnosticResult && (
                    <div className="rounded-2xl border border-primary-200 bg-primary-50 p-5 dark:border-primary-900/50 dark:bg-primary-900/20">
                      <div className="flex items-start gap-3">
                        <div className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-xl bg-primary-600 text-white">
                          <Sparkles size={18} aria-hidden="true" />
                        </div>
                        <div>
                          <p className="font-extrabold text-primary-900 dark:text-primary-100">
                            مستواك المبدئي: {diagnosticLevelLabel(diagnosticResult.level)}
                          </p>
                          <p className="mt-1 text-sm leading-relaxed text-primary-800 dark:text-primary-200">
                            {recommendedPath
                              ? `المسار المقترح لك: ${recommendedPath.title}`
                              : 'لم نجد مساراً منشوراً يطابق اهتماماتك حالياً؛ ستجد بقية المسارات في صفحة التعلّم.'}
                          </p>
                          <p className="mt-2 text-xs leading-relaxed text-primary-700 dark:text-primary-300">
                            {diagnosticSource === 'published_review'
                              ? 'التقدير مبني على إجاباتك عن أسئلة مراجعات منشورة.'
                              : 'هذا تقدير ذاتي مبدئي، ويمكنك تغيير المسار أو مستواه في أي وقت.'}
                          </p>
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              )}
            </div>
          )}

          {/* Step 4: Daily Goal */}
          {step === 4 && (
            <div className="space-y-3">
              {goalOptions.map((goal) => {
                const selected = dailyGoal === goal.minutes;
                return (
                  <button
                    key={goal.minutes}
                    type="button"
                    aria-pressed={selected}
                    onClick={() => setDailyGoal(goal.minutes)}
                    className={`flex w-full min-h-20 items-center gap-4 rounded-2xl border p-4 text-right transition-colors sm:p-5 ${
                      selected
                        ? 'border-primary-600 bg-primary-50 ring-1 ring-primary-600 dark:bg-primary-900/20'
                        : 'border-neutral-200 bg-white hover:border-primary-300 dark:border-neutral-700 dark:bg-neutral-900 dark:hover:border-primary-700'
                    }`}
                  >
                    <span className={`flex h-12 w-12 flex-shrink-0 items-center justify-center rounded-xl transition-colors sm:h-14 sm:w-14 ${
                      selected
                        ? 'bg-primary-600 text-white'
                        : 'bg-neutral-100 text-neutral-500 dark:bg-neutral-800 dark:text-neutral-400'
                    }`}>
                      <Clock size={24} aria-hidden="true" />
                    </span>
                    <span className="min-w-0 flex-1">
                      <span className="block text-lg font-extrabold text-neutral-900 dark:text-white">{goal.label}</span>
                      <span className="block text-sm text-neutral-500 dark:text-neutral-400">{goal.subtitle}</span>
                    </span>
                    {selected && <Check size={20} className="flex-shrink-0 text-primary-600" aria-hidden="true" />}
                  </button>
                );
              })}
            </div>
          )}

          {/* Step 5: Reminder Time */}
          {step === 5 && (
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
              {timeSlots.map((slot) => {
                const selected = reminderTime === slot.value;
                return (
                  <button
                    key={slot.value}
                    type="button"
                    aria-pressed={selected}
                    onClick={() => setReminderTime(slot.value)}
                    className={`flex flex-col items-center gap-1 rounded-2xl border p-4 text-center transition-colors sm:p-5 ${
                      selected
                        ? 'border-primary-600 bg-primary-50 ring-1 ring-primary-600 dark:bg-primary-900/20'
                        : 'border-neutral-200 bg-white hover:border-primary-300 dark:border-neutral-700 dark:bg-neutral-900 dark:hover:border-primary-700'
                    }`}
                  >
                    <span
                      className={`mb-1 flex h-10 w-10 items-center justify-center rounded-xl transition-colors ${
                        selected
                          ? 'bg-primary-600 text-white'
                          : 'bg-neutral-100 text-neutral-500 dark:bg-neutral-800 dark:text-neutral-400'
                      }`}
                    >
                      <Clock size={20} aria-hidden="true" />
                    </span>
                    <span className="text-sm font-bold text-neutral-900 dark:text-white">
                      {slot.label}
                    </span>
                    <span className="text-xs text-neutral-500 dark:text-neutral-400">{slot.subtitle}</span>
                  </button>
                );
              })}
            </div>
          )}
          </div>

          {/* Navigation — attached to the same card */}
          <div className="flex flex-wrap items-center gap-3 border-t border-neutral-200/80 bg-neutral-50/70 px-5 py-4 dark:border-neutral-800 dark:bg-neutral-900/40 sm:px-8">
            {error && (
              <div role="alert" aria-live="assertive" className="w-full rounded-xl bg-error-50 px-4 py-3 text-center text-sm font-medium text-error-700 dark:bg-error-900/20 dark:text-error-300">
                {error}
              </div>
            )}

            {step > 1 && (
              <Button variant="secondary" size="md" onClick={handleBack} disabled={submitting}>
                <ArrowRight size={18} aria-hidden="true" />
                السابق
              </Button>
            )}

            <div className="flex-1" />

            {step === 3 && (
              <Button variant="ghost" size="md" onClick={handleNext} disabled={submitting}>
                تخطّي الاختبار
              </Button>
            )}

            {step < 5 ? (
              <Button
                variant="primary"
                size="md"
                onClick={handleNext}
                disabled={!canProceed()}
                rightIcon={<ArrowLeft size={18} aria-hidden="true" />}
              >
                التالي
              </Button>
            ) : (
              <Button
                variant="primary"
                size="md"
                onClick={handleFinish}
                disabled={submitting}
                rightIcon={submitting ? <Loader2 size={18} className="animate-spin" /> : <Check size={18} aria-hidden="true" />}
              >
                {submitting ? 'جارٍ الحفظ...' : 'ابدأ الآن'}
              </Button>
            )}
          </div>
        </div>
      </main>
    </div>
  );
}
