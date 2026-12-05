import { useEffect, useRef, useState } from 'react';
import { CheckCircle2, Pause, Play, RotateCcw, Sparkles } from 'lucide-react';
import { useMediaQuery } from '@/hooks/useMediaQuery';
import { trackEvent } from '@/lib/analytics';
import { Percent } from '@/components/ui';

const THRESHOLD = 90;
const DEMO_DURATION = 5200;

/**
 * A clearly-labelled simulation of the product — not a real episode, not a
 * real listener. The 90% threshold is the only factual number: it mirrors
 * COMPLETION_RATIO in AudioPlayerContext and the database completion trigger.
 */
export function HeroDemo() {
  const reducedMotion = useMediaQuery('(prefers-reduced-motion: reduce)');
  const [progress, setProgress] = useState(0);
  const [playing, setPlaying] = useState(false);
  const [done, setDone] = useState(false);
  const progressRef = useRef(0);

  useEffect(() => {
    trackEvent('hero_view');
  }, []);

  // Reduced motion: show the endpoint immediately, never animate a fake clock.
  useEffect(() => {
    if (!reducedMotion) return;
    progressRef.current = THRESHOLD;
    setProgress(THRESHOLD);
    setDone(true);
    setPlaying(false);
  }, [reducedMotion]);

  useEffect(() => {
    if (!playing || done || reducedMotion) return;

    let frame = 0;
    let startedAt: number | null = null;
    const base = progressRef.current;

    const tick = (time: number) => {
      if (startedAt === null) startedAt = time;
      const ratio = Math.min(1, (time - startedAt) / DEMO_DURATION);
      const next = Math.min(THRESHOLD, base + ratio * (THRESHOLD - base));
      progressRef.current = next;
      setProgress(next);

      if (next >= THRESHOLD) {
        setDone(true);
        setPlaying(false);
        trackEvent('demo_task_revealed');
        return;
      }
      frame = window.requestAnimationFrame(tick);
    };

    frame = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(frame);
  }, [playing, done, reducedMotion]);

  const replay = () => {
    progressRef.current = 0;
    setProgress(0);
    setDone(false);
    setPlaying(!reducedMotion);
  };

  return (
    <div className="relative">
      <div className="pointer-events-none absolute -inset-4 rounded-[2.5rem] bg-gradient-to-bl from-primary-500/20 via-transparent to-accent-400/20 blur-2xl" />
      <div className="relative overflow-hidden rounded-[1.75rem] border border-neutral-200/80 bg-white/95 p-5 shadow-[0_24px_70px_-24px_rgba(15,118,110,0.28)] ring-1 ring-black/[0.03] backdrop-blur dark:border-neutral-800 dark:bg-neutral-900/95 dark:ring-white/[0.04] sm:p-7">
        <div className="mb-5 flex items-center justify-between gap-3">
          <p className="inline-flex items-center gap-2 rounded-full bg-primary-50 px-3 py-1.5 text-sm font-bold text-primary-700 dark:bg-primary-900/25 dark:text-primary-300">
            <Sparkles size={15} aria-hidden="true" />
            جرّب الفكرة
          </p>
          <p className="text-xs font-semibold text-neutral-600 dark:text-neutral-400 sm:text-sm">محاكاة تفاعلية · بلا صوت</p>
        </div>

        {/* Player surface */}
        <div className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-neutral-900 via-neutral-900 to-primary-950 p-5 text-white shadow-inner dark:from-neutral-950 dark:via-neutral-950 dark:to-primary-950 sm:p-6">
          <div className="pointer-events-none absolute -end-10 -top-16 h-48 w-48 rounded-full bg-primary-500/15 blur-3xl" />
          <div className="flex items-center gap-4">
            <div className="relative flex h-16 w-16 flex-shrink-0 items-center justify-center overflow-hidden rounded-2xl bg-primary-700/40 ring-1 ring-white/10">
              <img src="/brand/sada-icon.svg" alt="" width={56} height={56} className="h-14 w-14" />
            </div>
            <div className="relative min-w-0">
              <p className="truncate font-display text-lg font-extrabold">من الاستماع إلى التطبيق</p>
              <p className="mt-1 truncate text-sm text-neutral-300">شاهد كيف يتحوّل التقدّم إلى خطوة عملية</p>
            </div>
          </div>

          {/* Animated waveform: decorative, hidden from assistive tech. */}
          <div className="mt-6 flex h-10 items-center justify-center gap-1" aria-hidden="true">
            {[12, 22, 32, 18, 28, 36, 16, 26, 34, 20, 30, 14].map((height, index) => (
              <span
                key={index}
                className="w-1.5 rounded-full bg-primary-300/80 dark:bg-primary-400/80"
                style={{ height: `${height}px`, opacity: playing ? 1 : 0.45 }}
              />
            ))}
          </div>

          <div className="mt-4">
            <div className="mb-2 flex items-center justify-between text-sm font-bold">
              <span id="demo-progress-label" className="text-neutral-300">تقدّم الاستماع</span>
              <span className="text-white"><Percent value={progress} /></span>
            </div>
            <div
              className="relative h-2.5 w-full overflow-hidden rounded-full bg-white/15"
              role="progressbar"
              aria-labelledby="demo-progress-label"
              aria-valuemin={0}
              aria-valuemax={100}
              aria-valuenow={Math.round(progress)}
            >
              <div className="flex h-full justify-start" dir="rtl">
                <div className="h-full rounded-full bg-primary-400 transition-[width] duration-75" style={{ width: `${progress}%` }} />
              </div>
              <span className="absolute top-0 h-full w-0.5 bg-accent-300" style={{ insetInlineStart: `${THRESHOLD}%` }} aria-hidden="true" />
            </div>
            <div className="mt-2 flex items-center justify-between text-xs font-semibold text-neutral-400">
              <span>البداية</span>
              <span>عتبة الاكتمال <Percent value={THRESHOLD} /></span>
            </div>
          </div>

          <div className="mt-5 flex items-center gap-3">
            <button
              type="button"
              onClick={() => setPlaying((value) => !value)}
              disabled={done || reducedMotion}
              className="inline-flex h-11 items-center gap-2 rounded-xl bg-white px-4 text-sm font-extrabold text-neutral-900 transition hover:bg-neutral-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-400 focus-visible:ring-offset-2 focus-visible:ring-offset-neutral-900 disabled:cursor-not-allowed disabled:opacity-50"
              aria-label={playing ? 'إيقاف المحاكاة مؤقتاً' : 'بدء المحاكاة'}
            >
              {playing ? <Pause size={17} aria-hidden="true" /> : <Play size={17} aria-hidden="true" />}
              {playing ? 'إيقاف مؤقت' : 'ابدأ المحاكاة'}
            </button>
            {done && (
              <button
                type="button"
                onClick={replay}
                className="inline-flex h-11 items-center gap-2 rounded-xl border border-white/25 px-4 text-sm font-bold text-white transition hover:bg-white/10"
              >
                <RotateCcw size={16} aria-hidden="true" />
                إعادة العرض
              </button>
            )}
          </div>
        </div>

        {/* The moment the threshold is crossed: an actionable task appears. */}
        <div aria-live="polite" className="mt-5">
          {done ? (
            <div className="rounded-2xl border border-primary-200 bg-primary-50 p-4 dark:border-primary-800 dark:bg-primary-900/20">
              <p className="flex items-center gap-2 text-sm font-extrabold text-primary-800 dark:text-primary-300">
                <CheckCircle2 size={18} aria-hidden="true" />
                بلغت العتبة — ظهرت مهمة
              </p>
              <p className="mt-2 text-base leading-relaxed text-neutral-800 dark:text-neutral-200">
                مثال على نوايا التنفيذ: «اليوم بعد الغداء، سأكتب في مذكرتي فكرة واحدة سأطبّقها غداً».
              </p>
              <p className="mt-2 text-sm text-neutral-600 dark:text-neutral-400">مهمة توضيحية؛ المهام الحقيقية مرتبطة بحلقات الكتالوج.</p>
            </div>
          ) : (
            <p className="rounded-2xl border border-neutral-200 bg-neutral-50 p-4 text-base leading-relaxed text-neutral-700 dark:border-neutral-800 dark:bg-neutral-800/50 dark:text-neutral-300">
              ابدأ المحاكاة لترى كيف تتحوّل عتبة الاستماع إلى مهمة عملية عند <Percent value={THRESHOLD} />.
            </p>
          )}
        </div>
      </div>
    </div>
  );
}
