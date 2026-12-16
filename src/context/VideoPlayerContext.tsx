import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import { loadYouTubeApi, type YouTubePlayer } from '@/lib/youtubeApi';
import { announceVideoStarted, AUDIO_STARTED_EVENT } from '@/lib/mediaEvents';
import { useAuth } from '@/context/AuthContext';
import { fetchMyVideoWatch, recordVideoWatch } from '@/lib/videoStats';
import { notifyProgressChanged, notifyVideoCredited } from '@/lib/progress';

/** A verified public YouTube video that can be watched or listened to in Sada. */
export interface PlayableVideo {
  id: string;
  title: string;
  channelName: string;
  channelSlug: string;
  channelUrl: string;
  topic?: string;
}

export type VideoMode = 'video' | 'audio';

/**
 * How the immersive stage presents the 16:9 source:
 * - `contain`: the whole 16:9 frame over a blurred backdrop.
 * - `balanced`: a taller portrait cinema card (~4:5) that fills more of a
 *   portrait screen while keeping gentle side pan instead of extreme cropping.
 * - `fill`: covers the screen edge to edge like a vertical reels app, cropping
 *   the sides of the horizontal source (the visitor can pan the frame).
 */
export type StageFit = 'contain' | 'balanced' | 'fill';

const STAGE_FIT_KEY = 'sada:reels-stage-fit:v2';
const AUTO_ADVANCE_KEY = 'sada:reels-auto-advance';

const readStageFit = (): StageFit => {
  if (typeof localStorage !== 'undefined') {
    try {
      const stored = localStorage.getItem(STAGE_FIT_KEY);
      if (stored === 'fill' || stored === 'balanced' || stored === 'contain') return stored;
    } catch {
      // Storage can be unavailable; fall through to the responsive default.
    }
  }
  // Portrait phones default to a balanced vertical cinema card so YouTube
  // videos keep their details instead of being cropped aggressively. Taller
  // stages remain available through the one-tap display controls.
  if (typeof window !== 'undefined' && window.innerHeight > window.innerWidth) return 'balanced';
  return 'contain';
};

const readAutoAdvance = (): boolean => {
  if (typeof localStorage !== 'undefined') {
    try {
      const stored = localStorage.getItem(AUTO_ADVANCE_KEY);
      if (stored === 'false') return false;
      if (stored === 'true') return true;
    } catch {
      // Storage can be unavailable; default to auto-advance.
    }
  }
  return true;
};

/**
 * Server-validated video minutes. `totalMinutes` is what the server has paid,
 * `sessionXp` is what this tab earned since it was opened, and `pendingSeconds`
 * is measured playback that has not been flushed yet.
 */
export interface VideoCredit {
  totalMinutes: number;
  sessionSeconds: number;
  sessionXp: number;
  pendingSeconds: number;
  lastAwardXp: number;
  lastAwardAt: number;
}

interface VideoPlayerState {
  currentVideo: PlayableVideo | null;
  queue: PlayableVideo[];
  queueIndex: number;
  mode: VideoMode;
  isPlaying: boolean;
  isBuffering: boolean;
  isReady: boolean;
  volume: number;
  playbackRate: number;
  error: string | null;
  immersive: boolean;
  stageFit: StageFit;
  autoAdvance: boolean;
}

export interface VideoProgressState {
  currentTime: number;
  duration: number;
  credit: VideoCredit;
}

interface VideoPlayerContextValue extends VideoPlayerState {
  playVideo: (video: PlayableVideo, queue?: PlayableVideo[]) => void;
  togglePlay: () => void;
  seek: (time: number) => void;
  skip: (seconds: number) => void;
  playNext: () => void;
  playPrev: () => void;
  setVolume: (volume: number) => void;
  setPlaybackRate: (rate: number) => void;
  setMode: (mode: VideoMode) => void;
  setStageFit: (fit: StageFit) => void;
  toggleStageFit: () => void;
  toggleAutoAdvance: () => void;
  panStage: (deltaX: number) => void;
  stop: () => void;
  startFeed: () => void;
  endFeed: () => void;
}

const VideoPlayerContext = createContext<VideoPlayerContextValue | undefined>(undefined);
const VideoProgressContext = createContext<VideoProgressState | undefined>(undefined);

const PLAYER_STATE = {
  ENDED: 0,
  PLAYING: 1,
  PAUSED: 2,
  BUFFERING: 3,
  CUED: 5,
} as const;

// A video credit RPC carries at most 20 measured seconds. The regular flush
// cadence is slower than that, so a normal session sends one exact batch and
// keeps the remainder for later — the server never sees more time than really
// elapsed.
const MAX_VIDEO_CREDIT_PER_CALL = 20;
const VIDEO_FLUSH_INTERVAL_MS = 12_000;
// Ignore absurd pending growth if the server stays unreachable for a long time.
const MAX_PENDING_PER_VIDEO = 900;

interface PendingVideoWatch {
  seconds: number;
  title: string;
  slug: string;
  duration: number;
  key: string;
}

const newEventKey = () =>
  globalThis.crypto?.randomUUID?.() || `video-${Date.now()}-${Math.random().toString(36).slice(2)}`;

const EMPTY_CREDIT: VideoCredit = {
  totalMinutes: 0,
  sessionSeconds: 0,
  sessionXp: 0,
  pendingSeconds: 0,
  lastAwardXp: 0,
  lastAwardAt: 0,
};

const thumbnailFor = (id: string) => `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;

export function VideoPlayerProvider({ children }: { children: ReactNode }) {
  const mountRef = useRef<HTMLDivElement | null>(null);
  const stageRef = useRef<HTMLDivElement | null>(null);
  const playerRef = useRef<YouTubePlayer | null>(null);
  const playerReadyRef = useRef(false);
  const creatingPlayerRef = useRef(false);
  const reelStallTimerRef = useRef<number | null>(null);
  const reelStartRetryRef = useRef<number | null>(null);
  const pendingVideoIdRef = useRef<string | null>(null);
  const loadedVideoIdRef = useRef<string | null>(null);
  const { user, refreshProfile } = useAuth();

  const [currentVideo, setCurrentVideo] = useState<PlayableVideo | null>(null);
  const [queue, setQueue] = useState<PlayableVideo[]>([]);
  const [queueIndex, setQueueIndex] = useState(0);
  const [mode, setModeState] = useState<VideoMode>('video');
  const [isPlaying, setIsPlaying] = useState(false);
  const [isBuffering, setIsBuffering] = useState(false);
  const [isReady, setIsReady] = useState(false);
  const [currentTime, setCurrentTime] = useState(0);
  const [duration, setDuration] = useState(0);
  const [volume, setVolumeState] = useState(1);
  const [playbackRate, setPlaybackRateState] = useState(1);
  const [error, setError] = useState<string | null>(null);
  const [credit, setCredit] = useState<VideoCredit>(EMPTY_CREDIT);
  const [immersive, setImmersive] = useState(false);
  const [stageFit, setStageFitState] = useState<StageFit>(readStageFit);
  const [autoAdvance, setAutoAdvanceState] = useState<boolean>(readAutoAdvance);
  const stagePanRef = useRef(0);

  // The YouTube iframe callbacks are created once per video. Refs keep them
  // connected to the newest queue/state without rebuilding the player.
  const queueRef = useRef<PlayableVideo[]>([]);
  const queueIndexRef = useRef(0);
  const isPlayingRef = useRef(false);
  const currentVideoRef = useRef<PlayableVideo | null>(null);
  const currentTimeRef = useRef(0);
  const durationRef = useRef(0);
  const volumeRef = useRef(1);
  const playbackRateRef = useRef(1);
  const immersiveRef = useRef(false);
  const stageFitRef = useRef<StageFit>(stageFit);
  const autoAdvanceRef = useRef<boolean>(autoAdvance);
  const advanceRef = useRef<(direction: 1 | -1) => void>(() => undefined);
  const endedRef = useRef<() => void>(() => undefined);

  // Measured watch time, keyed by video id. A batch keeps its idempotency key
  // until the server accepts it, so a lost response can never pay twice.
  const pendingVideoRef = useRef<Map<string, PendingVideoWatch>>(new Map());
  const saveVideoChainRef = useRef<Map<string, Promise<void>>>(new Map());
  const flushVideoRef = useRef<(videoId?: string) => Promise<void>>(async () => undefined);
  const lastVideoFlushRef = useRef(0);
  const lastSampleRef = useRef<{ at: number; position: number } | null>(null);
  const blockedUntilRef = useRef(0);
  const refreshProfileRef = useRef(refreshProfile);

  useEffect(() => { queueRef.current = queue; }, [queue]);
  useEffect(() => { queueIndexRef.current = queueIndex; }, [queueIndex]);
  useEffect(() => { isPlayingRef.current = isPlaying; }, [isPlaying]);
  useEffect(() => { currentVideoRef.current = currentVideo; }, [currentVideo]);
  useEffect(() => { currentTimeRef.current = currentTime; }, [currentTime]);
  useEffect(() => { durationRef.current = duration; }, [duration]);
  useEffect(() => { volumeRef.current = volume; }, [volume]);
  useEffect(() => { playbackRateRef.current = playbackRate; }, [playbackRate]);
  useEffect(() => { immersiveRef.current = immersive; }, [immersive]);
  useEffect(() => { stageFitRef.current = stageFit; }, [stageFit]);
  useEffect(() => { autoAdvanceRef.current = autoAdvance; }, [autoAdvance]);
  useEffect(() => { refreshProfileRef.current = refreshProfile; }, [refreshProfile]);

  // The stage is positioned in CSS variables so every WebView (including older
  // Android builds without `dvh`) gets the real visible viewport, and the feed
  // can crop the landscape source to exactly the screen height when "fill" is
  // selected on a phone.
  useEffect(() => {
    const root = document.documentElement;
    const update = () => {
      const vv = window.visualViewport;
      const width = Math.round(vv?.width ?? window.innerWidth);
      const height = Math.round(vv?.height ?? window.innerHeight);
      root.style.setProperty('--sada-vw', `${width}px`);
      root.style.setProperty('--sada-vh', `${height}px`);
      // A 16:9 iframe that is as tall as the viewport: covering the screen
      // crops the sides instead of leaving letterbox bars.
      root.style.setProperty('--sada-fill-w', `${Math.round(Math.max(width, (height * 16) / 9))}px`);
    };
    update();
    window.addEventListener('resize', update);
    window.addEventListener('orientationchange', update);
    window.visualViewport?.addEventListener('resize', update);
    return () => {
      window.removeEventListener('resize', update);
      window.removeEventListener('orientationchange', update);
      window.visualViewport?.removeEventListener('resize', update);
    };
  }, []);

  const totalPendingSeconds = useCallback(() => {
    let total = 0;
    for (const entry of pendingVideoRef.current.values()) total += entry.seconds;
    return Math.max(0, Math.floor(total));
  }, []);

  const flushVideoWatch = useCallback((videoId?: string) => {
    if (!user) return Promise.resolve();
    const ids = videoId ? [videoId] : [...pendingVideoRef.current.keys()];
    const userId = user.id;

    const flushOne = (id: string) => {
      const previous = saveVideoChainRef.current.get(id) || Promise.resolve();
      const run = async () => {
        if (!userId || Date.now() < blockedUntilRef.current) return;
        const entry = pendingVideoRef.current.get(id);
        if (!entry || entry.seconds < 1) return;

        // Never claim more seconds than the wall clock since the last accepted
        // batch. This mirrors the server's check and avoids retry loops after
        // a hidden tab or a long pause.
        const sinceLast = lastVideoFlushRef.current
          ? Math.max(1, (Date.now() - lastVideoFlushRef.current) / 1000)
          : MAX_VIDEO_CREDIT_PER_CALL;
        const seconds = Math.min(
          Math.floor(entry.seconds),
          MAX_VIDEO_CREDIT_PER_CALL,
          Math.floor(sinceLast),
        );
        if (seconds <= 0) return;

        entry.seconds = Math.max(0, entry.seconds - seconds);
        if (entry.seconds <= 0) pendingVideoRef.current.delete(id);
        lastVideoFlushRef.current = Date.now();

        try {
          const result = await recordVideoWatch(
            id,
            entry.slug,
            entry.title,
            seconds,
            Math.floor(entry.duration || 0),
            entry.key,
          );
          setCredit((previousCredit) => ({
            ...previousCredit,
            totalMinutes: Math.max(previousCredit.totalMinutes, result.totalMinutes),
            sessionSeconds: previousCredit.sessionSeconds + result.creditedSeconds,
            sessionXp: previousCredit.sessionXp + result.xpAwarded,
            pendingSeconds: totalPendingSeconds(),
            lastAwardXp: result.xpAwarded > 0 ? result.xpAwarded : previousCredit.lastAwardXp,
            lastAwardAt: result.xpAwarded > 0 ? Date.now() : previousCredit.lastAwardAt,
          }));

          if (result.xpAwarded > 0) {
            notifyVideoCredited({
              seconds: result.creditedSeconds,
              xp: result.xpAwarded,
              totalMinutes: result.totalMinutes,
            });
            void refreshProfileRef.current?.();
            notifyProgressChanged();
          }

          // The batch key is single-use: once the server has seen it, every
          // later send returns "duplicate". Seconds that were still pending (or
          // arrive while this request is in flight) must use a fresh key so the
          // next minutes can actually be paid.
          const remaining = pendingVideoRef.current.get(id);
          if (remaining) remaining.key = newEventKey();
        } catch {
          // Keep the uncredited seconds and their key so the next flush retries
          // them exactly once. A short back-off stops hammering a rejecting
          // server while a real network error merely waits for the next tick.
          const existing = pendingVideoRef.current.get(id);
          if (existing) {
            existing.seconds = Math.min(MAX_PENDING_PER_VIDEO, existing.seconds + seconds);
          } else {
            pendingVideoRef.current.set(id, {
              ...entry,
              seconds: Math.min(MAX_PENDING_PER_VIDEO, seconds),
            });
          }
          blockedUntilRef.current = Date.now() + VIDEO_FLUSH_INTERVAL_MS;
        }
      };

      const next = previous.catch(() => undefined).then(run);
      saveVideoChainRef.current.set(id, next);
      const cleanup = () => {
        if (saveVideoChainRef.current.get(id) === next) saveVideoChainRef.current.delete(id);
      };
      next.then(cleanup, cleanup);
      return next;
    };

    // Flush one video at a time: the server serializes state per user, so
    // parallel batches for different videos would make the second one look like
    // an impossible burst. A chain keeps every retry honest.
    let chain = Promise.resolve();
    for (const id of ids) chain = chain.then(() => flushOne(id));
    return chain.then(() => undefined);
  }, [totalPendingSeconds, user]);

  flushVideoRef.current = flushVideoWatch;

  // Load the server total so the header is correct after a reload.
  useEffect(() => {
    if (!user) return undefined;
    let cancelled = false;
    void fetchMyVideoWatch(80)
      .then((summary) => {
        if (cancelled) return;
        setCredit((previous) => ({ ...previous, totalMinutes: summary.totalMinutes }));
      })
      .catch(() => {
        // The counter is cosmetic; playback must never depend on it.
      });
    return () => { cancelled = true; };
  }, [user]);

  // Retry any seconds left uncredited by a previous failure, even while the
  // player is paused or the user is browsing another page.
  useEffect(() => {
    if (!user) return undefined;
    const retry = () => { void flushVideoRef.current(); };
    retry();
    const interval = window.setInterval(retry, 30_000);
    return () => window.clearInterval(interval);
  }, [user]);

  // Reuse a single YouTube iframe for the whole session. Swapping videos via
  // `loadVideoById` avoids destroying and re-bootstrapping the YouTube iframe
  // on every reel swipe (~200-400ms instead of 2-4s).
  useEffect(() => {
    const mount = mountRef.current;
    if (!mount || !currentVideo) return;

    const targetId = currentVideo.id;
    pendingVideoIdRef.current = targetId;
    setError(null);
    setIsPlaying(false);
    setIsBuffering(true);
    setCurrentTime(0);
    setDuration(0);
    if (reelStallTimerRef.current) window.clearTimeout(reelStallTimerRef.current);
    reelStallTimerRef.current = window.setTimeout(() => {
      setIsReady(true);
    }, 4_500);

    const existing = playerRef.current;
    if (existing && playerReadyRef.current) {
      setIsReady(true);
      try {
        existing.setVolume(Math.round(volumeRef.current * 100));
        existing.setPlaybackRate(playbackRateRef.current);
        if (volumeRef.current > 0) existing.unMute();
        else existing.mute();
      } catch {
        // ignore rate/volume sync errors before first frame
      }
      try {
        loadedVideoIdRef.current = targetId;
        existing.loadVideoById(targetId);
        if (volumeRef.current > 0) existing.unMute();
        else existing.mute();
        existing.playVideo();
        if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
        let existingStartAttempts = 0;
        reelStartRetryRef.current = window.setInterval(() => {
          existingStartAttempts += 1;
          try {
            if (existing.getPlayerState() === PLAYER_STATE.PLAYING) {
              if (volumeRef.current > 0) existing.unMute();
              else existing.mute();
              setIsPlaying(true);
              setIsBuffering(false);
              if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
              reelStartRetryRef.current = null;
              return;
            }
            if (volumeRef.current > 0) existing.unMute();
            else existing.mute();
            existing.playVideo();
          } catch {
            // Ignore until the existing iframe is ready.
          }
          if (existingStartAttempts >= 8) {
            if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
            reelStartRetryRef.current = null;
          }
        }, 750);
        return;
      } catch {
        // Fall through to recreating the player if the iframe was detached.
        try { existing.destroy(); } catch { /* ignore */ }
        playerRef.current = null;
        playerReadyRef.current = false;
      }
    }

    if (creatingPlayerRef.current) return;

    let cancelled = false;
    creatingPlayerRef.current = true;
    setIsReady(false);

    const create = async () => {
      try {
        const YT = await loadYouTubeApi();
        if (cancelled || !mountRef.current || !pendingVideoIdRef.current) {
          creatingPlayerRef.current = false;
          return;
        }

        const initialVideoId = pendingVideoIdRef.current;
        loadedVideoIdRef.current = initialVideoId;
        const host = mountRef.current;
        host.innerHTML = '';
        const target = document.createElement('div');
        target.style.width = '100%';
        target.style.height = '100%';
        host.appendChild(target);

        playerRef.current = new YT.Player(target, {
          videoId: initialVideoId,
          playerVars: {
            autoplay: 1,
            controls: 0,
            rel: 0,
            playsinline: 1,
            mute: volumeRef.current > 0 ? 0 : 1,
            modestbranding: 1,
            disablekb: 1,
            fs: 0,
            iv_load_policy: 3,
            cc_load_policy: 0,
            hl: 'ar',
            enablejsapi: 1,
            origin: window.location.origin,
          },
          events: {
            onReady: (event) => {
              creatingPlayerRef.current = false;
              if (cancelled) return;
              playerRef.current = event.target;
              playerReadyRef.current = true;
              setIsReady(true);
              if (reelStallTimerRef.current) {
                window.clearTimeout(reelStallTimerRef.current);
                reelStallTimerRef.current = null;
              }
              if (reelStartRetryRef.current) {
                window.clearInterval(reelStartRetryRef.current);
                reelStartRetryRef.current = null;
              }
              try {
                event.target.setVolume(Math.round(volumeRef.current * 100));
                event.target.setPlaybackRate(playbackRateRef.current);
                if (volumeRef.current > 0) event.target.unMute();
                else event.target.mute();
              } catch {
                // Some WebViews reject rate changes before the first frame.
              }
              const latestId = pendingVideoIdRef.current;
              try {
                if (latestId && latestId !== loadedVideoIdRef.current) {
                  loadedVideoIdRef.current = latestId;
                  event.target.loadVideoById(latestId);
                } else if (latestId) {
                  event.target.playVideo();
                }
                if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
                let startAttempts = 0;
                reelStartRetryRef.current = window.setInterval(() => {
                  startAttempts += 1;
                  try {
                    if (event.target.getPlayerState() === PLAYER_STATE.PLAYING) {
                      if (volumeRef.current > 0) event.target.unMute();
                      else event.target.mute();
                          setIsPlaying(true);
                          setIsBuffering(false);
                      if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
                      reelStartRetryRef.current = null;
                      return;
                    }
                    if (volumeRef.current > 0) event.target.unMute();
                    else event.target.mute();
                    event.target.playVideo();
                  } catch {
                    // Ignore until the iframe is ready.
                  }
                  if (startAttempts >= 8) {
                    if (reelStartRetryRef.current) window.clearInterval(reelStartRetryRef.current);
                    reelStartRetryRef.current = null;
                  }
                }, 750);
              } catch {
                // Autoplay can be blocked; the player still shows a play button.
              }
            },
            onStateChange: (event) => {
              if (cancelled || !currentVideoRef.current) return;
              switch (event.data) {
                case PLAYER_STATE.PLAYING:
                  setIsPlaying(true);
                  setIsBuffering(false);
                  try {
                    if (volumeRef.current > 0) event.target.unMute();
                    else event.target.mute();
                  } catch {
                    // ignore mute changes
                  }
                  if (reelStallTimerRef.current) {
                    window.clearTimeout(reelStallTimerRef.current);
                    reelStallTimerRef.current = null;
                  }
                  announceVideoStarted();
                  break;
                case PLAYER_STATE.PAUSED:
                  setIsPlaying(false);
                  setIsBuffering(false);
                  break;
                case PLAYER_STATE.BUFFERING:
                  setIsBuffering(true);
                  break;
                case PLAYER_STATE.CUED:
                  setIsBuffering(false);
                  setIsPlaying(false);
                  break;
                case PLAYER_STATE.ENDED:
                  setIsPlaying(false);
                  setIsBuffering(false);
                  endedRef.current();
                  break;
                default:
                  break;
              }
            },
            onError: (event) => {
              creatingPlayerRef.current = false;
              if (!cancelled && currentVideoRef.current) {
                const code = event.data;
                const unavailable =
                  code === 100 ||
                  code === 101 ||
                  code === 150 ||
                  code === 153;
                const message =
                  code === 153
                    ? 'الموقع غير مفعل للعرض المضمّن لهذا الفيديو.'
                    : unavailable
                      ? 'الفيديو غير متاح للتشغيل من هذا الجهاز.'
                      : 'تعذّر تشغيل هذا الفيديو الآن.';
                setError(`${message} جارٍ الانتقال للمقطع التالي…`);
                setIsBuffering(false);
                setIsPlaying(false);
                if (unavailable) {
                  window.setTimeout(() => {
                    if (!cancelled) advanceRef.current(1);
                  }, 900);
                }
              }
            },
          },
        });
      } catch {
        creatingPlayerRef.current = false;
        if (!cancelled) {
          setError('تعذّر تحميل مشغّل يوتيوب. تأكد من اتصال الإنترنت وحاول مرة أخرى.');
          setIsBuffering(false);
          setIsPlaying(false);
        }
      }
    };

    void create();

    return () => {
      // Only mark cancelled if creating hadn't attached yet; once ready, the
      // persistent player stays alive across video changes.
      if (!playerReadyRef.current) {
        cancelled = true;
        creatingPlayerRef.current = false;
      }
      if (reelStallTimerRef.current) {
        window.clearTimeout(reelStallTimerRef.current);
        reelStallTimerRef.current = null;
      }
    };
  }, [currentVideo]);

  useEffect(() => () => {
    try {
      playerRef.current?.destroy();
    } catch {
      // ignore
    }
    playerRef.current = null;
    playerReadyRef.current = false;
  }, []);

  // A smooth local clock for the progress bar. YouTube does not emit a
  // per-second event, so sample the player while it is active.
  useEffect(() => {
    if (!currentVideo || (!isPlaying && !isBuffering)) return undefined;
    const interval = window.setInterval(() => {
      const player = playerRef.current;
      if (!player) return;
      try {
        const position = player.getCurrentTime();
        const total = player.getDuration();
        if (Number.isFinite(position) && Math.floor(position) !== Math.floor(currentTimeRef.current)) {
          currentTimeRef.current = position;
          setCurrentTime(position);
        }
        if (Number.isFinite(total) && total > 0 && Math.floor(total) !== Math.floor(durationRef.current)) {
          durationRef.current = total;
          setDuration(total);
        }
      } catch {
        // Player was replaced between ticks.
      }
    }, 500);
    return () => window.clearInterval(interval);
  }, [currentVideo, isPlaying, isBuffering]);

  // Measure what the video clock actually advanced. Fractional seconds stay in
  // the pending batch, and a jump (seek, resume, buffer catch-up) is ignored.
  useEffect(() => {
    if (!user || !currentVideo || !isPlaying) {
      lastSampleRef.current = null;
      return undefined;
    }

    const videoId = currentVideo.id;
    lastSampleRef.current = { at: performance.now(), position: currentTimeRef.current };

    const interval = window.setInterval(() => {
      const player = playerRef.current;
      if (!player) return;
      let position: number;
      try {
        position = player.getCurrentTime();
      } catch {
        return;
      }
      if (!Number.isFinite(position)) return;

      const nowAt = performance.now();
      const previous = lastSampleRef.current;
      lastSampleRef.current = { at: nowAt, position };
      if (!previous) return;

      const wall = Math.max(0, (nowAt - previous.at) / 1000);
      const advanced = position - previous.position;
      const rate = Math.max(0.25, playbackRateRef.current || 1);
      const plausible = advanced > 0 && advanced <= Math.max(1.5, wall * rate + 0.75);
      if (!plausible) return;

      const entry = pendingVideoRef.current.get(videoId) || {
        seconds: 0,
        title: currentVideoRef.current?.title || '',
        slug: currentVideoRef.current?.channelSlug || '',
        duration: durationRef.current,
        key: newEventKey(),
      };
      entry.seconds = Math.min(MAX_PENDING_PER_VIDEO, entry.seconds + advanced);
      entry.title = currentVideoRef.current?.title || entry.title;
      entry.slug = currentVideoRef.current?.channelSlug || entry.slug;
      entry.duration = durationRef.current || entry.duration;
      pendingVideoRef.current.set(videoId, entry);

      const pendingSeconds = totalPendingSeconds();
      setCredit((previousCredit) => (
        previousCredit.pendingSeconds === pendingSeconds
          ? previousCredit
          : { ...previousCredit, pendingSeconds }
      ));
    }, 1000);

    return () => {
      window.clearInterval(interval);
      lastSampleRef.current = null;
    };
  }, [user, currentVideo, isPlaying, totalPendingSeconds]);

  // Flush the outgoing video before its metadata disappears, and flush the
  // current one at a steady cadence while it plays.
  const previousVideoIdRef = useRef<string | null>(null);
  useEffect(() => {
    const previousId = previousVideoIdRef.current;
    if (previousId && previousId !== currentVideo?.id) {
      void flushVideoRef.current(previousId);
    }
    previousVideoIdRef.current = currentVideo?.id ?? null;
    lastSampleRef.current = null;
  }, [currentVideo]);

  useEffect(() => {
    if (!user || !currentVideo || !isPlaying) return undefined;
    const interval = window.setInterval(() => {
      void flushVideoRef.current(currentVideo.id);
    }, VIDEO_FLUSH_INTERVAL_MS);
    return () => window.clearInterval(interval);
  }, [user, currentVideo, isPlaying]);

  useEffect(() => {
    if (isPlaying || !currentVideo) return;
    void flushVideoRef.current(currentVideo.id);
  }, [isPlaying, currentVideo]);

  // A hidden tab is the last reliable moment to send measured seconds.
  useEffect(() => {
    const onVisibilityChange = () => {
      if (document.visibilityState === 'hidden') {
        void flushVideoRef.current(currentVideoRef.current?.id);
      }
    };
    document.addEventListener('visibilitychange', onVisibilityChange);
    return () => document.removeEventListener('visibilitychange', onVisibilityChange);
  }, []);

  useEffect(() => () => {
    void flushVideoRef.current();
  }, []);

  // Audio always wins: an episode starting removes the video instead of
  // leaving two overlapping players fighting for the speakers.
  useEffect(() => {
    const onAudioStarted = () => {
      void flushVideoRef.current(currentVideoRef.current?.id);
      try {
        playerRef.current?.pauseVideo();
      } catch {
        // ignore
      }
      setCurrentVideo(null);
      setQueue([]);
      setQueueIndex(0);
      setIsPlaying(false);
      setIsBuffering(false);
      setImmersive(false);
    };
    window.addEventListener(AUDIO_STARTED_EVENT, onAudioStarted);
    return () => window.removeEventListener(AUDIO_STARTED_EVENT, onAudioStarted);
  }, []);

  // "Audio only" collapses the stage and returns to the docked bar.
  useEffect(() => {
    if (mode === 'audio') setImmersive(false);
  }, [mode]);

  const advance = useCallback((direction: 1 | -1) => {
    const list = queueRef.current;
    if (list.length === 0) return;
    const nextIndex = queueIndexRef.current + direction;
    if (nextIndex < 0 || nextIndex >= list.length) return;
    queueIndexRef.current = nextIndex;
    setQueueIndex(nextIndex);
    setCurrentVideo(list[nextIndex]);
    announceVideoStarted();
  }, []);

  advanceRef.current = advance;
  endedRef.current = () => {
    if (autoAdvanceRef.current && queueIndexRef.current < queueRef.current.length - 1) {
      advanceRef.current(1);
    } else {
      setIsPlaying(false);
      setIsBuffering(false);
    }
  };

  const playVideo = useCallback((video: PlayableVideo, nextQueue?: PlayableVideo[]) => {
    const list = nextQueue && nextQueue.length > 0 ? nextQueue : [video];
    const index = Math.max(0, list.findIndex((item) => item.id === video.id));
    queueRef.current = list;
    queueIndexRef.current = index;
    setQueue(list);
    setQueueIndex(index);
    setModeState('video');
    announceVideoStarted();
    setCurrentVideo((previous) => {
      if (previous?.id === video.id) {
        setError(null);
        try {
          if (playerReadyRef.current && playerRef.current) {
            playerRef.current.loadVideoById(video.id);
            if (volumeRef.current > 0) playerRef.current.unMute();
            else playerRef.current.mute();
            playerRef.current.playVideo();
          } else {
            playerRef.current?.playVideo();
          }
        } catch {
          // The player may still be loading; onReady will start it.
        }
        return previous;
      }
      return video;
    });
  }, []);

  const togglePlay = useCallback(() => {
    const player = playerRef.current;
    if (!player) return;
    try {
      if (isPlayingRef.current) {
        player.pauseVideo();
        return;
      }
      if (volumeRef.current > 0 && player.isMuted()) player.unMute();
      else if (volumeRef.current === 0) player.mute();
      if (durationRef.current > 0 && currentTimeRef.current >= durationRef.current - 0.5) {
        player.seekTo(0, true);
      }
      player.playVideo();
      announceVideoStarted();
    } catch {
      setError('تعذّر التحكم في الفيديو. اضغط لإعادة المحاولة.');
    }
  }, []);

  const seek = useCallback((time: number) => {
    const player = playerRef.current;
    const total = durationRef.current;
    const next = Math.max(0, total > 0 ? Math.min(total, time) : time);
    try {
      player?.seekTo(next, true);
    } catch {
      // ignore
    }
    // A seek is not watch time: restart the sample baseline at the new spot.
    lastSampleRef.current = { at: performance.now(), position: next };
    currentTimeRef.current = next;
    setCurrentTime(next);
  }, []);

  const skip = useCallback((seconds: number) => {
    seek(currentTimeRef.current + seconds);
  }, [seek]);

  const setVolume = useCallback((next: number) => {
    const clamped = Math.max(0, Math.min(1, next));
    volumeRef.current = clamped;
    setVolumeState(clamped);
    try {
      playerRef.current?.setVolume(Math.round(clamped * 100));
      if (clamped === 0) playerRef.current?.mute();
      else playerRef.current?.unMute();
    } catch {
      // ignore
    }
  }, []);

  const setPlaybackRate = useCallback((rate: number) => {
    playbackRateRef.current = rate;
    setPlaybackRateState(rate);
    try {
      playerRef.current?.setPlaybackRate(rate);
    } catch {
      // The player may not be ready yet; onReady applies the stored rate.
    }
  }, []);

  const setMode = useCallback((next: VideoMode) => {
    setModeState(next);
    if (next === 'audio') setImmersive(false);
  }, []);

  const resetStagePan = useCallback(() => {
    stagePanRef.current = 0;
    stageRef.current?.style.setProperty('--stage-pan', '0px');
  }, []);

  const setStageFit = useCallback((next: StageFit) => {
    setStageFitState(next);
    try {
      localStorage.setItem(STAGE_FIT_KEY, next);
    } catch {
      // Private mode: the choice simply does not persist.
    }
    resetStagePan();
  }, [resetStagePan]);

  const toggleStageFit = useCallback(() => {
    const isPortrait = typeof window !== 'undefined' && window.innerHeight > window.innerWidth;
    setStageFitState((previous) => {
      const next: StageFit =
        immersiveRef.current && isPortrait
          ? previous === 'fill'
            ? 'balanced'
            : previous === 'balanced'
              ? 'contain'
              : 'fill'
          : previous === 'fill'
            ? 'contain'
            : 'fill';
      try {
        localStorage.setItem(STAGE_FIT_KEY, next);
      } catch {
        // Private mode: the choice simply does not persist.
      }
      return next;
    });
    resetStagePan();
  }, [resetStagePan]);

  const toggleAutoAdvance = useCallback(() => {
    setAutoAdvanceState((previous) => {
      const next = !previous;
      try {
        localStorage.setItem(AUTO_ADVANCE_KEY, String(next));
      } catch {
        // Ignore storage errors.
      }
      return next;
    });
  }, []);

  // Cropped stages (`fill` and portrait `balanced`) can be dragged sideways so
  // the presenter stays centered. Offsets are clamped to the hidden width.
  const panStage = useCallback((deltaX: number) => {
    const element = stageRef.current;
    if (!element || !Number.isFinite(deltaX)) return;
    let limit = 0;
    if (stageFitRef.current === 'fill') {
      const stageWidth = element.getBoundingClientRect().width;
      limit = Math.max(0, (stageWidth - window.innerWidth) / 2);
    } else if (stageFitRef.current === 'balanced' && mountRef.current) {
      const outerWidth = element.getBoundingClientRect().width;
      const innerWidth = mountRef.current.getBoundingClientRect().width;
      limit = Math.max(0, (innerWidth - outerWidth) / 2);
    }
    const next = Math.max(-limit, Math.min(limit, stagePanRef.current + deltaX));
    stagePanRef.current = next;
    element.style.setProperty('--stage-pan', `${Math.round(next)}px`);
  }, []);

  // A new video starts centred again.
  useLayoutEffect(() => {
    resetStagePan();
  }, [currentVideo?.id, resetStagePan]);

  const playNext = useCallback(() => advance(1), [advance]);
  const playPrev = useCallback(() => advance(-1), [advance]);

  const stop = useCallback(() => {
    void flushVideoRef.current(currentVideoRef.current?.id);
    pendingVideoIdRef.current = null;
    try {
      playerRef.current?.stopVideo();
    } catch {
      // ignore
    }
    setCurrentVideo(null);
    setQueue([]);
    setQueueIndex(0);
    setIsPlaying(false);
    setIsBuffering(false);
    setIsReady(playerReadyRef.current);
    setCurrentTime(0);
    setDuration(0);
    setError(null);
    setImmersive(false);
    resetStagePan();
  }, [resetStagePan]);

  // Opening the feed is an explicit request to watch, so it also leaves the
  // docked audio bar. "Audio only" inside the feed still wins and sends the
  // visitor back to the app shell (handled by the feed page).
  const startFeed = useCallback(() => {
    setModeState('video');
    setImmersive(true);
  }, []);
  const endFeed = useCallback(() => setImmersive(false), []);

  const value = useMemo<VideoPlayerContextValue>(() => ({
    currentVideo,
    queue,
    queueIndex,
    mode,
    isPlaying,
    isBuffering,
    isReady,
    volume,
    playbackRate,
    error,
    immersive,
    stageFit,
    autoAdvance,
    playVideo,
    togglePlay,
    seek,
    skip,
    playNext,
    playPrev,
    setVolume,
    setPlaybackRate,
    setMode,
    setStageFit,
    toggleStageFit,
    toggleAutoAdvance,
    panStage,
    stop,
    startFeed,
    endFeed,
  }), [
    currentVideo,
    queue,
    queueIndex,
    mode,
    isPlaying,
    isBuffering,
    isReady,
    volume,
    playbackRate,
    error,
    immersive,
    stageFit,
    autoAdvance,
    playVideo,
    togglePlay,
    seek,
    skip,
    playNext,
    playPrev,
    setVolume,
    setPlaybackRate,
    setMode,
    setStageFit,
    toggleStageFit,
    toggleAutoAdvance,
    panStage,
    stop,
    startFeed,
    endFeed,
  ]);

  const progressValue = useMemo<VideoProgressState>(() => ({
    currentTime,
    duration,
    credit,
  }), [currentTime, duration, credit]);

  const stageVisible = !!currentVideo && mode === 'video';

  return (
    <VideoPlayerContext.Provider value={value}>
      <VideoProgressContext.Provider value={progressValue}>
        {children}
      {/*
        The YouTube iframe stays mounted for the whole session. In video mode it
        fills the screen; in audio mode it is reduced to a 1px transparent box so
        the sound keeps playing while the compact audio bar is shown. In the
        immersive feed the same iframe becomes a 16:9 stage over a blurred
        thumbnail, and the feed page draws its own controls above it.
      */}
      <div
        aria-hidden={!stageVisible}
        className={
          stageVisible
            ? `fixed inset-0 z-[80] overflow-hidden ${immersive ? '' : 'bg-black'}`
            : 'pointer-events-none fixed left-0 top-0 z-0 h-px w-px overflow-hidden opacity-0'
        }
      >
        {stageVisible && immersive && currentVideo && (
          <div aria-hidden="true" className="absolute inset-0">
            <div
              className="absolute inset-0 scale-110 bg-cover bg-center opacity-40 blur-2xl saturate-150 transform-gpu will-change-transform transition-[background-image] duration-200"
              style={{ backgroundImage: `url("${thumbnailFor(currentVideo.id)}")` }}
            />
            <div className="absolute inset-0 bg-gradient-to-b from-neutral-950/70 via-neutral-950/40 to-neutral-950" />
            <div className="pointer-events-none absolute -right-24 top-10 h-64 w-64 rounded-full bg-primary-500/20 blur-2xl" />
            <div className="pointer-events-none absolute -left-24 bottom-24 h-64 w-64 rounded-full bg-accent-500/15 blur-2xl" />
          </div>
        )}
        <div
          ref={stageRef}
          className={
            stageVisible
              ? immersive
                ? stageFit === 'fill'
                  ? 'absolute left-1/2 top-0 overflow-hidden bg-black will-change-transform'
                  : 'absolute left-1/2 overflow-hidden rounded-2xl bg-black shadow-[0_25px_90px_-25px_rgba(0,0,0,0.95)] ring-1 ring-white/10 transition-[width,height] duration-200 will-change-transform'
                : stageFit === 'fill'
                  ? 'absolute left-1/2 top-0 overflow-hidden bg-black'
                  : 'absolute inset-0'
              : 'absolute inset-0'
          }
          style={
            stageVisible && stageFit === 'fill'
              ? {
                  top: 0,
                  width: 'var(--sada-fill-w, 100vw)',
                  height: 'var(--sada-vh, 100vh)',
                  transform: 'translate3d(calc(-50% + var(--stage-pan, 0px)), var(--reels-swipe-y, 0px), 0)',
                }
              : immersive && stageVisible
                ? {
                    top: 'var(--reels-stage-center, 42%)',
                    width: 'var(--reels-stage-w, 92vw)',
                    height: 'var(--reels-stage-h, calc(var(--reels-stage-w, 92vw) * 9 / 16))',
                    transform: 'translate3d(-50%, calc(-50% + var(--reels-swipe-y, 0px)), 0)',
                  }
                : undefined
          }
        >
          <div
            className={
              stageVisible && immersive && stageFit === 'balanced'
                ? 'absolute left-1/2 top-0 h-full overflow-hidden'
                : 'relative h-full w-full'
            }
            style={
              stageVisible && immersive && stageFit === 'balanced'
                ? {
                    width: 'max(100%, calc(var(--reels-stage-h, 54vh) * 16 / 9))',
                    transform: 'translateX(calc(-50% + var(--stage-pan, 0px)))',
                  }
                : undefined
            }
          >
            <div ref={mountRef} className="h-full w-full" />
            {stageVisible && currentVideo && (!isPlaying || isBuffering) && !error && (
              <img
                src={thumbnailFor(currentVideo.id)}
                alt=""
                referrerPolicy="no-referrer"
                className="pointer-events-none absolute inset-0 h-full w-full object-cover transition-opacity duration-150"
              />
            )}
          </div>
        </div>
      </div>
      </VideoProgressContext.Provider>
    </VideoPlayerContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useVideoPlayer() {
  const ctx = useContext(VideoPlayerContext);
  if (!ctx) throw new Error('useVideoPlayer must be used within VideoPlayerProvider');
  return ctx;
}

// eslint-disable-next-line react-refresh/only-export-components
export function useVideoProgress() {
  const ctx = useContext(VideoProgressContext);
  if (!ctx) throw new Error('useVideoProgress must be used within VideoPlayerProvider');
  return ctx;
}
