import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  FastForward,
  Headphones,
  Loader2,
  Maximize2,
  Minimize2,
  Pause,
  Play,
  Rewind,
  RotateCcw,
  SkipBack,
  SkipForward,
  Volume2,
  VolumeX,
  X,
  Zap,
} from 'lucide-react';
import { useVideoPlayer, useVideoProgress } from '@/context/VideoPlayerContext';
import { formatTime } from '@/types/podcast';

const speedOptions = [0.75, 1, 1.25, 1.5, 2];

/**
 * One player for videos that only exist on YouTube.
 *
 * In `video` mode it takes over the screen with YouTube's official embed and
 * Sada's own controls. In `audio` mode the embed stays alive in a 1px box while
 * the app-wide audio player dock exposes controls and metadata.
 */
export function VideoPlayer() {
  const {
    currentVideo,
    queue,
    mode,
    isPlaying,
    isBuffering,
    isReady,
    volume,
    playbackRate,
    error,
    immersive,
    stageFit,
    playVideo,
    togglePlay,
    seek,
    skip,
    playNext,
    playPrev,
    setVolume,
    setPlaybackRate,
    setMode,
    toggleStageFit,
    stop,
  } = useVideoPlayer();
  const { currentTime, duration, credit } = useVideoProgress();
  const [showSpeedMenu, setShowSpeedMenu] = useState(false);

  useEffect(() => {
    if (!currentVideo || immersive || mode === 'audio') return undefined;
    const onBack = (event: Event) => {
      event.preventDefault();
      if (showSpeedMenu) {
        setShowSpeedMenu(false);
        return;
      }
      stop();
    };
    window.addEventListener('sada:back-button', onBack);
    return () => window.removeEventListener('sada:back-button', onBack);
  }, [currentVideo, immersive, mode, showSpeedMenu, stop]);

  if (!currentVideo) return null;

  // The immersive feed draws its own full-screen controls above this player.
  // Keeping this overlay out of the way avoids two competing control surfaces.
  if (immersive) return null;
  // Audio-only video playback uses the app-wide persistent AudioPlayer dock.
  if (mode === 'audio') return null;

  const hasQueue = queue.length > 1;
  const channelLink = currentVideo.channelSlug ? `/hosts/${currentVideo.channelSlug}` : '';

  return (
    <div className="fixed inset-0 z-[90] flex flex-col bg-gradient-to-t from-black/85 via-black/10 to-black/65">
      <header className="pointer-events-auto flex items-start justify-between gap-3 p-3 pt-[calc(0.75rem+env(safe-area-inset-top))] text-white sm:p-5 sm:pt-[calc(1.25rem+env(safe-area-inset-top))]">
        <div className="flex min-w-0 items-start gap-2">
          <button
            onClick={stop}
            className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-lg bg-white/10 transition-colors hover:bg-white/20"
            aria-label="إغلاق الفيديو"
          >
            <X size={18} />
          </button>
          <div className="min-w-0">
            <h2 className="line-clamp-2 text-sm font-extrabold leading-relaxed sm:text-base">
              {currentVideo.title}
            </h2>
            <p className="mt-0.5 truncate text-[11px] text-white/70">
              {currentVideo.channelName && (
                <>
                  {channelLink ? (
                    <Link
                      to={channelLink}
                      onClick={() => setMode('audio')}
                      className="font-bold hover:text-white"
                    >
                      {currentVideo.channelName}
                    </Link>
                  ) : (
                    currentVideo.channelName
                  )}
                  {' • '}
                </>
              )}
              فيديو من يوتيوب
            </p>
          </div>
        </div>

        <div className="flex flex-shrink-0 items-center gap-2">
          <Link
            to="/reels"
            className="flex items-center gap-1.5 rounded-lg border border-accent-400/30 bg-accent-500/15 px-2.5 py-2 text-[11px] font-extrabold text-accent-200 transition-colors hover:bg-accent-500/25"
            title="نقاط الفيديو تُحتسب على الخادم — نقطة لكل دقيقة مشاهدة"
          >
            <Zap size={14} fill="currentColor" />
            <span className="tabular-nums">{credit.totalMinutes}</span>
            <span className="hidden sm:inline">دقيقة</span>
          </Link>
          <button
            onClick={() => setMode('audio')}
            className="flex items-center gap-1.5 rounded-lg bg-white/10 px-3 py-2 text-[11px] font-bold transition-colors hover:bg-white/20 sm:text-xs"
            aria-label="الاستماع للصوت فقط"
            title="الاستماع للصوت فقط"
          >
            <Headphones size={15} />
            <span className="hidden sm:inline">صوت فقط</span>
          </button>
          <button
            onClick={toggleStageFit}
            className="flex h-9 w-9 items-center justify-center rounded-lg bg-white/10 transition-colors hover:bg-white/20"
            aria-label={stageFit === 'fill' ? 'عرض كل الفيديو' : 'ملء الشاشة'}
            title={stageFit === 'fill' ? 'عرض كل الفيديو' : 'ملء الشاشة'}
          >
            {stageFit === 'fill' ? <Minimize2 size={16} /> : <Maximize2 size={16} />}
          </button>
        </div>
      </header>

      <div className="pointer-events-none flex flex-1 items-center justify-center">
        {error ? (
          <div className="pointer-events-auto mx-4 max-w-sm rounded-2xl bg-black/70 p-5 text-center text-white backdrop-blur">
            <p className="text-sm font-bold leading-relaxed">{error}</p>
            <button
              type="button"
              onClick={() => playVideo(currentVideo, queue)}
              className="mt-3 inline-flex items-center gap-1.5 rounded-xl bg-primary-600 px-4 py-2 text-xs font-bold text-white hover:bg-primary-700"
            >
              <RotateCcw size={15} />
              إعادة المحاولة
            </button>
          </div>
        ) : !isReady || isBuffering ? (
          <div className="pointer-events-none flex flex-col items-center gap-3 text-white/80">
            <Loader2 size={36} className="animate-spin" />
            <span className="text-xs font-bold">جارٍ تجهيز الفيديو...</span>
          </div>
        ) : !isPlaying ? (
          <button
            type="button"
            onClick={togglePlay}
            className="pointer-events-auto flex h-20 w-20 items-center justify-center rounded-full bg-white/95 text-neutral-900 shadow-2xl transition-transform hover:scale-105 active:scale-95"
            aria-label="تشغيل الفيديو"
          >
            <Play size={34} fill="currentColor" className="mr-1" />
          </button>
        ) : null}
      </div>

      <footer className="pointer-events-auto p-3 pb-[calc(0.75rem+env(safe-area-inset-bottom))] text-white sm:p-5">
        <input
          type="range"
          dir="ltr"
          min={0}
          max={duration || 1}
          step={1}
          value={Math.min(currentTime, duration || 1)}
          onChange={(event) => seek(Number(event.target.value))}
          aria-label="موضع الفيديو"
          className="h-1.5 w-full cursor-pointer accent-primary-500"
        />
        <div className="mt-1.5 flex items-center justify-between text-[11px] font-bold tabular-nums text-white/70" dir="ltr">
          <span className="text-white">{formatTime(currentTime)}</span>
          <span>{duration > 0 ? formatTime(duration) : '--:--'}</span>
        </div>

        <div className="mt-2 flex flex-wrap items-center justify-between gap-3" dir="rtl">
          <div className="flex items-center gap-1 sm:gap-2">
            <button
              onClick={playPrev}
              disabled={!hasQueue}
              className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-colors hover:bg-white/10 hover:text-white disabled:opacity-30"
              aria-label="الفيديو السابق"
            >
              <SkipForward size={20} />
            </button>
            <button
              onClick={() => skip(-15)}
              className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-colors hover:bg-white/10 hover:text-white"
              aria-label="رجوع 15 ثانية"
            >
              <Rewind size={20} />
            </button>
            <button
              onClick={togglePlay}
              className="flex h-14 w-14 items-center justify-center rounded-full bg-white text-neutral-900 shadow-lg transition-transform hover:scale-105 active:scale-95"
              aria-label={isBuffering ? 'جارٍ التشغيل' : isPlaying ? 'إيقاف مؤقت' : 'تشغيل'}
            >
              {isBuffering ? (
                <Loader2 size={24} className="animate-spin" />
              ) : isPlaying ? (
                <Pause size={24} fill="currentColor" />
              ) : (
                <Play size={24} fill="currentColor" className="mr-0.5" />
              )}
            </button>
            <button
              onClick={() => skip(15)}
              className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-colors hover:bg-white/10 hover:text-white"
              aria-label="تقديم 15 ثانية"
            >
              <FastForward size={20} />
            </button>
            <button
              onClick={playNext}
              disabled={!hasQueue}
              className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-colors hover:bg-white/10 hover:text-white disabled:opacity-30"
              aria-label="الفيديو التالي"
            >
              <SkipBack size={20} />
            </button>
          </div>

          <div className="flex items-center gap-2">
            <div className="relative">
              <button
                onClick={() => setShowSpeedMenu((value) => !value)}
                className="rounded-lg px-2.5 py-1.5 text-xs font-extrabold text-white/80 transition-colors hover:bg-white/10 hover:text-white"
                aria-label="سرعة التشغيل"
                aria-expanded={showSpeedMenu}
              >
                {playbackRate}x
              </button>
              {showSpeedMenu && (
                <>
                  <div className="fixed inset-0 z-[95]" onClick={() => setShowSpeedMenu(false)} />
                  <div className="absolute bottom-full left-1/2 z-[100] mb-2 min-w-[80px] -translate-x-1/2 rounded-xl border border-white/10 bg-neutral-900 p-1 shadow-xl">
                    {speedOptions.map((speed) => (
                      <button
                        key={speed}
                        onClick={() => {
                          setPlaybackRate(speed);
                          setShowSpeedMenu(false);
                        }}
                        className={`block w-full rounded-lg px-3 py-2 text-center text-xs font-bold transition-colors ${
                          playbackRate === speed
                            ? 'bg-primary-600 text-white'
                            : 'text-white/80 hover:bg-white/10'
                        }`}
                      >
                        {speed}x
                      </button>
                    ))}
                  </div>
                </>
              )}
            </div>

            <button
              onClick={() => setVolume(volume > 0 ? 0 : 1)}
              className="flex h-9 w-9 items-center justify-center rounded-lg text-white/80 transition-colors hover:bg-white/10 hover:text-white"
              aria-label={volume > 0 ? 'كتم الصوت' : 'تشغيل الصوت'}
            >
              {volume > 0 ? <Volume2 size={18} /> : <VolumeX size={18} />}
            </button>
            <input
              type="range"
              min={0}
              max={1}
              step={0.01}
              value={volume}
              onChange={(event) => setVolume(parseFloat(event.target.value))}
              aria-label="مستوى الصوت"
              className="w-20 cursor-pointer accent-primary-500"
            />

            <button
              onClick={() => {
                seek(0);
                if (!isPlaying) togglePlay();
              }}
              className="flex h-9 w-9 items-center justify-center rounded-lg text-white/70 transition-colors hover:bg-white/10 hover:text-white"
              aria-label="إعادة من البداية"
              title="إعادة من البداية"
            >
              <RotateCcw size={16} />
            </button>
          </div>
        </div>

        <p className="mt-2 text-[10px] text-white/50">
          المشاهدة كاملة داخل صدى — بدون روابط خارجية. «صوت فقط» يبقي التشغيل مستمراً وأنت تتصفّح.
          {' '}تُحتسب نقطة لكل دقيقة مشاهدة حقيقية على الخادم، والقفز لا يمنح نقاطاً.
        </p>
      </footer>
    </div>
  );
}
