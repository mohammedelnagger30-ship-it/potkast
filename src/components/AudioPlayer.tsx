import { useState, type MouseEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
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
  X,
  Maximize2,
  Loader2,
  NotebookPen,
  Video,
} from 'lucide-react';
import { useAudioPlayer, useAudioProgress } from '@/context/AudioPlayerContext';
import { useVideoPlayer, useVideoProgress } from '@/context/VideoPlayerContext';
import { OptimizedImage } from '@/components/OptimizedImage';
import { formatTime } from '@/types/podcast';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import { useAppShell } from '@/hooks/useAppShell';
import { useAuth } from '@/context/AuthContext';

const speedOptions = [0.75, 1, 1.25, 1.5, 2];

function PodcastSeekBar({ onSeek }: { onSeek: (time: number) => void }) {
  const { currentTime, duration } = useAudioProgress();
  const progress = duration > 0 ? (currentTime / duration) * 100 : 0;
  return (
    <div
      data-player-seek
      role="slider"
      tabIndex={0}
      aria-label="موضع التشغيل"
      aria-valuemin={0}
      aria-valuemax={Math.round(duration)}
      aria-valuenow={Math.round(currentTime)}
      aria-valuetext={`${formatTime(currentTime)} من ${formatTime(duration)}`}
      onKeyDown={(event) => {
        if (event.key === 'ArrowRight') { event.preventDefault(); onSeek(currentTime + 5); }
        if (event.key === 'ArrowLeft') { event.preventDefault(); onSeek(currentTime - 5); }
        if (event.key === 'Home') { event.preventDefault(); onSeek(0); }
        if (event.key === 'End') { event.preventDefault(); onSeek(duration); }
      }}
      className="relative h-6 cursor-pointer group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
      onClick={(e) => {
        const rect = e.currentTarget.getBoundingClientRect();
        const pct = (rect.right - e.clientX) / rect.width;
        onSeek(pct * duration);
      }}
    >
      <div className="absolute inset-x-0 top-2 h-1 bg-neutral-200 dark:bg-neutral-800">
        <div
          className="absolute inset-y-0 right-0 bg-primary-600"
          style={{ width: `${progress}%` }}
        />
      </div>
    </div>
  );
}

function PodcastTimeLabel({ className }: { className?: string }) {
  const { currentTime, duration } = useAudioProgress();
  return (
    <span className={className} dir="ltr">
      {formatTime(currentTime)} / {formatTime(duration)}
    </span>
  );
}

function PodcastCurrentTime({ className }: { className?: string }) {
  const { currentTime } = useAudioProgress();
  return (
    <span className={className} dir="ltr">
      {formatTime(currentTime)}
    </span>
  );
}

function CaptureIdeaButton({
  onNeedAuth,
  onCapture,
}: {
  onNeedAuth: () => void;
  onCapture: (timestamp: string) => void;
}) {
  const { user } = useAuth();
  const { currentTime } = useAudioProgress();
  return (
    <button
      onClick={() => {
        if (!user) { onNeedAuth(); return; }
        onCapture(formatTime(currentTime));
      }}
      className="flex items-center justify-center w-9 h-9 rounded-lg text-neutral-600 dark:text-neutral-400 hover:text-primary-600 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
      aria-label="التقاط فكرة عند الوقت الحالي"
      title="التقاط فكرة"
    >
      <NotebookPen size={18} />
    </button>
  );
}

function VideoDockSeekBar({ onSeek }: { onSeek: (time: number) => void }) {
  const { currentTime, duration } = useVideoProgress();
  const progressPercent = duration > 0 ? Math.min(100, (currentTime / duration) * 100) : 0;
  return (
    <div
      role="slider"
      tabIndex={0}
      aria-label="موضع الفيديو"
      aria-valuemin={0}
      aria-valuemax={Math.round(duration)}
      aria-valuenow={Math.round(currentTime)}
      aria-valuetext={`${formatTime(currentTime)} من ${formatTime(duration)}`}
      onKeyDown={(event) => {
        if (event.key === 'ArrowRight') { event.preventDefault(); onSeek(currentTime + 5); }
        if (event.key === 'ArrowLeft') { event.preventDefault(); onSeek(currentTime - 5); }
        if (event.key === 'Home') { event.preventDefault(); onSeek(0); }
        if (event.key === 'End') { event.preventDefault(); onSeek(duration); }
      }}
      className="relative h-5 cursor-pointer group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
      onClick={(event) => {
        const rect = event.currentTarget.getBoundingClientRect();
        onSeek(((rect.right - event.clientX) / rect.width) * duration);
      }}
    >
      <div className="absolute inset-x-0 top-2 h-1 bg-neutral-200 dark:bg-neutral-800">
        <div
          className="absolute inset-y-0 right-0 bg-primary-600"
          style={{ width: `${progressPercent}%` }}
        />
      </div>
    </div>
  );
}

function VideoDockTime() {
  const { currentTime } = useVideoProgress();
  return <span className="shrink-0 tabular-nums">{formatTime(currentTime)}</span>;
}

export function AudioPlayer() {
  const navigate = useNavigate();
  const {
    currentEpisode,
    currentPodcast,
    queue,
    isPlaying,
    isBuffering,
    volume,
    playbackRate,
    repeatMode,
    togglePlay,
    seek,
    skip,
    setVolume,
    setPlaybackRate,
    cycleRepeatMode,
    playNext,
    playPrev,
    stop,
  } = useAudioPlayer();
  const videoPlayer = useVideoPlayer();
  const [showSpeedMenu, setShowSpeedMenu] = useState(false);
  const shell = useAppShell();

  // Clicking anywhere on the bar (cover, title, empty space) opens the full
  // player. Controls, links and the seek bar keep their own behaviour.
  const openFullPlayer = (event: MouseEvent<HTMLDivElement>) => {
    if ((event.target as HTMLElement).closest('button, a, input, [data-player-seek]')) return;
    navigate('/player');
  };

  const captureIdea = (timestamp: string) => {
    if (!currentEpisode) return;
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

  const desktopShell = shell === 'desktop';
  const surfaceClass = desktopShell
    ? 'overflow-hidden rounded-2xl border border-neutral-200/80 bg-white/90 shadow-2xl backdrop-blur-xl dark:border-neutral-800 dark:bg-neutral-900/90'
    : 'glass-effect border-t border-neutral-200 dark:border-neutral-800 shadow-lg overflow-hidden';

  if (videoPlayer.currentVideo && videoPlayer.mode === 'audio') {
    const video = videoPlayer.currentVideo;
    const videoDockPosition = desktopShell
      ? 'fixed bottom-4 inset-x-4 z-[85] mx-auto max-w-4xl sm:bottom-6'
      : 'fixed bottom-[calc(62px+env(safe-area-inset-bottom))] inset-x-0 z-[85] lg:bottom-0 lg:right-64 lg:left-0 lg:w-auto';
    const thumbnail = `https://i.ytimg.com/vi/${video.id}/hqdefault.jpg`;

    return (
      <div className={videoDockPosition}>
        <div className={surfaceClass}>
          <VideoDockSeekBar onSeek={videoPlayer.seek} />

          <div className="flex items-center gap-2 px-2.5 py-2 sm:gap-3 sm:px-3 sm:py-2.5 lg:px-6 lg:py-3">
            <Link
              to={`/reels?v=${encodeURIComponent(video.id)}`}
              className="flex min-w-0 flex-1 items-center gap-2 sm:gap-3"
              aria-label={`فتح الفيديو: ${video.title}`}
            >
              <img
                src={thumbnail}
                alt=""
                loading="lazy"
                referrerPolicy="no-referrer"
                className="h-10 w-10 flex-shrink-0 rounded-lg object-cover sm:h-11 sm:w-11 lg:h-12 lg:w-12"
              />
              <span className="min-w-0 flex-1">
                <span className="block truncate text-[13px] font-bold leading-tight text-neutral-900 dark:text-white sm:text-sm">
                  {video.title}
                </span>
                <span className="mt-0.5 flex min-w-0 items-center gap-1 text-[11px] text-neutral-500 dark:text-neutral-400 sm:text-xs">
                  <Video size={11} className="shrink-0" />
                  <span className="truncate">
                    {videoPlayer.error ? (
                      <span className="text-error-500">{videoPlayer.error}</span>
                    ) : videoPlayer.isBuffering ? (
                      'جارٍ تحميل الفيديو...'
                    ) : (
                      video.channelName || 'فيديو من الريلز'
                    )}
                  </span>
                  <span className="shrink-0 text-neutral-300 dark:text-neutral-600">•</span>
                  <VideoDockTime />
                </span>
              </span>
            </Link>

            <div className="flex flex-shrink-0 items-center gap-0.5 sm:gap-1">
              <button
                type="button"
                onClick={() => videoPlayer.skip(-15)}
                className="hidden h-9 w-9 items-center justify-center rounded-lg text-neutral-600 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800 sm:flex"
                aria-label="رجوع 15 ثانية"
              >
                <Rewind size={17} />
              </button>
              <button
                type="button"
                onClick={videoPlayer.togglePlay}
                className="flex h-9 w-9 items-center justify-center rounded-full bg-primary-600 text-white shadow-sm transition hover:bg-primary-700 active:scale-95 sm:h-10 sm:w-10"
                aria-label={videoPlayer.isPlaying ? 'إيقاف مؤقت' : 'تشغيل'}
              >
                {videoPlayer.isBuffering ? (
                  <Loader2 size={17} className="animate-spin" />
                ) : videoPlayer.isPlaying ? (
                  <Pause size={17} fill="currentColor" />
                ) : (
                  <Play size={17} fill="currentColor" className="mr-0.5" />
                )}
              </button>
              <button
                type="button"
                onClick={() => videoPlayer.skip(15)}
                className="hidden h-9 w-9 items-center justify-center rounded-lg text-neutral-600 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800 sm:flex"
                aria-label="تقديم 15 ثانية"
              >
                <FastForward size={17} />
              </button>
              <button
                type="button"
                onClick={() => videoPlayer.setVolume(videoPlayer.volume > 0 ? 0 : 1)}
                className="hidden h-9 w-9 items-center justify-center rounded-lg text-neutral-600 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800 sm:flex"
                aria-label={videoPlayer.volume > 0 ? 'كتم الصوت' : 'تشغيل الصوت'}
              >
                {videoPlayer.volume > 0 ? <Volume2 size={17} /> : <VolumeX size={17} />}
              </button>
              <button
                type="button"
                onClick={videoPlayer.stop}
                className="flex h-9 w-9 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-error-500 dark:hover:bg-neutral-800"
                aria-label="إغلاق"
              >
                <X size={17} />
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (!currentEpisode) return null;

  const coverUrl = currentPodcast ? podcastCoverUrl(currentPodcast, currentEpisode.image_url) : '';
  const podcastTitle = currentPodcast?.title || '';
  const host = currentPodcast?.host;

  // Desktop web docks a compact floating player. The APK and phone-sized web
  // views use the full-width bar above the bottom navigation.
  const positionClass = desktopShell
    ? 'fixed bottom-4 inset-x-4 z-50 mx-auto max-w-4xl cursor-pointer sm:bottom-6'
    : 'fixed bottom-[calc(62px+env(safe-area-inset-bottom))] inset-x-0 z-50 cursor-pointer lg:bottom-0 lg:right-64 lg:left-0 lg:w-auto';

  return (
    <>
      <div
        onClick={openFullPlayer}
        title="افتح المشغل الكامل"
        className={positionClass}
      >
        <div className={surfaceClass}>
          {/* Progress bar (top line) — a real slider for keyboard users. */}
          <PodcastSeekBar onSeek={seek} />

          {/* Main content */}
          <div className="flex items-center gap-2 px-2.5 py-2 sm:gap-3 sm:px-3 sm:py-2.5 lg:px-6 lg:py-3">
            {/* Cover + info */}
            <div className="flex min-w-0 flex-1 items-center gap-2 sm:gap-3 lg:flex-none lg:w-64">
              {coverUrl ? (
                <OptimizedImage
                  src={coverUrl}
                  alt={podcastTitle}
                  width={96}
                  priority
                  sizes="48px"
                  className="h-10 w-10 flex-shrink-0 rounded-lg object-cover sm:h-11 sm:w-11 lg:h-12 lg:w-12"
                />
              ) : (
                <div className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-lg bg-primary-600 text-white sm:h-11 sm:w-11 lg:h-12 lg:w-12">
                  <Play size={20} fill="currentColor" />
                </div>
              )}
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13px] font-bold leading-tight text-neutral-900 dark:text-white sm:text-sm">
                  {currentEpisode.title}
                </p>
                <p className="mt-0.5 flex min-w-0 items-center gap-1 text-[11px] text-neutral-500 dark:text-neutral-400 sm:text-xs">
                  {isBuffering ? (
                    <span className="inline-flex min-w-0 items-center gap-1 truncate text-primary-600 dark:text-primary-400">
                      <Loader2 size={11} className="shrink-0 animate-spin" />
                      <span className="truncate">جاري تحميل الصوت...</span>
                    </span>
                  ) : (
                    <>
                      <span className="truncate">{podcastTitle}</span>
                      {host?.slug && (
                        <>
                          <span className="shrink-0 text-neutral-300 dark:text-neutral-600">·</span>
                          <Link to={`/hosts/${host.slug}`} className="shrink-0 truncate hover:text-primary-600 dark:hover:text-primary-400 transition-colors">{host.name_ar}</Link>
                        </>
                      )}
                    </>
                  )}
                </p>
              </div>
            </div>

            {/* Center controls */}
            <div className="flex items-center gap-1 lg:gap-2 mx-auto">
              <div className="hidden sm:flex">
                <CaptureIdeaButton
                  onNeedAuth={() => navigate('/auth')}
                  onCapture={captureIdea}
                />
              </div>
              <button
                onClick={playPrev}
                className="hidden lg:flex items-center justify-center w-9 h-9 rounded-lg text-neutral-600 dark:text-neutral-400 hover:text-primary-600 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
                aria-label="السابق"
              >
                <SkipForward size={18} />
              </button>

              <button
                onClick={() => skip(-15)}
                className="hidden sm:flex items-center justify-center w-9 h-9 rounded-lg text-neutral-600 dark:text-neutral-400 hover:text-primary-600 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
                aria-label="رجوع 15 ثانية"
              >
                <Rewind size={18} />
              </button>

              <button
                onClick={togglePlay}
                className="flex items-center justify-center w-11 h-11 rounded-full bg-primary-600 text-white hover:bg-primary-700 active:scale-95 transition-all shadow-sm"
                aria-label={isBuffering ? 'جارٍ التشغيل' : isPlaying ? 'إيقاف' : 'تشغيل'}
              >
                {isBuffering ? (
                  <Loader2 size={20} className="animate-spin" />
                ) : isPlaying ? (
                  <Pause size={20} fill="currentColor" />
                ) : (
                  <Play size={20} fill="currentColor" className="mr-0.5" />
                )}
              </button>

              <button
                onClick={() => skip(15)}
                className="hidden sm:flex items-center justify-center w-9 h-9 rounded-lg text-neutral-600 dark:text-neutral-400 hover:text-primary-600 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
                aria-label="تقديم 15 ثانية"
              >
                <FastForward size={18} />
              </button>

              <button
                onClick={playNext}
                className="hidden lg:flex items-center justify-center w-9 h-9 rounded-lg text-neutral-600 dark:text-neutral-400 hover:text-primary-600 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
                aria-label="التالي"
              >
                <SkipBack size={18} />
              </button>
            </div>

            {/* Right controls */}
            <div className="hidden lg:flex items-center gap-3 w-64 justify-end">
              {/* Time */}
              <PodcastTimeLabel className="text-xs text-neutral-500 dark:text-neutral-400 tabular-nums" />

              {/* Repeat */}
              <button
                onClick={cycleRepeatMode}
                className={`flex items-center justify-center w-8 h-8 rounded-lg transition-all ${
                  repeatMode !== 'none'
                    ? 'text-primary-600 bg-primary-50 dark:bg-primary-900/20'
                    : 'text-neutral-500 dark:text-neutral-400 hover:text-neutral-600 dark:hover:text-neutral-300'
                }`}
                aria-label="تكرار"
              >
                {repeatMode === 'one' ? <Repeat1 size={18} /> : <Repeat size={18} />}
              </button>

              {/* Speed */}
              <div className="relative">
                <button
                  onClick={() => setShowSpeedMenu(!showSpeedMenu)}
                  aria-label={`سرعة التشغيل ${playbackRate}x`}
                  aria-expanded={showSpeedMenu}
                  aria-haspopup="menu"
                  className="flex items-center justify-center px-2.5 h-8 rounded-lg text-xs font-bold text-neutral-600 dark:text-neutral-300 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all min-w-[44px]"
                >
                  {playbackRate}x
                </button>
                {showSpeedMenu && (
                  <>
                    <div className="fixed inset-0 z-50" onClick={() => setShowSpeedMenu(false)} />
                    <div className="absolute bottom-full mb-2 left-1/2 -translate-x-1/2 bg-white dark:bg-neutral-800 rounded-xl shadow-lg border border-neutral-200 dark:border-neutral-700 py-1 z-50 min-w-[80px]">
                      {speedOptions.map((speed) => (
                        <button
                          key={speed}
                          onClick={() => {
                            setPlaybackRate(speed);
                            setShowSpeedMenu(false);
                          }}
                          className={`block w-full px-4 py-2 text-sm text-center font-semibold transition-all ${
                            playbackRate === speed
                              ? 'text-primary-600 bg-primary-50 dark:bg-primary-900/20'
                              : 'text-neutral-600 dark:text-neutral-300 hover:bg-neutral-50 dark:hover:bg-neutral-700'
                          }`}
                        >
                          {speed}x
                        </button>
                      ))}
                    </div>
                  </>
                )}
              </div>

              {/* Volume */}
              <div className="flex items-center gap-1.5">
                <button
                  onClick={() => setVolume(volume > 0 ? 0 : 1)}
                  aria-label={volume > 0 ? 'كتم الصوت' : 'تشغيل الصوت'}
                  className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-neutral-600 dark:hover:bg-neutral-800 dark:hover:text-neutral-300"
                >
                  {volume > 0 ? <Volume2 size={18} /> : <VolumeX size={18} />}
                </button>
                <label htmlFor="player-volume" className="sr-only">مستوى الصوت</label>
                <input
                  id="player-volume"
                  type="range"
                  min={0}
                  max={1}
                  step={0.01}
                  value={volume}
                  aria-valuetext={`${Math.round(volume * 100)}٪`}
                  onChange={(e) => setVolume(parseFloat(e.target.value))}
                  className="w-16 accent-primary-600 cursor-pointer"
                />
              </div>

              {/* Full player */}
              <button
                onClick={() => navigate('/player')}
                className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800"
                aria-label="فتح المشغل الكامل"
                title="فتح المشغل الكامل"
              >
                <Maximize2 size={18} />
              </button>

              {/* Close */}
              <button
                onClick={stop}
                className="flex h-9 w-9 flex-shrink-0 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 transition hover:bg-neutral-100 hover:text-error-500 dark:hover:bg-neutral-800 dark:hover:text-error-400"
                aria-label="إغلاق"
              >
                <X size={18} />
              </button>
            </div>

            {/* Mobile: time + speed */}
            <div className="flex lg:hidden items-center gap-2 flex-shrink-0">
              <PodcastCurrentTime className="text-[10px] text-neutral-500 dark:text-neutral-400 tabular-nums" />
              {queue.length > 1 && (
                <button
                  onClick={playNext}
                  className="flex h-9 w-9 items-center justify-center rounded-lg text-neutral-600 dark:text-neutral-400 hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800"
                  aria-label="تشغيل التالي"
                  title="تشغيل التالي"
                >
                  <SkipBack size={16} />
                </button>
              )}
              <button
                onClick={() => {
                  const idx = speedOptions.indexOf(playbackRate);
                  const nextIdx = (idx + 1) % speedOptions.length;
                  setPlaybackRate(speedOptions[nextIdx]);
                }}
                className="hidden sm:flex items-center justify-center px-2 min-h-9 rounded-lg text-[10px] font-bold text-neutral-600 dark:text-neutral-300 bg-neutral-100 dark:bg-neutral-800"
              >
                {playbackRate}x
              </button>
              <button
                onClick={() => navigate('/player')}
                className="inline-flex min-h-9 min-w-9 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 hover:text-primary-600 transition-all"
                aria-label="فتح المشغل الكامل"
                title="فتح المشغل الكامل"
              >
                <Maximize2 size={17} />
              </button>
              <button
                onClick={stop}
                className="inline-flex min-h-9 min-w-9 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 hover:text-error-500 transition-all"
                aria-label="إغلاق المشغّل"
                title="إغلاق المشغّل"
              >
                <X size={17} />
              </button>
            </div>
          </div>
        </div>
      </div>
    </>
  );
}
