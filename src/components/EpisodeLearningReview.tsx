import { useEffect, useState } from 'react';
import { AlertCircle, BookOpenCheck, CheckCircle2, ExternalLink, HelpCircle, Lightbulb, Loader2, RotateCcw, Send, Sparkles } from 'lucide-react';
import { episodeReviewProgress, isEpisodeReviewUnlocked, scoreEpisodeReview, type ReviewQuestion } from '@/lib/episodeReview';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/context/AuthContext';

interface EpisodeReview {
  episode_id: string;
  key_point_1: string;
  key_point_2: string;
  key_point_3: string;
  practical_idea: string;
  reflection_question: string;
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
  source_label: string;
  source_url: string;
  completion_threshold: number;
};

function questionsFromReview(review: EpisodeReview): ReviewQuestion[] {
  return [1, 2, 3].map((number) => ({
    prompt: review[`question_${number}` as 'question_1' | 'question_2' | 'question_3'],
    options: review[`options_${number}` as 'options_1' | 'options_2' | 'options_3'],
    correctOption: review[`correct_option_${number}` as 'correct_option_1' | 'correct_option_2' | 'correct_option_3'],
    explanation: review[`explanation_${number}` as 'explanation_1' | 'explanation_2' | 'explanation_3'],
  }));
}

export function EpisodeLearningReview({
  episodeId,
  currentTime,
  duration,
}: {
  episodeId: string;
  currentTime: number;
  duration: number;
}) {
  const { user } = useAuth();
  const [review, setReview] = useState<EpisodeReview | null>(null);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [answers, setAnswers] = useState<Array<number | null>>([null, null, null]);
  const [submitted, setSubmitted] = useState(false);
  const [savingAttempt, setSavingAttempt] = useState(false);
  const [attemptError, setAttemptError] = useState<string | null>(null);

  useEffect(() => {
    let cancelled = false;
    setReview(null);
    setLoading(true);
    setLoadError(null);
    setAnswers([null, null, null]);
    setSubmitted(false);
    if (episodeId.includes(':')) {
      setLoading(false);
      return;
    }

    void Promise.resolve(supabase
      .from('episode_learning_reviews')
      .select('*')
      .eq('episode_id', episodeId)
      .eq('is_published', true)
      .maybeSingle()
    ).then(({ data, error }) => {
        if (cancelled) return;
        if (error) {
          setLoadError('تعذّر تحميل مراجعة الحلقة حالياً.');
          console.error('Loading episode learning review failed:', error);
        } else {
          setReview(data as EpisodeReview | null);
        }
        setLoading(false);
      })
      .catch((error: unknown) => {
        if (cancelled) return;
        console.error('Loading episode learning review failed:', error);
        setLoadError('تعذّر تحميل مراجعة الحلقة حالياً.');
        setLoading(false);
      });

    return () => { cancelled = true; };
  }, [episodeId]);

  if (loading) {
    return (
      <section className="mt-5 rounded-2xl border border-neutral-200 bg-white/80 p-4 dark:border-neutral-800 dark:bg-neutral-900/80" aria-label="مراجعة الحلقة">
        <Loader2 className="mx-auto animate-spin text-primary-600" size={20} />
      </section>
    );
  }
  if (loadError) {
    return (
      <section role="alert" className="mt-5 flex items-center gap-2 rounded-2xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-800 dark:border-amber-900 dark:bg-amber-950/30 dark:text-amber-200">
        <AlertCircle size={17} /> {loadError}
      </section>
    );
  }
  if (!review) return null;

  const progress = episodeReviewProgress(currentTime, duration);
  const unlocked = isEpisodeReviewUnlocked(currentTime, duration, review.completion_threshold);
  const questions = questionsFromReview(review);
  const score = scoreEpisodeReview(questions, answers);

  const saveAttempt = async () => {
    if (!user || answers.some((answer) => answer === null)) return;
    setSavingAttempt(true);
    setAttemptError(null);
    const selectedAnswers = answers as number[];
    const { error } = await supabase
      .from('episode_review_attempts')
      .insert({
        user_id: user.id,
        episode_id: episodeId,
        score: score ?? 0,
        answers: selectedAnswers,
      });
    if (error) {
      console.error('Saving episode review attempt failed:', error);
      setAttemptError('تعذّر حفظ نتيجة المراجعة في مساحة المراجعة الشخصية.');
    }
    setSavingAttempt(false);
  };

  return (
    <section className="mt-5 rounded-2xl border border-primary-200 bg-white/90 p-4 shadow-sm dark:border-primary-900 dark:bg-neutral-900/90 sm:p-5" aria-labelledby="episode-review-title">
      <div className="mb-4 flex items-start gap-3">
        <span className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/40 dark:text-primary-300">
          <BookOpenCheck size={20} />
        </span>
        <div className="min-w-0 flex-1">
          <h3 id="episode-review-title" className="font-extrabold text-neutral-900 dark:text-white">مراجعة وتثبيت التعلّم</h3>
          <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">
            مراجعة محررة للحلقة، وتظهر بعد الاستماع إلى {review.completion_threshold}% منها.
          </p>
        </div>
      </div>

      {!unlocked ? (
        <div className="rounded-xl bg-neutral-50 p-4 dark:bg-neutral-800/60">
          <div className="mb-2 flex items-center justify-between text-xs font-bold text-neutral-600 dark:text-neutral-300">
            <span>أكمل الاستماع لفتح المراجعة</span>
            <span dir="ltr">{Math.floor(progress)}% / {review.completion_threshold}%</span>
          </div>
          <div className="h-2 overflow-hidden rounded-full bg-neutral-200 dark:bg-neutral-700" role="progressbar" aria-valuenow={Math.floor(progress)} aria-valuemin={0} aria-valuemax={100}>
            <div className="h-full rounded-full bg-primary-600 transition-all" style={{ width: `${progress}%` }} />
          </div>
        </div>
      ) : (
        <div className="space-y-5">
          <div>
            <h4 className="mb-2 flex items-center gap-2 text-sm font-bold text-neutral-800 dark:text-neutral-100">
              <Sparkles size={16} className="text-accent-500" /> 3 نقاط رئيسية
            </h4>
            <ol className="list-decimal space-y-2 pe-5 text-sm leading-7 text-neutral-700 dark:text-neutral-300">
              {[review.key_point_1, review.key_point_2, review.key_point_3].map((point, index) => <li key={index}>{point}</li>)}
            </ol>
          </div>

          <div className="rounded-xl bg-accent-50 p-3 dark:bg-accent-900/20">
            <h4 className="mb-1 flex items-center gap-2 text-sm font-bold text-accent-800 dark:text-accent-200">
              <Lightbulb size={16} /> فكرة للتطبيق العملي
            </h4>
            <p className="text-sm leading-6 text-neutral-700 dark:text-neutral-300">{review.practical_idea}</p>
          </div>

          <div className="rounded-xl bg-primary-50 p-3 dark:bg-primary-900/20">
            <h4 className="mb-1 flex items-center gap-2 text-sm font-bold text-primary-800 dark:text-primary-200">
              <HelpCircle size={16} /> سؤال للتأمل
            </h4>
            <p className="text-sm leading-6 text-neutral-700 dark:text-neutral-300">{review.reflection_question}</p>
          </div>

          <div>
            <h4 className="mb-3 text-sm font-bold text-neutral-800 dark:text-neutral-100">اختبر فهمك</h4>
            <div className="space-y-4">
              {questions.map((question, questionIndex) => (
                <fieldset key={questionIndex} className="space-y-2">
                  <legend className="mb-2 text-sm font-semibold text-neutral-800 dark:text-neutral-200">
                    {questionIndex + 1}. {question.prompt}
                  </legend>
                  {question.options.map((option, optionIndex) => {
                    const isCorrect = submitted && optionIndex + 1 === question.correctOption;
                    const isWrongAnswer = submitted && answers[questionIndex] === optionIndex + 1 && !isCorrect;
                    return (
                      <label key={optionIndex} className={`flex cursor-pointer items-start gap-2 rounded-lg border p-2.5 text-sm ${
                        isCorrect
                          ? 'border-emerald-300 bg-emerald-50 dark:border-emerald-800 dark:bg-emerald-900/20'
                          : isWrongAnswer
                            ? 'border-rose-300 bg-rose-50 dark:border-rose-800 dark:bg-rose-900/20'
                            : 'border-neutral-200 dark:border-neutral-700'
                      }`}>
                        <input
                          type="radio"
                          name={`${episodeId}-review-${questionIndex}`}
                          value={optionIndex + 1}
                          checked={answers[questionIndex] === optionIndex + 1}
                          disabled={submitted}
                          onChange={() => setAnswers((current) => current.map((answer, index) => index === questionIndex ? optionIndex + 1 : answer))}
                          className="mt-1 accent-primary-600"
                        />
                        <span className="flex-1">{option}</span>
                        {isCorrect && <CheckCircle2 size={16} className="mt-0.5 flex-shrink-0 text-emerald-600" />}
                      </label>
                    );
                  })}
                  {submitted && (
                    <p className="rounded-lg bg-neutral-50 p-2 text-xs leading-5 text-neutral-600 dark:bg-neutral-800 dark:text-neutral-300">
                      {question.explanation}
                    </p>
                  )}
                </fieldset>
              ))}
            </div>
            {submitted ? (
              <>
                <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
                  <p className="text-sm font-extrabold text-neutral-800 dark:text-neutral-100">
                    نتيجتك: {score ?? 0} من 3
                  </p>
                  <button type="button" onClick={() => { setAnswers([null, null, null]); setSubmitted(false); }} className="inline-flex items-center gap-2 rounded-lg px-3 py-2 text-sm font-bold text-primary-700 hover:bg-primary-50 dark:text-primary-300 dark:hover:bg-primary-900/30">
                    <RotateCcw size={15} /> حاول مرة أخرى
                  </button>
                </div>
                {attemptError && <p role="alert" className="mt-2 text-xs text-rose-600 dark:text-rose-400">{attemptError}</p>}
              </>
            ) : (
              <button
                type="button"
                disabled={answers.some((answer) => answer === null) || savingAttempt}
                onClick={() => {
                  setSubmitted(true);
                  void saveAttempt();
                }}
                className="mt-4 inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white disabled:cursor-not-allowed disabled:opacity-50"
              >
                {savingAttempt ? <Loader2 size={15} className="animate-spin" /> : <Send size={15} />}
                {savingAttempt ? 'جارٍ الحفظ…' : 'اعرض النتيجة'}
              </button>
            )}
          </div>

          <a href={review.source_url} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1.5 text-xs font-semibold text-primary-700 underline dark:text-primary-300">
            المصدر للتحقق: {review.source_label} <ExternalLink size={13} />
          </a>
        </div>
      )}
    </section>
  );
}
