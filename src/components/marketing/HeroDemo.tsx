import { useEffect, useRef, useState } from 'react';
import { ArrowLeft, ArrowRight, CheckCircle2, Pause, Play, Sparkles } from 'lucide-react';
import { trackEvent } from '@/lib/analytics';
import { Percent } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useAudioPlayer, useAudioProgress } from '@/context/AudioPlayerContext';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import type { Episode, Podcast } from '@/types/podcast';

const THRESHOLD = 90;
const PREVIEW_EPISODE_IDS = [
  '74b2ab0a-8caf-4314-9bb3-e2f027a773c7',
  '0ab3fb6b-cde3-4c7a-b14b-45cc0b45d734',
  'bfb5b147-3264-4bf2-b9c2-ce1a3dec6c50',
];

export function HeroDemo() {
  const { currentEpisode, isPlaying, togglePlay, playEpisode } = useAudioPlayer();
  const { currentTime, duration } = useAudioProgress();
  const [previews, setPreviews] = useState<(Episode & { podcast?: Podcast })[]>([]);
  const [previewIndex, setPreviewIndex] = useState(0);
  const [loadingPreview, setLoadingPreview] = useState(false);
  const heroViewed = useRef(false);
  const demoThresholdTracked = useRef(false);
  const preview = previews[previewIndex] || null;

  useEffect(() => {
    if (!heroViewed.current) {
      heroViewed.current = true;
      trackEvent('hero_view');
    }
    void (async () => {
      try {
        const { data, error } = await supabase
          .from('episodes')
          .select('*,podcast:podcasts(*)')
          .in('id', PREVIEW_EPISODE_IDS)
          .not('audio_url', 'is', null)
          .neq('audio_url', '');
        if (error) throw error;
        const episodes = (data || []) as (Episode & { podcast?: Podcast })[];
        const episodesById = new Map(episodes.map((episode) => [episode.id, episode]));
        setPreviews(PREVIEW_EPISODE_IDS.flatMap((id) => {
          const episode = episodesById.get(id);
          return episode ? [episode] : [];
        }));
      } catch (error) {
        console.error('Unable to load landing-page preview episodes', error);
        setPreviews([]);
      } finally {
        setLoadingPreview(false);
      }
    })();
  }, []);

  const previewActive = !!preview && currentEpisode?.id === preview.id;
  const previewCover = preview?.podcast
    ? podcastCoverUrl(preview.podcast, preview.image_url)
    : preview?.image_url || '/brand/sada-icon.svg';
  const progress = previewActive && duration > 0
    ? Math.min(100, (currentTime / duration) * 100)
    : 0;
  const done = progress >= THRESHOLD;

  useEffect(() => {
    if (done && !demoThresholdTracked.current) {
      demoThresholdTracked.current = true;
      trackEvent('demo_task_revealed', { threshold: THRESHOLD });
    }
  }, [done]);

  const togglePreview = () => {
    if (!preview) return;
    if (previewActive) {
      togglePlay();
      return;
    }
    playEpisode(preview, preview.podcast);
  };

  const changePreview = (direction: -1 | 1) => {
    if (previews.length === 0) return;
    setPreviewIndex((current) => (current + direction + previews.length) % previews.length);
  };

  return (
    <div className="relative">
      <div className="pointer-events-none absolute -inset-4 rounded-[2.5rem] bg-gradient-to-bl from-primary-500/20 via-transparent to-accent-400/20 blur-2xl" />
      <div className="relative overflow-hidden rounded-[1.75rem] border border-neutral-200/80 bg-white/95 p-5 shadow-[0_24px_70px_-24px_rgba(15,118,110,0.28)] ring-1 ring-black/[0.03] backdrop-blur dark:border-neutral-800 dark:bg-neutral-900/95 dark:ring-white/[0.04] sm:p-7">
        <div className="mb-5 flex items-center justify-between gap-3">
          <p className="inline-flex items-center gap-2 rounded-full bg-primary-50 px-3 py-1.5 text-sm font-bold text-primary-700 dark:bg-primary-900/25 dark:text-primary-300">
            <Sparkles size={15} aria-hidden="true" />
            جرّب حلقة حقيقية
          </p>
          <p className="text-xs font-semibold text-neutral-600 dark:text-neutral-400 sm:text-sm">من كتالوج صدى</p>
        </div>

        {/* Player surface */}
        <div className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-neutral-900 via-neutral-900 to-primary-950 p-5 text-white shadow-inner dark:from-neutral-950 dark:via-neutral-950 dark:to-primary-950 sm:p-6">
          <div className="pointer-events-none absolute -end-10 -top-16 h-48 w-48 rounded-full bg-primary-500/15 blur-3xl" />
          <div className="flex items-center gap-4">
            <div className="relative flex h-16 w-16 flex-shrink-0 items-center justify-center overflow-hidden rounded-2xl bg-primary-700/40 ring-1 ring-white/10">
              {loadingPreview && (
                <span className="absolute inset-0 animate-pulse bg-white/10" aria-hidden="true" />
              )}
              <img
                src={previewCover}
                alt=""
                width={64}
                height={64}
                className="h-full w-full object-cover"
                onError={(event) => {
                  event.currentTarget.src = '/brand/sada-icon.svg';
                }}
              />
            </div>
            <div className="relative min-w-0 flex-1">
              <p
                className="line-clamp-2 font-display text-base font-bold leading-snug sm:text-lg"
                dir="auto"
                title={preview?.title || 'استمع إلى حلقة حقيقية'}
              >
                {preview?.title || 'استمع إلى حلقة حقيقية'}
              </p>
              <p
                className="mt-1 line-clamp-1 text-xs text-neutral-300 sm:text-sm"
                dir="auto"
                title={preview?.podcast?.title || 'سيتم تشغيلها من كتالوج صدى'}
              >
                {preview?.podcast?.title || 'سيتم تشغيلها من كتالوج صدى'}
              </p>
            </div>
            {previews.length > 1 && (
              <div className="ms-auto flex shrink-0 gap-1">
                <button
                  type="button"
                  onClick={() => changePreview(-1)}
                  className="flex h-11 w-11 items-center justify-center rounded-xl border border-white/15 text-white/80 transition hover:border-white/30 hover:bg-white/10 active:scale-95"
                  aria-label="الحلقة المميزة السابقة"
                >
                  <ArrowRight size={16} />
                </button>
                <button
                  type="button"
                  onClick={() => changePreview(1)}
                  className="flex h-11 w-11 items-center justify-center rounded-xl border border-white/15 text-white/80 transition hover:border-white/30 hover:bg-white/10 active:scale-95"
                  aria-label="الحلقة المميزة التالية"
                >
                  <ArrowLeft size={16} />
                </button>
              </div>
            )}
          </div>

          {/* Animated waveform: decorative, hidden from assistive tech. */}
          <div className="mt-6 flex h-10 items-center justify-center gap-1" aria-hidden="true">
            {[12, 22, 32, 18, 28, 36, 16, 26, 34, 20, 30, 14].map((height, index) => (
              <span
                key={index}
                className="w-1.5 rounded-full bg-primary-300/80 dark:bg-primary-400/80"
                style={{ height: `${height}px`, opacity: previewActive && isPlaying ? 1 : 0.45 }}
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
            <div className="mt-2 flex items-center justify-between text-xs font-semibold text-neutral-500 dark:text-neutral-400">
              <span>البداية</span>
              <span>عتبة الاكتمال <Percent value={THRESHOLD} /></span>
            </div>
          </div>

          <div className="mt-5 flex items-center gap-3">
            <button
              type="button"
              onClick={togglePreview}
              disabled={loadingPreview || !preview}
              className="inline-flex h-11 items-center gap-2 rounded-xl bg-white px-4 text-sm font-extrabold text-neutral-900 transition hover:bg-neutral-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-400 focus-visible:ring-offset-2 focus-visible:ring-offset-neutral-900 disabled:cursor-not-allowed disabled:opacity-50"
              aria-label={previewActive && isPlaying ? 'إيقاف الحلقة مؤقتاً' : 'تشغيل الحلقة'}
            >
              {previewActive && isPlaying ? <Pause size={17} aria-hidden="true" /> : <Play size={17} aria-hidden="true" />}
              {loadingPreview ? 'جارٍ تحميل الحلقة...' : previewActive && isPlaying ? 'إيقاف مؤقت' : 'شغّل الحلقة'}
            </button>
          </div>
          {!loadingPreview && !preview && (
            <p role="status" className="mt-3 text-xs text-neutral-300">
              تعذّر تحميل المعاينة الآن. يمكنك تصفّح الحلقات من الكتالوج.
            </p>
          )}
        </div>

        {/* The moment the threshold is crossed: an actionable task appears. */}
        <div aria-live="polite" className="mt-5">
          {done ? (
            <div className="rounded-2xl border border-primary-200 bg-primary-50 p-4 dark:border-primary-800 dark:bg-primary-900/20">
              <p className="flex items-center gap-2 text-sm font-extrabold text-primary-800 dark:text-primary-300">
                <CheckCircle2 size={18} aria-hidden="true" />
                استماع فعلي — تقدّم محسوب
              </p>
              <p className="mt-2 text-base leading-relaxed text-neutral-800 dark:text-neutral-200">
                استمر في الاستماع لتحويل الحلقة إلى تقدّم واضح ومهمة قابلة للتطبيق.
              </p>
              <p className="mt-2 text-sm text-neutral-600 dark:text-neutral-400">يمكنك تصفح الحلقات والمقدمين قبل إنشاء حساب.</p>
            </div>
          ) : (
            <p className="rounded-2xl border border-neutral-200 bg-neutral-50 p-4 text-base leading-relaxed text-neutral-700 dark:border-neutral-800 dark:bg-neutral-800/50 dark:text-neutral-300">
              شغّل حلقة حقيقية من الكتالوج، وسيتابع المشغل تقدّم الاستماع بوضوح.
            </p>
          )}
        </div>
      </div>
    </div>
  );
}
