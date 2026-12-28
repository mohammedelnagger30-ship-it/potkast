import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  ArrowRight,
  Play,
  Pause,
  SkipBack,
  SkipForward,
  Rewind,
  FastForward,
  Volume2,
  VolumeX,
  Repeat,
  Repeat1,
  ListMusic,
  Headphones,
  Loader2,
  AlertCircle,
  Heart,
  Clock3,
  NotebookPen,
  BookmarkPlus,
} from 'lucide-react';
import { useAudioPlayer, useAudioProgress, type RepeatMode } from '@/context/AudioPlayerContext';
import { useAuth } from '@/context/AuthContext';
import { DownloadButton } from '@/components/DownloadButton';
import { OptimizedImage } from '@/components/OptimizedImage';
import { EpisodeLearningReview } from '@/components/EpisodeLearningReview';
import { EpisodeTranscriptPanel } from '@/components/EpisodeTranscriptPanel';
import { PlayerMomentsPanel, type PreviousEpisodeReview } from '@/components/PlayerMomentsPanel';
import { readLocalBookmarks, readReviewBeforeNextPreference, sortBookmarksByTime } from '@/lib/playerMoments';
import { supabase } from '@/lib/supabase';
import type { EpisodeBookmark } from '@/types/features';
import { formatTime, formatDuration, type Episode, type Podcast } from '@/types/podcast';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import { formatCount } from '@/lib/formatNumber';
import { baselSurahFallbackArtUrl } from '@/lib/quranArtwork';
import { usePageMetadata } from '@/hooks/usePageMetadata';

const speedOptions = [0.75, 1, 1.25, 1.5, 2];

export default function PlayerPage() {
  usePageMetadata('المشغل الصوتي', 'استمع إلى حلقتك الحالية وتابع تقدّمك من مشغّل صدى.');
  const navigate = useNavigate();
  const { user } = useAuth();
  const {
    currentEpisode,
    currentPodcast,
    isPlaying,
    isBuffering,
    playbackError,
    volume,
    playbackRate,
    repeatMode,
    queue,
    queueIndex,
    queueLabel,
    currentLearningPath,
    togglePlay,
    seek,
    skip,
    setVolume,
    setPlaybackRate,
    cycleRepeatMode,
    playNext,
    playPrev,
    playEpisode,
    sleepTimerEndAt,
    setSleepTimer,
    cancelSleepTimer,
  } = useAudioPlayer();
  const { currentTime, duration, sleepTimerRemainingSeconds } = useAudioProgress();

  const [showSpeedMenu, setShowSpeedMenu] = useState(false);
  const [showSleepMenu, setShowSleepMenu] = useState(false);
  const [customSleepMinutes, setCustomSleepMinutes] = useState('20');
  const [isEpisodeFavorited, setIsEpisodeFavorited] = useState(false);
  const [bookmarks, setBookmarks] = useState<EpisodeBookmark[]>([]);
  const [composerOpen, setComposerOpen] = useState(false);
  const [capturedSeconds, setCapturedSeconds] = useState(0);
  const [previousEpisodeReview, setPreviousEpisodeReview] = useState<PreviousEpisodeReview | null>(null);
  const [pendingTransition, setPendingTransition] = useState<{ label: string; execute: () => void } | null>(null);

  const prevSnapshotRef = useRef<{
    episode: Episode;
    podcast: Podcast | null;
    bookmarks: EpisodeBookmark[];
  } | null>(null);
  const reviewedBeforeSwitchRef = useRef<Set<string>>(new Set());
  const currentEpisodeId = currentEpisode?.id;

  useEffect(() => {
    let cancelled = false;
    // Curated/recitation IDs are synthetic and have no episode_favorites row.
    if (!user || !currentEpisodeId || currentEpisodeId.includes(':')) {
      setIsEpisodeFavorited(false);
      return;
    }
    (async () => {
      const { data } = await supabase
        .from('episode_favorites')
        .select('episode_id')
        .eq('user_id', user.id)
        .eq('episode_id', currentEpisodeId)
        .maybeSingle();
      if (!cancelled) setIsEpisodeFavorited(!!data);
    })();
    return () => { cancelled = true; };
  }, [user, currentEpisodeId]);

  useEffect(() => {
    const prev = prevSnapshotRef.current;
    if (prev && currentEpisodeId && prev.episode.id !== currentEpisodeId) {
      if (prev.bookmarks.length > 0 && !reviewedBeforeSwitchRef.current.has(prev.episode.id)) {
        setPreviousEpisodeReview({
          episode: prev.episode,
          podcast: prev.podcast,
          bookmarks: prev.bookmarks,
        });
      }
      setComposerOpen(false);
      setPendingTransition(null);
    }
  }, [currentEpisodeId]);

  useEffect(() => {
    let cancelled = false;
    if (!user || !currentEpisodeId) {
      setBookmarks([]);
      return;
    }
    if (currentEpisodeId.includes(':')) {
      setBookmarks(readLocalBookmarks(user.id, currentEpisodeId));
      return;
    }
    (async () => {
      const { data } = await supabase
        .from('episode_bookmarks')
        .select('*')
        .eq('user_id', user.id)
        .eq('episode_id', currentEpisodeId)
        .order('timestamp_seconds', { ascending: true });
      if (!cancelled) {
        setBookmarks(sortBookmarksByTime((data as EpisodeBookmark[]) || []));
      }
    })();
    return () => { cancelled = true; };
  }, [user, currentEpisodeId]);

  useEffect(() => {
    if (!currentEpisode) return;
    prevSnapshotRef.current = {
      episode: currentEpisode,
      podcast: currentPodcast,
      bookmarks,
    };
  }, [currentEpisode, currentPodcast, bookmarks]);

  const toggleEpisodeFavorite = async () => {
    if (!user || !currentEpisode) return;
    const next = !isEpisodeFavorited;
    setIsEpisodeFavorited(next);
    if (next) {
      await supabase.from('episode_favorites').insert({ user_id: user.id, episode_id: currentEpisode.id });
    } else {
      await supabase
        .from('episode_favorites')
        .delete()
        .eq('user_id', user.id)
        .eq('episode_id', currentEpisode.id);
    }
  };

  const captureIdea = () => {
    if (!currentEpisode) return;
    if (!user) {
      navigate('/auth');
      return;
    }
    const timestamp = formatTime(currentTime);
    navigate('/journal', {
      state: {
        journalCapture: {
          episodeId: currentEpisode.id.includes(':') ? '' : currentEpisode.id,
          timestamp,
          text: `[${timestamp}] فكرة لالتقاطها عن الحلقة «${currentEpisode.title}»: `,
        },
      },
    });
  };

  const captureMoment = () => {
    if (!currentEpisode) return;
    if (!user) {
      navigate('/auth');
      return;
    }
    setCapturedSeconds(Math.floor(currentTime));
    setComposerOpen(true);
  };

  const requestEpisodeTransition = (label: string, execute: () => void) => {
    if (
      currentEpisode
      && bookmarks.length > 0
      && readReviewBeforeNextPreference()
      && !reviewedBeforeSwitchRef.current.has(currentEpisode.id)
    ) {
      setPendingTransition({ label, execute });
      return;
    }
    execute();
  };

  const confirmPendingTransition = () => {
    if (!pendingTransition) return;
    if (currentEpisode) {
      reviewedBeforeSwitchRef.current.add(currentEpisode.id);
    }
    const fn = pendingTransition.execute;
    setPendingTransition(null);
    fn();
  };

  if (!currentEpisode) {
    return (
      <main className="relative flex min-h-screen flex-col items-center justify-center gap-4 overflow-hidden bg-gradient-to-b from-primary-50 via-white to-neutral-50 px-6 text-center dark:from-neutral-900 dark:via-neutral-950 dark:to-neutral-950">
        <div className="flex h-20 w-20 items-center justify-center rounded-3xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
          <Headphones size={36} />
        </div>
        <h2 className="text-lg font-extrabold text-neutral-900 dark:text-white">لا توجد حلقة مشغلة الآن</h2>
        <p className="max-w-xs text-sm text-neutral-500 dark:text-neutral-400">
          اختر حلقة من أي بودكاست وسيظهر المشغّل هنا، وسينتقل تلقائياً إلى الحلقة التالية عند انتهائها.
        </p>
        <button
          onClick={() => navigate('/podcasts')}
          className="mt-2 rounded-xl bg-primary-600 px-5 py-2.5 text-sm font-bold text-white shadow-lg shadow-primary-600/20 transition-colors hover:bg-primary-700"
        >
          تصفّح البودكاست
        </button>
      </main>
    );
  }

  const total = duration > 0 ? duration : currentEpisode.duration_seconds || 0;
  const coverSource = currentPodcast || currentEpisode.podcast;
  const coverUrl = coverSource ? podcastCoverUrl(coverSource, currentEpisode.image_url) : '';
  const isBaselRecitation = currentEpisode.id.startsWith('quran:basel-mounes:');
  const surahNumber = isBaselRecitation ? Number(currentEpisode.id.split(':').pop()) : Number.NaN;
  const artworkFallback = isBaselRecitation && Number.isInteger(surahNumber)
    ? baselSurahFallbackArtUrl(surahNumber)
    : undefined;
  const isLandscapeArtwork = surahNumber === 9 || coverUrl.startsWith('https://i.ytimg.com/');
  const remaining = Math.max(0, total - currentTime);
  const summary = (currentEpisode.description || '')
    .replace(/<[^>]*>/g, ' ')
    .replace(/&nbsp;|&#160;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/\s+/g, ' ')
    .trim();

  return (
    <div className="relative min-h-screen overflow-hidden bg-gradient-to-b from-primary-50 via-white to-neutral-50 dark:from-neutral-900 dark:via-neutral-950 dark:to-neutral-950">
      {coverUrl && (
        <div
          aria-hidden="true"
          className="pointer-events-none absolute inset-0 scale-110 bg-cover bg-center opacity-[0.16] blur-3xl saturate-150 dark:opacity-[0.2]"
          style={{ backgroundImage: `url("${coverUrl}")` }}
        />
      )}
      {/* Soft ambient corners */}
      <div className="pointer-events-none absolute -left-24 -top-24 h-72 w-72 rounded-full bg-primary-200/50 blur-3xl dark:bg-primary-900/20" />
      <div className="pointer-events-none absolute -bottom-24 -right-24 h-72 w-72 rounded-full bg-accent-200/40 blur-3xl dark:bg-accent-900/10" />

      <div className="relative mx-auto flex min-h-screen w-full max-w-2xl flex-col px-4 pb-[calc(3.5rem+env(safe-area-inset-bottom))] pt-[calc(1rem+env(safe-area-inset-top))] sm:px-8 sm:pt-6">
        {/* 1 — Header */}
        <header className="mb-6 flex items-center justify-between">
          <button
            onClick={() => navigate(-1)}
            aria-label="رجوع"
            className="flex h-10 w-10 items-center justify-center rounded-xl bg-white/80 text-neutral-600 shadow-sm ring-1 ring-black/5 transition-colors hover:text-primary-600 dark:bg-neutral-900/80 dark:text-neutral-300"
          >
            <ArrowRight size={20} />
          </button>
          <div className="text-center">
            <p className="flex items-center justify-center gap-1.5 text-[10px] font-extrabold uppercase tracking-[0.2em] text-primary-600 dark:text-primary-400">
              <span className={`h-1.5 w-1.5 rounded-full bg-primary-500 ${isPlaying ? 'animate-pulse' : ''}`} />
              {isPlaying ? 'قيد التشغيل' : 'المشغل الصوتي'}
            </p>
            <h2 className="mt-0.5 text-sm font-extrabold text-neutral-900 dark:text-white">المشغل الصوتي</h2>
          </div>
          <a
            href="#up-next"
            aria-label="قائمة التشغيل"
            className="flex h-10 w-10 items-center justify-center rounded-xl bg-white/80 text-neutral-600 shadow-sm ring-1 ring-black/5 transition-colors hover:text-primary-600 dark:bg-neutral-900/80 dark:text-neutral-300"
          >
            <ListMusic size={20} />
          </a>
        </header>

        <main className="flex flex-1 flex-col">
          {/* 2 — Now playing */}
          <section aria-label="الحلقة الحالية" className="flex flex-col items-center text-center">
            <div className="relative mb-6 w-56 sm:w-72">
              <div className="absolute inset-0 translate-y-4 rounded-[2rem] bg-primary-600/20 blur-2xl" />
              {coverUrl ? (
                <OptimizedImage
                  src={coverUrl}
                  alt={coverSource?.title || currentEpisode.title}
                  width={480}
                  priority
                  sizes="(max-width: 640px) 80vw, 288px"
                  fallbackSrc={artworkFallback}
                  className={`relative w-full rounded-[2rem] object-cover shadow-2xl ring-1 ring-black/5 ${
                    isLandscapeArtwork ? 'aspect-[4/3]' : 'aspect-square'
                  }`}
                />
              ) : (
                <div className="relative flex aspect-square w-full items-center justify-center rounded-[2rem] bg-gradient-to-br from-primary-500 to-accent-500 text-white shadow-2xl">
                  <Headphones size={72} />
                </div>
              )}
            </div>

            <div className="mb-5 flex h-8 items-end justify-center gap-1" aria-hidden="true">
              {[12, 22, 18, 28, 14, 32, 24, 16, 30, 20, 26, 12, 22, 30, 18, 12].map((height, index) => (
                <span
                  key={index}
                  className={`w-1 rounded-full bg-primary-500/70 ${isPlaying ? 'animate-pulse' : 'opacity-50'}`}
                  style={{ height: `${height}px`, animationDelay: `${index * 45}ms` }}
                />
              ))}
            </div>

            <h2 className="text-xl font-extrabold leading-snug text-neutral-900 dark:text-white">
              {currentEpisode.title}
            </h2>
            <p className="mt-1.5 text-sm text-neutral-500 dark:text-neutral-400">
              {currentPodcast?.id ? (
                <Link
                  to={`/podcasts/${currentPodcast.id}`}
                  className="font-bold transition-colors hover:text-primary-600 dark:hover:text-primary-400"
                >
                  {currentPodcast.title}
                </Link>
              ) : (
                currentEpisode.podcast?.title || ''
              )}
            </p>
            <div className="mt-2 flex flex-wrap items-center justify-center gap-2">
              {currentPodcast?.host?.slug && (
                <Link
                  to={`/hosts/${currentPodcast.host.slug}`}
                  className="text-xs text-neutral-500 dark:text-neutral-400 transition-colors hover:text-primary-600"
                >
                  بصوت {currentPodcast.host.name_ar}
                </Link>
              )}
              {total > 0 && (
                <span className="inline-flex items-center gap-1 rounded-full bg-white/80 px-2 py-0.5 text-[11px] font-bold text-neutral-500 shadow-sm dark:bg-neutral-900/80 dark:text-neutral-400">
                  <Clock3 size={12} />
                  {formatDuration(total)}
                </span>
              )}
            </div>
            {summary && (
              <details className="mt-4 w-full max-w-xl rounded-2xl border border-neutral-200/80 bg-white/70 p-4 text-start shadow-sm dark:border-neutral-800 dark:bg-neutral-900/70">
                <summary className="cursor-pointer text-sm font-bold text-neutral-700 dark:text-neutral-200">
                  نبذة سريعة عن الحلقة
                </summary>
                <p className="mt-3 line-clamp-6 text-sm leading-7 text-neutral-600 dark:text-neutral-400">
                  {summary}
                </p>
              </details>
            )}
          </section>

          {/* 3 — Progress */}
          <section aria-label="موضع التشغيل" className="mt-7">
            <input
              type="range"
              dir="rtl"
              min={0}
              max={total || 1}
              step={1}
              value={Math.min(currentTime, total || 1)}
              onChange={(event) => seek(Number(event.target.value))}
              aria-label="موضع التشغيل"
              className="h-2 w-full cursor-pointer accent-primary-600"
            />
            <div className="mt-2 flex items-center justify-between text-[11px] font-bold tabular-nums text-neutral-500 dark:text-neutral-400" dir="ltr">
              <span className="text-primary-600 dark:text-primary-400">{formatTime(currentTime)}</span>
              <span>{total > currentTime ? `-${formatTime(remaining)}` : formatTime(total)}</span>
            </div>
          </section>

          {(currentEpisode.intro_end_seconds != null
            && currentEpisode.intro_end_seconds > 0
            && currentTime < currentEpisode.intro_end_seconds
            && currentEpisode.intro_end_seconds < total)
            || (currentEpisode.outro_start_seconds != null
              && currentEpisode.outro_start_seconds > 0
              && currentTime >= currentEpisode.outro_start_seconds
              && currentTime < total) ? (
            <div className="mt-3 flex flex-wrap justify-center gap-2">
              {currentEpisode.intro_end_seconds != null
                && currentEpisode.intro_end_seconds > 0
                && currentTime < currentEpisode.intro_end_seconds
                && currentEpisode.intro_end_seconds < total && (
                  <button
                    type="button"
                    onClick={() => seek(currentEpisode.intro_end_seconds || 0)}
                    className="inline-flex items-center gap-1.5 rounded-xl border border-primary-200 bg-primary-50 px-3 py-2 text-xs font-bold text-primary-700 hover:bg-primary-100 dark:border-primary-800 dark:bg-primary-900/20 dark:text-primary-300"
                  >
                    <FastForward size={14} /> تخطّي المقدمة
                  </button>
                )}
              {currentEpisode.outro_start_seconds != null
                && currentEpisode.outro_start_seconds > 0
                && currentTime >= currentEpisode.outro_start_seconds
                && currentTime < total && (
                  <button
                    type="button"
                    onClick={() => seek(total)}
                    className="inline-flex items-center gap-1.5 rounded-xl border border-primary-200 bg-primary-50 px-3 py-2 text-xs font-bold text-primary-700 hover:bg-primary-100 dark:border-primary-800 dark:bg-primary-900/20 dark:text-primary-300"
                  >
                    <FastForward size={14} /> تخطّي النهاية
                  </button>
                )}
            </div>
          ) : null}

          {/* 4 — Transport */}
          <section aria-label="أدوات التشغيل" className="mt-4">
            <div className="flex items-center justify-center gap-1 sm:gap-3" dir="rtl">
              <button
                onClick={() => {
                  const prevEp = queueIndex > 0 ? queue[queueIndex - 1] : null;
                  requestEpisodeTransition(prevEp?.title || 'الحلقة السابقة', playPrev);
                }}
                disabled={queue.length <= 1}
                aria-label="الحلقة السابقة"
                title="الحلقة السابقة"
                className="flex h-11 w-11 items-center justify-center rounded-xl text-neutral-600 dark:text-neutral-400 transition-colors hover:bg-white hover:text-primary-600 disabled:opacity-30 dark:hover:bg-neutral-800"
              >
                <SkipForward size={22} />
              </button>
              <button
                onClick={() => skip(-15)}
                aria-label="رجوع 15 ثانية"
                title="رجوع 15 ثانية"
                className="flex h-12 w-12 items-center justify-center rounded-full text-neutral-600 dark:text-neutral-400 transition-colors hover:bg-white hover:text-primary-600 dark:hover:bg-neutral-800"
              >
                <Rewind size={24} />
              </button>
              <button
                onClick={togglePlay}
                aria-label={isBuffering ? 'جارٍ التشغيل' : isPlaying ? 'إيقاف مؤقت' : 'تشغيل'}
                className="flex h-20 w-20 items-center justify-center rounded-full bg-primary-600 text-white shadow-xl shadow-primary-600/30 transition-all hover:bg-primary-700 active:scale-95"
              >
                {isBuffering ? (
                  <Loader2 size={32} className="animate-spin" />
                ) : isPlaying ? (
                  <Pause size={32} fill="currentColor" />
                ) : (
                  <Play size={32} fill="currentColor" className="mr-1" />
                )}
              </button>
              <button
                onClick={() => skip(15)}
                aria-label="تقديم 15 ثانية"
                title="تقديم 15 ثانية"
                className="flex h-12 w-12 items-center justify-center rounded-full text-neutral-600 dark:text-neutral-400 transition-colors hover:bg-white hover:text-primary-600 dark:hover:bg-neutral-800"
              >
                <FastForward size={24} />
              </button>
              <button
                onClick={() => {
                  const nextEp = queue[queueIndex + 1] || (repeatMode === 'all' ? queue[0] : null);
                  requestEpisodeTransition(nextEp?.title || 'الحلقة التالية', playNext);
                }}
                disabled={queue.length <= 1}
                aria-label="الحلقة التالية"
                title="الحلقة التالية"
                className="flex h-11 w-11 items-center justify-center rounded-xl text-neutral-600 dark:text-neutral-400 transition-colors hover:bg-white hover:text-primary-600 disabled:opacity-30 dark:hover:bg-neutral-800"
              >
                <SkipBack size={22} />
              </button>
            </div>
          </section>

          {isBuffering && (
            <p
              role="status"
              aria-live="polite"
              className="mt-3 flex items-center justify-center gap-2 text-sm font-semibold text-primary-700 dark:text-primary-300"
            >
              <Loader2 size={16} className="animate-spin" />
              جارٍ الاتصال بمصدر الحلقة وتحميل الصوت…
            </p>
          )}
          {playbackError && (
            <div
              role="alert"
              className="mt-3 flex flex-wrap items-center justify-center gap-3 rounded-xl border border-error-200 bg-error-50 px-4 py-3 text-sm text-error-700 dark:border-error-900 dark:bg-error-900/20 dark:text-error-300"
            >
              <span className="inline-flex items-center gap-2">
                <AlertCircle size={17} />
                {playbackError}
              </span>
              <button
                type="button"
                onClick={togglePlay}
                className="font-bold underline underline-offset-2"
              >
                إعادة المحاولة
              </button>
              <Link to="/podcasts" className="font-bold underline underline-offset-2">
                تصفّح حلقات أخرى
              </Link>
            </div>
          )}

          {/* 5 — Playback tools */}
          <section aria-label="إعدادات التشغيل" className="mt-6">
            <div className="flex flex-wrap items-center justify-center gap-2">
              <div className="relative">
                <button
                  onClick={() => setShowSpeedMenu((value) => !value)}
                  aria-label="سرعة التشغيل"
                  className="rounded-xl border border-neutral-200 bg-white px-3 py-2 text-xs font-extrabold text-neutral-600 shadow-sm transition-colors hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-300"
                >
                  {playbackRate}x
                </button>
                {showSpeedMenu && (
                  <>
                    <div className="fixed inset-0 z-20" onClick={() => setShowSpeedMenu(false)} />
                    <div className="absolute bottom-full left-1/2 z-30 mb-2 min-w-[90px] -translate-x-1/2 rounded-xl border border-neutral-200 bg-white p-1 shadow-xl dark:border-neutral-700 dark:bg-neutral-800">
                      {speedOptions.map((speed) => (
                        <button
                          key={speed}
                          onClick={() => {
                            setPlaybackRate(speed);
                            setShowSpeedMenu(false);
                          }}
                          className={`block w-full rounded-lg px-3 py-2 text-center text-xs font-bold transition-colors ${
                            playbackRate === speed
                              ? 'bg-primary-50 text-primary-600 dark:bg-primary-900/30'
                              : 'text-neutral-600 hover:bg-neutral-50 dark:text-neutral-300 dark:hover:bg-neutral-700'
                          }`}
                        >
                          {speed}x
                        </button>
                      ))}
                      {currentLearningPath && (
                        <p className="border-t border-neutral-100 px-2 py-2 text-center text-[10px] leading-relaxed text-neutral-500 dark:border-neutral-700 dark:text-neutral-400">
                          تُحفظ السرعة تلقائيًا لمسار {currentLearningPath.title}
                        </p>
                      )}
                    </div>
                  </>
                )}
              </div>

              <div className="relative">
                <button
                  onClick={() => setShowSleepMenu((visible) => !visible)}
                  aria-label="مؤقّت النوم"
                  aria-expanded={showSleepMenu}
                  className={`flex h-9 items-center gap-1.5 rounded-xl border px-3 text-xs font-bold shadow-sm transition-colors ${
                    sleepTimerEndAt
                      ? 'border-primary-200 bg-primary-50 text-primary-600 dark:border-primary-900 dark:bg-primary-900/30 dark:text-primary-400'
                      : 'border-neutral-200 bg-white text-neutral-500 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400'
                  }`}
                >
                  <Clock3 size={16} />
                  {sleepTimerEndAt
                    ? `${Math.max(1, Math.ceil(sleepTimerRemainingSeconds / 60))}د`
                    : 'النوم'}
                </button>
                {showSleepMenu && (
                  <>
                    <div className="fixed inset-0 z-20" onClick={() => setShowSleepMenu(false)} />
                    <div className="absolute bottom-full left-1/2 z-30 mb-2 min-w-[150px] -translate-x-1/2 rounded-xl border border-neutral-200 bg-white p-1 shadow-xl dark:border-neutral-700 dark:bg-neutral-800">
                      {[15, 30, 45, 60, 90, 120].map((minutes) => (
                        <button
                          key={minutes}
                          onClick={() => {
                            setSleepTimer(minutes);
                            setShowSleepMenu(false);
                          }}
                          className="block w-full rounded-lg px-3 py-2 text-right text-xs font-bold text-neutral-700 transition-colors hover:bg-primary-50 hover:text-primary-600 dark:text-neutral-200 dark:hover:bg-primary-900/20"
                        >
                          {minutes >= 60 ? `${minutes / 60} ساعة` : `${minutes} دقيقة`}
                        </button>
                      ))}
                      <form
                        onSubmit={(event) => {
                          event.preventDefault();
                          const minutes = Number(customSleepMinutes);
                          if (!Number.isInteger(minutes) || minutes < 1 || minutes > 720) return;
                          setSleepTimer(minutes);
                          setShowSleepMenu(false);
                        }}
                        className="border-t border-neutral-100 p-2 dark:border-neutral-700"
                      >
                        <label className="block text-[10px] font-semibold text-neutral-500 dark:text-neutral-400">
                          مدة مخصصة (1–720 دقيقة)
                          <input
                            type="number"
                            min={1}
                            max={720}
                            step={1}
                            value={customSleepMinutes}
                            onChange={(event) => setCustomSleepMinutes(event.target.value)}
                            className="mt-1 w-full rounded-lg border border-neutral-200 bg-white px-2 py-1.5 text-xs text-neutral-800 outline-none focus:border-primary-500 dark:border-neutral-600 dark:bg-neutral-900 dark:text-neutral-100"
                          />
                        </label>
                        <button
                          type="submit"
                          disabled={!Number.isInteger(Number(customSleepMinutes)) || Number(customSleepMinutes) < 1 || Number(customSleepMinutes) > 720}
                          className="mt-2 w-full rounded-lg bg-primary-600 px-2 py-1.5 text-xs font-bold text-white disabled:opacity-40"
                        >
                          بدء المؤقّت
                        </button>
                      </form>
                      {sleepTimerEndAt && (
                        <button
                          onClick={() => {
                            cancelSleepTimer();
                            setShowSleepMenu(false);
                          }}
                          className="block w-full rounded-lg px-3 py-2 text-right text-xs font-bold text-error-600 transition-colors hover:bg-error-50 dark:text-error-400 dark:hover:bg-error-900/20"
                        >
                          إلغاء المؤقّت
                        </button>
                      )}
                    </div>
                  </>
                )}
              </div>

              <button
                onClick={cycleRepeatMode}
                aria-label="وضع التكرار"
                className={`flex items-center gap-1.5 rounded-xl border px-3 py-2 text-xs font-bold shadow-sm transition-colors ${
                  repeatMode !== 'none'
                    ? 'border-primary-200 bg-primary-50 text-primary-600 dark:border-primary-900 dark:bg-primary-900/30 dark:text-primary-400'
                    : 'border-neutral-200 bg-white text-neutral-500 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400'
                }`}
              >
                {repeatMode === 'one' ? <Repeat1 size={16} /> : <Repeat size={16} />}
                {repeatLabel(repeatMode)}
              </button>

              <button
                onClick={captureMoment}
                aria-label="حفظ علامة زمنية عند الوقت الحالي"
                className="flex items-center gap-1.5 rounded-xl border border-primary-200 bg-primary-50 px-3 py-2 text-xs font-bold shadow-sm text-primary-700 transition-colors hover:bg-primary-100 dark:border-primary-800 dark:bg-primary-900/30 dark:text-primary-300"
              >
                <BookmarkPlus size={16} />
                احفظ لحظة
              </button>

              <button
                onClick={captureIdea}
                aria-label="التقاط فكرة عند الوقت الحالي"
                className="flex items-center gap-1.5 rounded-xl border border-neutral-200 bg-white px-3 py-2 text-xs font-bold shadow-sm text-neutral-600 transition-colors hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-300"
              >
                <NotebookPen size={16} />
                التقط فكرة
              </button>

              <div className="hidden lg:flex items-center gap-2 rounded-xl border border-neutral-200 bg-white px-3 py-2 shadow-sm dark:border-neutral-700 dark:bg-neutral-900">
                <button
                  onClick={() => setVolume(volume > 0 ? 0 : 1)}
                  aria-label={volume > 0 ? 'كتم الصوت' : 'تشغيل الصوت'}
                  className="text-neutral-600 dark:text-neutral-400 transition-colors hover:text-primary-600"
                >
                  {volume > 0 ? <Volume2 size={17} /> : <VolumeX size={17} />}
                </button>
                <input
                  type="range"
                  min={0}
                  max={1}
                  step={0.01}
                  value={volume}
                  onChange={(event) => setVolume(parseFloat(event.target.value))}
                  aria-label="مستوى الصوت"
                  className="w-20 cursor-pointer accent-primary-600"
                />
              </div>

              <button
                onClick={toggleEpisodeFavorite}
                disabled={!user || currentEpisode.id.includes(':')}
                aria-label={isEpisodeFavorited ? 'إزالة الحلقة من المفضلة' : 'إضافة الحلقة للمفضلة'}
                title={
                  currentEpisode.id.includes(':')
                    ? 'غير متاح لهذا المحتوى'
                    : user
                      ? isEpisodeFavorited ? 'إزالة من المفضلة' : 'إضافة للمفضلة'
                      : 'سجّل دخول لإضافة للمفضلة'
                }
                className={`flex items-center gap-1.5 rounded-xl border px-3 py-2 text-xs font-bold shadow-sm transition-colors disabled:opacity-40 ${
                  isEpisodeFavorited
                    ? 'border-error-200 bg-error-50 text-error-500 dark:border-error-900 dark:bg-error-900/20'
                    : 'border-neutral-200 bg-white text-neutral-500 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400'
                }`}
              >
                <Heart size={16} fill={isEpisodeFavorited ? 'currentColor' : 'none'} />
                {isEpisodeFavorited ? 'في المفضلة' : 'مفضلة'}
              </button>

              <div className="rounded-xl border border-neutral-200 bg-white shadow-sm dark:border-neutral-700 dark:bg-neutral-900">
                <DownloadButton episode={currentEpisode} podcast={currentPodcast || undefined} />
              </div>
            </div>
          </section>

          <EpisodeTranscriptPanel
            episodeId={currentEpisode.id}
            currentTime={currentTime}
            isPlaying={isPlaying}
            onSeekTo={seek}
            onStartPlayback={togglePlay}
            onBookmarkCreated={(bookmark) => {
              setBookmarks((current) => sortBookmarksByTime([...current, bookmark]));
            }}
          />

          {/* 5b — Timestamped bookmarks, snippet sharing, learning/task creation, and pre-episode review */}
          <PlayerMomentsPanel
            currentEpisode={currentEpisode}
            currentPodcast={currentPodcast}
            currentTime={currentTime}
            isPlaying={isPlaying}
            onSeekTo={seek}
            onStartPlayback={togglePlay}
            bookmarks={bookmarks}
            onBookmarksChange={setBookmarks}
            previousEpisodeReview={previousEpisodeReview}
            onDismissPreviousReview={() => setPreviousEpisodeReview(null)}
            onJumpToPreviousEpisodeMoment={(review, seconds) => {
              setPreviousEpisodeReview(null);
              playEpisode(
                review.episode,
                review.podcast || review.episode.podcast,
                queue.length > 0 ? queue : [review.episode],
                seconds,
              );
            }}
            composerOpen={composerOpen}
            onComposerOpenChange={setComposerOpen}
            capturedSeconds={capturedSeconds}
            onCaptureCurrentTime={() => setCapturedSeconds(Math.floor(currentTime))}
            pendingTransitionEpisodeLabel={pendingTransition?.label ?? null}
            onConfirmTransition={confirmPendingTransition}
            onCancelTransition={() => setPendingTransition(null)}
          />

          <EpisodeLearningReview
            episodeId={currentEpisode.id}
            currentTime={currentTime}
            duration={total}
          />

          {/* 6 — Ordered up-next queue */}
          {(queue.length > 1 || queueLabel) && (
            <UpNext
              queue={queue}
              queueIndex={queueIndex}
              repeatMode={repeatMode}
              queueLabel={queueLabel}
              onPlay={(episode) =>
                requestEpisodeTransition(episode.title, () =>
                  playEpisode(episode, currentPodcast || episode.podcast, queue),
                )
              }
            />
          )}
        </main>
      </div>
    </div>
  );
}

function repeatLabel(mode: RepeatMode) {
  if (mode === 'one') return 'تكرار الحلقة';
  if (mode === 'all') return 'تكرار الكل';
  return 'تكرار آخر حلقة';
}

/** Shows the real playback order, starting from the current item. `repeat all`
 * wraps back to the first episode, so the list never hides what comes next. */
function UpNext({
  queue,
  queueIndex,
  repeatMode,
  queueLabel,
  onPlay,
}: {
  queue: Episode[];
  queueIndex: number;
  repeatMode: RepeatMode;
  queueLabel: string | null;
  onPlay: (episode: Episode) => void;
}) {
  const [resolvedDurations, setResolvedDurations] = useState<Record<string, number | null>>({});

  const upcoming = useMemo(() => {
    const indexes: number[] = [];
    for (let step = 1; step <= 8 && indexes.length < queue.length; step += 1) {
      let idx = queueIndex + step;
      if (idx >= queue.length) {
        if (repeatMode !== 'all') break;
        idx %= queue.length;
      }
      if (idx < 0 || idx >= queue.length) break;
      indexes.push(idx);
    }
    return indexes;
  }, [queue, queueIndex, repeatMode]);

  useEffect(() => {
    let cancelled = false;
    const cleanupRequests: Array<() => void> = [];

    upcoming.forEach((index) => {
      const episode = queue[index];
      if (!episode || episode.duration_seconds > 0 || !episode.audio_url) return;

      const audio = new Audio();
      audio.preload = 'metadata';
      let settled = false;

      function onMetadata() {
        if (Number.isFinite(audio.duration) && audio.duration > 0) {
          finish(audio.duration);
        }
      }
      function onError() {
        finish(null);
      }
      function cleanup() {
        window.clearTimeout(timeoutId);
        audio.removeEventListener('loadedmetadata', onMetadata);
        audio.removeEventListener('durationchange', onMetadata);
        audio.removeEventListener('error', onError);
        audio.pause();
        audio.removeAttribute('src');
        audio.load();
      }
      function finish(duration: number | null) {
        if (settled) return;
        settled = true;
        cleanup();
        if (!cancelled) {
          setResolvedDurations((current) => ({ ...current, [episode.id]: duration }));
        }
      }

      audio.addEventListener('loadedmetadata', onMetadata);
      audio.addEventListener('durationchange', onMetadata);
      audio.addEventListener('error', onError);
      const timeoutId = window.setTimeout(() => finish(null), 12000);
      cleanupRequests.push(cleanup);
      audio.src = episode.audio_url;
      audio.load();
    });

    return () => {
      cancelled = true;
      cleanupRequests.forEach((cleanup) => cleanup());
    };
  }, [queue, upcoming]);

  return (
    <section id="up-next" aria-label="التالي في القائمة" className="mt-8 scroll-mt-6">
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <ListMusic size={16} className="text-primary-600 dark:text-primary-400" />
          <h3 className="text-sm font-extrabold text-neutral-900 dark:text-white">التالي في القائمة</h3>
          <span className="rounded-full bg-primary-50 px-2 py-0.5 text-[10px] font-extrabold text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
            {formatCount(queue.length)}
          </span>
          {queueLabel && (
            <span className="rounded-full bg-accent-50 px-2 py-0.5 text-[10px] font-bold text-accent-700 dark:bg-accent-900/30 dark:text-accent-300">
              {queueLabel}
            </span>
          )}
        </div>
        <span className="text-[11px] font-bold text-neutral-500 dark:text-neutral-400">
          ينتقل تلقائياً للحلقة التالية عند الانتهاء
        </span>
      </div>

      <div className="space-y-2">
        <div className="flex w-full items-center gap-3 rounded-2xl border border-primary-200 bg-primary-50/70 p-3 text-right dark:border-primary-900 dark:bg-primary-900/20">
          <span className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-xl bg-primary-600 text-xs font-extrabold text-white">
            <Play size={14} fill="currentColor" />
          </span>
          <span className="min-w-0 flex-1">
            <span className="block truncate text-sm font-extrabold text-primary-700 dark:text-primary-300">
              {queue[queueIndex]?.title}
            </span>
            <span className="block text-[11px] font-bold text-primary-600 dark:text-primary-400">يُشغّل الآن</span>
          </span>
        </div>

        {upcoming.map((idx, position) => {
          const episode = queue[idx];
          const resolvedDuration = resolvedDurations[episode.id];
          return (
            <button
              key={`${episode.id}-${idx}`}
              onClick={() => onPlay(episode)}
              className="flex w-full items-center gap-3 rounded-2xl border border-neutral-100 bg-white/80 p-3 text-right shadow-sm transition-all hover:border-primary-300 hover:bg-primary-50/50 dark:border-neutral-800 dark:bg-neutral-900/70 dark:hover:border-primary-800 dark:hover:bg-primary-950/20"
            >
              <span className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-xl bg-primary-50 text-xs font-extrabold text-primary-600 dark:bg-primary-900/30">
                {formatCount(idx + 1)}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block truncate text-sm font-bold text-neutral-800 dark:text-neutral-100">
                  {episode.title}
                </span>
                <span className="block text-[11px] text-neutral-500 dark:text-neutral-400">
                  {episode.duration_seconds > 0
                    ? formatDuration(episode.duration_seconds)
                    : !episode.audio_url || resolvedDuration === null
                      ? 'المدة غير متاحة'
                      : typeof resolvedDuration === 'number'
                        ? formatDuration(resolvedDuration)
                        : 'جارٍ تحديد المدة…'}
                </span>
              </span>
              {position === 0 && (
                <span className="flex-shrink-0 rounded-full bg-accent-50 px-2 py-1 text-[10px] font-extrabold text-accent-600 dark:bg-accent-900/20 dark:text-accent-400">
                  التالي
                </span>
              )}
              <Play size={16} className="flex-shrink-0 text-neutral-300" />
            </button>
          );
        })}
      </div>

      {upcoming.length === 0 && (
        <p className="mt-2 text-xs text-neutral-500 dark:text-neutral-400">دي آخر حلقة في القائمة.</p>
      )}
    </section>
  );
}
