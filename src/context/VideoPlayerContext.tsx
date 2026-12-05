import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import { loadYouTubeApi, type YouTubePlayer } from '@/lib/youtubeApi';
import { announceVideoStarted, AUDIO_STARTED_EVENT } from '@/lib/mediaEvents';

/** A verified public YouTube video that can be watched or listened to in Sada. */
export interface PlayableVideo {
  id: string;
  title: string;
  channelName: string;
  channelSlug: string;
  channelUrl: string;
}

export type VideoMode = 'video' | 'audio';

interface VideoPlayerState {
  currentVideo: PlayableVideo | null;
  queue: PlayableVideo[];
  queueIndex: number;
  mode: VideoMode;
  isPlaying: boolean;
  isBuffering: boolean;
  isReady: boolean;
  currentTime: number;
  duration: number;
  volume: number;
  playbackRate: number;
  error: string | null;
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
  stop: () => void;
}

const VideoPlayerContext = createContext<VideoPlayerContextValue | undefined>(undefined);

const PLAYER_STATE = {
  ENDED: 0,
  PLAYING: 1,
  PAUSED: 2,
  BUFFERING: 3,
  CUED: 5,
} as const;

export function VideoPlayerProvider({ children }: { children: ReactNode }) {
  const mountRef = useRef<HTMLDivElement | null>(null);
  const playerRef = useRef<YouTubePlayer | null>(null);

  const [currentVideo, setCurrentVideo] = useState<PlayableVideo | null>(null);
  const [queue, setQueue] = useState<PlayableVideo[]>([]);
  const [queueIndex, setQueueIndex] = useState(0);
  const [mode, setMode] = useState<VideoMode>('video');
  const [isPlaying, setIsPlaying] = useState(false);
  const [isBuffering, setIsBuffering] = useState(false);
  const [isReady, setIsReady] = useState(false);
  const [currentTime, setCurrentTime] = useState(0);
  const [duration, setDuration] = useState(0);
  const [volume, setVolumeState] = useState(1);
  const [playbackRate, setPlaybackRateState] = useState(1);
  const [error, setError] = useState<string | null>(null);

  // The YouTube iframe callbacks are created once per video. Refs keep them
  // connected to the newest queue/state without rebuilding the player.
  const queueRef = useRef<PlayableVideo[]>([]);
  const queueIndexRef = useRef(0);
  const isPlayingRef = useRef(false);
  const currentTimeRef = useRef(0);
  const durationRef = useRef(0);
  const volumeRef = useRef(1);
  const playbackRateRef = useRef(1);
  const advanceRef = useRef<(direction: 1 | -1) => void>(() => undefined);
  const endedRef = useRef<() => void>(() => undefined);

  useEffect(() => { queueRef.current = queue; }, [queue]);
  useEffect(() => { queueIndexRef.current = queueIndex; }, [queueIndex]);
  useEffect(() => { isPlayingRef.current = isPlaying; }, [isPlaying]);
  useEffect(() => { currentTimeRef.current = currentTime; }, [currentTime]);
  useEffect(() => { durationRef.current = duration; }, [duration]);
  useEffect(() => { volumeRef.current = volume; }, [volume]);
  useEffect(() => { playbackRateRef.current = playbackRate; }, [playbackRate]);

  // Recreate the player whenever the selected video changes. The mount node is
  // owned by React; YouTube replaces its *child* so React never loses the ref.
  useEffect(() => {
    const mount = mountRef.current;
    if (!mount || !currentVideo) return;

    let cancelled = false;
    setError(null);
    setIsReady(false);
    setIsPlaying(false);
    setIsBuffering(true);
    setCurrentTime(0);
    setDuration(0);

    const create = async () => {
      try {
        const YT = await loadYouTubeApi();
        if (cancelled || !mountRef.current || !currentVideo) return;

        const host = mountRef.current;
        host.innerHTML = '';
        const target = document.createElement('div');
        target.style.width = '100%';
        target.style.height = '100%';
        host.appendChild(target);

        playerRef.current = new YT.Player(target, {
          videoId: currentVideo.id,
          playerVars: {
            autoplay: 1,
            controls: 0,
            rel: 0,
            playsinline: 1,
            modestbranding: 1,
            disablekb: 1,
            fs: 0,
            iv_load_policy: 3,
          },
          events: {
            onReady: (event) => {
              if (cancelled) return;
              playerRef.current = event.target;
              setIsReady(true);
              try {
                event.target.setVolume(Math.round(volumeRef.current * 100));
                event.target.setPlaybackRate(playbackRateRef.current);
              } catch {
                // Some WebViews reject rate changes before the first frame.
              }
              try {
                event.target.playVideo();
              } catch {
                // Autoplay can be blocked; the player still shows a play button.
              }
            },
            onStateChange: (event) => {
              if (cancelled) return;
              switch (event.data) {
                case PLAYER_STATE.PLAYING:
                  setIsPlaying(true);
                  setIsBuffering(false);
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
            onError: () => {
              if (!cancelled) {
                setError('تعذّر تشغيل هذا الفيديو الآن. جرّبه من يوتيوب مباشرة.');
                setIsBuffering(false);
                setIsPlaying(false);
              }
            },
          },
        });
      } catch {
        if (!cancelled) {
          setError('تعذّر تحميل مشغّل يوتيوب. تأكد من اتصال الإنترنت وحاول مرة أخرى.');
          setIsBuffering(false);
          setIsPlaying(false);
        }
      }
    };

    void create();

    return () => {
      cancelled = true;
      try {
        playerRef.current?.destroy();
      } catch {
        // The iframe may already be detached.
      }
      playerRef.current = null;
    };
  }, [currentVideo]);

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
        if (Number.isFinite(position)) {
          currentTimeRef.current = position;
          setCurrentTime(position);
        }
        if (Number.isFinite(total) && total > 0) {
          durationRef.current = total;
          setDuration(total);
        }
      } catch {
        // Player was replaced between ticks.
      }
    }, 500);
    return () => window.clearInterval(interval);
  }, [currentVideo, isPlaying, isBuffering]);

  // Audio always wins: an episode starting removes the video instead of
  // leaving two overlapping players fighting for the speakers.
  useEffect(() => {
    const onAudioStarted = () => {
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
    };
    window.addEventListener(AUDIO_STARTED_EVENT, onAudioStarted);
    return () => window.removeEventListener(AUDIO_STARTED_EVENT, onAudioStarted);
  }, []);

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
    if (queueIndexRef.current < queueRef.current.length - 1) advanceRef.current(1);
    else {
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
    setMode('video');
    announceVideoStarted();
    setCurrentVideo((previous) => {
      if (previous?.id === video.id) {
        try {
          playerRef.current?.playVideo();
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
      if (durationRef.current > 0 && currentTimeRef.current >= durationRef.current - 0.5) {
        player.seekTo(0, true);
      }
      player.playVideo();
      announceVideoStarted();
    } catch {
      setError('تعذّر التحكم في الفيديو. جرّبه من يوتيوب مباشرة.');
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

  const playNext = useCallback(() => advance(1), [advance]);
  const playPrev = useCallback(() => advance(-1), [advance]);

  const stop = useCallback(() => {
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
    setIsReady(false);
    setCurrentTime(0);
    setDuration(0);
    setError(null);
  }, []);

  const value = useMemo<VideoPlayerContextValue>(() => ({
    currentVideo,
    queue,
    queueIndex,
    mode,
    isPlaying,
    isBuffering,
    isReady,
    currentTime,
    duration,
    volume,
    playbackRate,
    error,
    playVideo,
    togglePlay,
    seek,
    skip,
    playNext,
    playPrev,
    setVolume,
    setPlaybackRate,
    setMode,
    stop,
  }), [
    currentVideo,
    queue,
    queueIndex,
    mode,
    isPlaying,
    isBuffering,
    isReady,
    currentTime,
    duration,
    volume,
    playbackRate,
    error,
    playVideo,
    togglePlay,
    seek,
    skip,
    playNext,
    playPrev,
    setVolume,
    setPlaybackRate,
    stop,
  ]);

  return (
    <VideoPlayerContext.Provider value={value}>
      {children}
      {/*
        The YouTube iframe stays mounted for the whole session. In video mode it
        fills the screen; in audio mode it is reduced to a 1px transparent box so
        the sound keeps playing while the compact audio bar is shown.
      */}
      <div
        ref={mountRef}
        aria-hidden={!currentVideo || mode !== 'video'}
        className={
          currentVideo && mode === 'video'
            ? 'fixed inset-0 z-[80] bg-black'
            : 'pointer-events-none fixed left-0 top-0 z-0 h-px w-px overflow-hidden opacity-0'
        }
      />
    </VideoPlayerContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useVideoPlayer() {
  const ctx = useContext(VideoPlayerContext);
  if (!ctx) throw new Error('useVideoPlayer must be used within VideoPlayerProvider');
  return ctx;
}
