import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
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

export default function OnboardingPage({ returnTo }: { returnTo?: string } = {}) {
  const { user, profile, refreshProfile } = useAuth();
  const navigate = useNavigate();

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

  const handleFinish = async () => {
    if (!user || !diagnosticResult) return;
    setSubmitting(true);
    setError(null);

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

    const { error: updateError } = await supabase
      .from('profiles')
      .update({
        interests: selectedInterests,
        daily_goal_minutes: dailyGoal,
        reminder_time: reminderTime,
        onboarded: true,
        updated_at: new Date().toISOString(),
      })
      .eq('id', user!.id);

    if (updateError) {
      setError(updateError.message);
      setSubmitting(false);
      return;
    }

    await refreshProfile();
    const destination = returnTo
      || (recommendedPath ? `/learning-paths?recommended=${encodeURIComponent(recommendedPath.id)}` : '/');
    navigate(destination, { replace: true });
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-neutral-50 to-primary-50 dark:from-neutral-950 dark:to-neutral-900 flex flex-col">
      {/* Progress bar */}
      <div className="px-4 pt-6 pb-2">
        <div className="max-w-2xl mx-auto">
          <div className="flex items-center justify-between mb-3">
            <div className="flex items-center gap-2">
              <div className="flex items-center justify-center w-8 h-8 rounded-lg bg-primary-600 text-white">
                <Sparkles size={16} />
              </div>
              <span className="font-extrabold text-neutral-900 dark:text-white">Sada</span>
            </div>
            <span className="text-sm font-semibold text-neutral-500 dark:text-neutral-400">
              الخطوة {step} من 5
            </span>
          </div>
          <div className="flex gap-1.5">
            {[1, 2, 3, 4, 5].map((s) => (
              <div
                key={s}
                className={`flex-1 h-1.5 rounded-full transition-all duration-300 ${
                  s <= step ? 'bg-primary-600' : 'bg-neutral-200 dark:bg-neutral-700'
                }`}
              />
            ))}
          </div>
        </div>
      </div>

      {/* Content */}
      <div className="flex-1 flex items-center justify-center px-4 py-6">
        <div className="w-full max-w-2xl animate-fade-in">
          {/* Step 1: Welcome */}
          {step === 1 && (
            <div className="text-center animate-scale-in">
              <div className="w-24 h-24 rounded-3xl bg-gradient-to-br from-primary-500 to-primary-700 flex items-center justify-center text-white mx-auto mb-6 shadow-glow">
                <Sparkles size={44} />
              </div>
              <h1 className="text-2xl lg:text-3xl font-extrabold text-neutral-900 dark:text-white mb-3">
                أهلاً بك في Sada، {displayName}
              </h1>
              <p className="text-neutral-600 dark:text-neutral-400 text-lg leading-relaxed max-w-lg mx-auto mb-8">
                Sada منصّة عربية لتطوير الذات، تجمع بين البودكاست الملهم، المهام العملية،
                وتتبّع تقدّمك الشخصي — كل ما تحتاجه في رحلة نموّك على طريق واحد.
              </p>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 mb-8">
                {[
                  { icon: Sparkles, title: 'بودكاست ملهم', desc: 'حلقات في تطوير الذات' },
                  { icon: Check, title: 'مهام يومية', desc: 'خطوات صغيرة، أثر كبير' },
                  { icon: Brain, title: 'تتبّع التقدّم', desc: 'شاهد نموّك يوماً بيوم' },
                ].map((card, i) => (
                  <div
                    key={i}
                    className="card-base p-5 text-center animate-fade-in-up"
                    style={{ animationDelay: `${i * 100}ms` }}
                  >
                    <div className="w-11 h-11 rounded-xl bg-primary-100 dark:bg-primary-900/30 flex items-center justify-center text-primary-600 dark:text-primary-400 mx-auto mb-3">
                      <card.icon size={22} />
                    </div>
                    <h3 className="font-bold text-neutral-900 dark:text-white text-sm">{card.title}</h3>
                    <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-1">{card.desc}</p>
                  </div>
                ))}
              </div>

              <p className="text-sm text-neutral-400 mb-6">
                لنبدأ بتخصيص تجربتك في خطوات سريعة
              </p>
            </div>
          )}

          {/* Step 2: Interests */}
          {step === 2 && (
            <div className="animate-fade-in">
              <div className="text-center mb-6">
                <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white mb-2">
                  ما مجالات اهتمامك؟
                </h2>
                <p className="text-neutral-500 dark:text-neutral-400">
                  اختر ما يناسبك — يمكنك تعديله لاحقاً
                </p>
              </div>

              <div className="grid grid-cols-2 lg:grid-cols-3 gap-3">
                {interestOptions.map((opt) => {
                  const selected = selectedInterests.includes(opt.id);
                  return (
                    <button
                      key={opt.id}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => toggleInterest(opt.id)}
                      className={`relative flex min-h-28 flex-col items-center gap-2 p-4 rounded-2xl border-2 transition-all duration-200 ${
                        selected
                          ? 'border-primary-600 bg-primary-50 dark:bg-primary-900/20 shadow-sm'
                          : 'border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 hover:border-primary-300'
                      }`}
                    >
                      {selected && (
                        <div className="absolute top-2 left-2 w-5 h-5 rounded-full bg-primary-600 flex items-center justify-center text-white animate-scale-in">
                          <Check size={12} strokeWidth={3} />
                        </div>
                      )}
                      <div
                        className={`w-12 h-12 rounded-xl flex items-center justify-center transition-colors ${
                          selected
                            ? 'bg-primary-600 text-white'
                            : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-500 dark:text-neutral-400'
                        }`}
                      >
                        <opt.icon size={24} />
                      </div>
                      <span className="text-sm font-bold text-neutral-900 dark:text-white text-center">
                        {opt.label}
                      </span>
                    </button>
                  );
                })}
              </div>

              {selectedInterests.length > 0 && (
                <p aria-live="polite" className="text-center text-sm text-primary-600 dark:text-primary-400 font-semibold mt-4 animate-fade-in">
                  تم اختيار {selectedInterests.length} {selectedInterests.length === 1 ? 'مجال' : 'مجالات'}
                </p>
              )}
            </div>
          )}

          {/* Step 3: Diagnostic */}
          {step === 3 && (
            <div className="animate-fade-in">
              <div className="text-center mb-6">
                <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white mb-2">
                  لنحدد نقطة البداية المناسبة
                </h2>
                <p className="text-neutral-500 dark:text-neutral-400">
                  إجاباتك تساعدنا على اقتراح مستوى ومسار مناسبين لاهتماماتك.
                </p>
              </div>

              {diagnosticLoading ? (
                <div className="flex items-center justify-center gap-3 py-12 text-neutral-500" role="status">
                  <Loader2 size={20} className="animate-spin" />
                  نجهّز الأسئلة والمسار المناسب...
                </div>
              ) : diagnosticError ? (
                <div className="rounded-2xl border border-error-200 bg-error-50 p-4 text-error-700 dark:border-error-900/40 dark:bg-error-900/10 dark:text-error-300">
                  <div className="flex items-start gap-3">
                    <AlertCircle size={20} className="mt-0.5 shrink-0" />
                    <div className="flex-1">
                      <p className="font-bold">تعذّر تجهيز اختبار تحديد المستوى</p>
                      <p className="mt-1 text-sm">{diagnosticError}</p>
                      <button
                        type="button"
                        onClick={() => setDiagnosticRetry((current) => current + 1)}
                        className="mt-3 text-sm font-bold underline"
                      >
                        حاول مرة أخرى
                      </button>
                    </div>
                  </div>
                </div>
              ) : (
                <div className="space-y-4">
                  {diagnosticNotice && (
                    <div className="rounded-xl bg-amber-50 px-4 py-3 text-sm text-amber-800 dark:bg-amber-900/20 dark:text-amber-200">
                      {diagnosticNotice}
                    </div>
                  )}
                  {diagnosticQuestions.map((question, questionIndex) => (
                    <fieldset key={question.id} className="rounded-2xl border border-neutral-200 bg-white p-4 dark:border-neutral-700 dark:bg-neutral-900">
                      <legend className="px-1 text-sm font-bold text-neutral-900 dark:text-white">
                        {questionIndex + 1}. {question.prompt}
                      </legend>
                      {question.sourceTitle && (
                        <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">
                          من مراجعة حلقة: {question.sourceTitle}
                        </p>
                      )}
                      <div className="mt-3 grid gap-2">
                        {question.options.map((option, optionIndex) => {
                          const optionValue = optionIndex + 1;
                          const selected = diagnosticAnswers[questionIndex] === optionValue;
                          return (
                            <button
                              key={`${question.id}-${optionIndex}`}
                              type="button"
                              aria-pressed={selected}
                              onClick={() => setDiagnosticAnswers((current) => {
                                const next = [...current];
                                next[questionIndex] = optionValue;
                                return next;
                              })}
                              className={`rounded-xl border px-3 py-2.5 text-right text-sm transition ${
                                selected
                                  ? 'border-primary-600 bg-primary-50 font-semibold text-primary-800 dark:bg-primary-900/20 dark:text-primary-200'
                                  : 'border-neutral-200 text-neutral-700 hover:border-primary-300 dark:border-neutral-700 dark:text-neutral-300'
                              }`}
                            >
                              {option}
                            </button>
                          );
                        })}
                      </div>
                      {diagnosticResult
                        && question.correctOption !== undefined
                        && diagnosticAnswers[questionIndex] !== null
                        && (
                          <div className={`mt-3 rounded-xl px-3 py-2 text-sm ${
                            diagnosticAnswers[questionIndex] === question.correctOption
                              ? 'bg-success-50 text-success-800 dark:bg-success-900/20 dark:text-success-200'
                              : 'bg-amber-50 text-amber-800 dark:bg-amber-900/20 dark:text-amber-200'
                          }`}>
                            <p className="font-bold">
                              {diagnosticAnswers[questionIndex] === question.correctOption
                                ? 'إجابة صحيحة'
                                : `الإجابة الصحيحة: ${question.options[question.correctOption - 1]}`}
                            </p>
                            {question.explanation && <p className="mt-1 leading-6">{question.explanation}</p>}
                          </div>
                        )}
                    </fieldset>
                  ))}

                  {diagnosticResult && (
                    <div className="rounded-2xl border border-primary-200 bg-primary-50 p-4 dark:border-primary-900/50 dark:bg-primary-900/20">
                      <p className="font-extrabold text-primary-900 dark:text-primary-100">
                        مستواك المبدئي: {diagnosticLevelLabel(diagnosticResult.level)}
                      </p>
                      <p className="mt-1 text-sm text-primary-800 dark:text-primary-200">
                        {recommendedPath
                          ? `المسار المقترح لك: ${recommendedPath.title}`
                          : 'لم نجد مساراً منشوراً يطابق اهتماماتك حالياً؛ ستجد بقية المسارات في صفحة التعلّم.'}
                      </p>
                      <p className="mt-2 text-xs text-primary-700 dark:text-primary-300">
                        {diagnosticSource === 'published_review'
                          ? 'التقدير مبني على إجاباتك عن أسئلة مراجعات منشورة.'
                          : 'هذا تقدير ذاتي مبدئي، ويمكنك تغيير المسار أو مستواه في أي وقت.'}
                      </p>
                    </div>
                  )}
                </div>
              )}
            </div>
          )}

          {/* Step 4: Daily Goal */}
          {step === 4 && (
            <div className="animate-fade-in">
              <div className="text-center mb-6">
                <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white mb-2">
                  ما هدفك اليومي؟
                </h2>
                <p className="text-neutral-500 dark:text-neutral-400">
                  كم دقيقة تريد تخصيصها يومياً لتطوير ذاتك؟
                </p>
              </div>
              <div className="space-y-3">
                {goalOptions.map((goal) => {
                  const selected = dailyGoal === goal.minutes;
                  return (
                    <button
                      key={goal.minutes}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => setDailyGoal(goal.minutes)}
                      className={`w-full flex min-h-20 items-center gap-4 p-5 rounded-2xl border-2 transition-all duration-200 ${
                        selected
                          ? 'border-primary-600 bg-primary-50 dark:bg-primary-900/20 shadow-sm'
                          : 'border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 hover:border-primary-300'
                      }`}
                    >
                      <div className={`w-14 h-14 rounded-2xl flex items-center justify-center ${
                        selected
                          ? 'bg-primary-600 text-white'
                          : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-500 dark:text-neutral-400'
                      }`}>
                        <Clock size={26} />
                      </div>
                      <div className="text-right flex-1">
                        <h3 className="text-lg font-extrabold text-neutral-900 dark:text-white">{goal.label}</h3>
                        <p className="text-sm text-neutral-500 dark:text-neutral-400">{goal.subtitle}</p>
                      </div>
                      {selected && <Check size={20} className="text-primary-600" />}
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {/* Step 5: Reminder Time */}
          {step === 5 && (
            <div className="animate-fade-in">
              <div className="text-center mb-6">
                <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white mb-2">
                  متى تذكيرك اليومي؟
                </h2>
                <p className="text-neutral-500 dark:text-neutral-400">
                  اختر الوقت المفضّل لتذكيرك بمهامك اليومية
                </p>
              </div>

              <div className="grid grid-cols-2 lg:grid-cols-3 gap-3">
                {timeSlots.map((slot) => {
                  const selected = reminderTime === slot.value;
                  return (
                    <button
                      key={slot.value}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => setReminderTime(slot.value)}
                      className={`flex flex-col items-center gap-1 p-5 rounded-2xl border-2 transition-all duration-200 ${
                        selected
                          ? 'border-primary-600 bg-primary-50 dark:bg-primary-900/20 shadow-sm'
                          : 'border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 hover:border-primary-300'
                      }`}
                    >
                      <div
                        className={`w-10 h-10 rounded-xl flex items-center justify-center mb-1 transition-colors ${
                          selected
                            ? 'bg-primary-600 text-white'
                            : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-400'
                        }`}
                      >
                        <Clock size={20} />
                      </div>
                      <span className="font-bold text-neutral-900 dark:text-white text-sm">
                        {slot.label}
                      </span>
                      <span className="text-xs text-neutral-400">{slot.subtitle}</span>
                    </button>
                  );
                })}
              </div>

              {error && (
                <div role="alert" aria-live="assertive" className="mt-4 px-4 py-3 rounded-xl bg-error-50 dark:bg-error-900/20 text-error-600 dark:text-error-400 text-sm font-medium text-center">
                  {error}
                </div>
              )}
            </div>
          )}
        </div>
      </div>

      {/* Navigation buttons */}
      <div className="px-4 pb-8 pt-2">
        <div className="max-w-2xl mx-auto flex items-center gap-3">
          {step > 1 && (
            <Button variant="secondary" size="md" onClick={handleBack} disabled={submitting}>
              <ArrowRight size={18} />
              السابق
            </Button>
          )}

          <div className="flex-1" />

          {step < 5 ? (
            <Button
              variant="primary"
              size="md"
              onClick={handleNext}
              disabled={!canProceed()}
              rightIcon={<ArrowLeft size={18} />}
            >
              التالي
            </Button>
          ) : (
            <Button
              variant="primary"
              size="md"
              onClick={handleFinish}
              disabled={submitting}
              rightIcon={submitting ? <Loader2 size={18} className="animate-spin" /> : <Check size={18} />}
            >
              {submitting ? 'جارٍ الحفظ...' : 'ابدأ الآن'}
            </Button>
          )}
        </div>
      </div>
    </div>
  );
}
