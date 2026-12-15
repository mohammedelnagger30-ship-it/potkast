import { memo, useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  ArrowDown,
  ArrowUp,
  Bookmark,
  Clock3,
  Eye,
  EyeOff,
  Headphones,
  Info,
  ListVideo,
  Loader2,
  LogIn,
  Maximize2,
  Minimize2,
  Pause,
  Play,
  Plus,
  RectangleVertical,
  RefreshCw,
  RotateCcw,
  RotateCw,
  Share2,
  Shuffle,
  Sparkles,
  Volume2,
  VolumeX,
  X,
  Zap,
} from 'lucide-react';
import {
  useVideoPlayer,
  useVideoProgress,
  type PlayableVideo,
  type StageFit,
} from '@/context/VideoPlayerContext';
import { useAuth } from '@/context/AuthContext';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { formatTime } from '@/types/podcast';
import { loadReelsFeed, REEL_TOPICS, type ReelTopicId } from '@/lib/reelsFeed';
import { loadYouTubeApi } from '@/lib/youtubeApi';

type TopicFilter = 'all' | 'saved' | ReelTopicId;

const SAVED_REELS_KEY = 'sada:saved-reels:v1';
const SPEED_OPTIONS = [1, 1.25, 1.5, 2, 0.75] as const;

const thumbnailFor = (id: string) => `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;

// Reels are shared as a link back into Sada itself, never to an external
// video host: the feed is the product.
const shareBase =
  (import.meta.env.VITE_SITE_URL as string | undefined)?.replace(/\/$/, '') ||
  'https://potkast-iota.vercel.app';
const shareUrlFor = (id: string) => `${shareBase}/reels?v=${id}`;

function readSavedIds(): string[] {
  if (typeof localStorage === 'undefined') return [];
  try {
    const raw = localStorage.getItem(SAVED_REELS_KEY);
    if (!raw) return [];
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.filter((id): id is string => typeof id === 'string') : [];
  } catch {
    return [];
  }
}

function writeSavedIds(ids: string[]) {
  if (typeof localStorage === 'undefined') return;
  try {
    localStorage.setItem(SAVED_REELS_KEY, JSON.stringify(ids));
  } catch {
    // Private browsing or full storage: keep state in memory for this session.
  }
}

function shuffleKeepingFirst(items: PlayableVideo[], firstId?: string): PlayableVideo[] {
  const pool = [...items];
  for (let i = pool.length - 1; i > 0; i -= 1) {
    const j = Math.floor(Math.random() * (i + 1));
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  if (!firstId) return pool;
  const idx = pool.findIndex((item) => item.id === firstId);
  if (idx > 0) {
    const [active] = pool.splice(idx, 1);
    pool.unshift(active);
  }
  return pool;
}

function fitLabel(fit: StageFit): string {
  if (fit === 'balanced') return 'متوازن';
  if (fit === 'fill') return 'ملء';
  return 'إطار';
}

function fitIcon(fit: StageFit) {
  if (fit === 'balanced') return RectangleVertical;
  if (fit === 'fill') return Minimize2;
  return Maximize2;
}

/**
 * ريلز صدى — TikTok-style vertical experience on portrait phones and a centered
 * cinema theater across tablets, landscape phones, and desktop monitors.
 *
 * Playback stays inside VideoPlayerContext (one persistent YouTube iframe +
 * server-validated watch time); `--reels-swipe-y` drives 60fps vertical finger
 * tracking without re-rendering the player.
 */
export default function ReelsPage() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const {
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
    stageFit,
    autoAdvance,
    playVideo,
    togglePlay,
    playNext,
    playPrev,
    seek,
    skip,
    setMode,
    setVolume,
    setPlaybackRate,
    setStageFit,
    toggleStageFit,
    toggleAutoAdvance,
    panStage,
    stop,
    startFeed,
    endFeed,
  } = useVideoPlayer();

  usePageMetadata(
    'ريلز صدى',
    'فيديوهات مختارة من مقدمي صدى بتجربة تيك توك على الهاتف وتجربة سينمائية متجاوبة على كل الأجهزة.',
  );

  const [videos, setVideos] = useState<PlayableVideo[] | null>(null);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');
  const [reloadKey, setReloadKey] = useState(0);

  const [activeTopic, setActiveTopic] = useState<TopicFilter>('all');
  const [savedIds, setSavedIds] = useState<string[]>(readSavedIds);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [zenMode, setZenMode] = useState(false);
  const [shuffled, setShuffled] = useState(false);
  const [expandedTitle, setExpandedTitle] = useState(false);
  const [peekDir, setPeekDir] = useState<'next' | 'prev' | null>(null);

  const [shareNote, setShareNote] = useState('');
  const [seekBadge, setSeekBadge] = useState<{ id: number; label: string; side: 'left' | 'right' } | null>(null);
  const [showHint, setShowHint] = useState(true);
  const [isCompactLandscape, setIsCompactLandscape] = useState(false);
  const [isPortraitView, setIsPortraitView] = useState(
    () => typeof window !== 'undefined' && window.innerHeight > window.innerWidth,
  );
  const [isWideScreen, setIsWideScreen] = useState(
    () => typeof window !== 'undefined' && window.innerWidth >= 640,
  );

  const leaveForAudioRef = useRef(false);
  const drawerCloseRef = useRef<HTMLButtonElement | null>(null);
  const drawerTriggerRef = useRef<HTMLButtonElement | null>(null);
  const drawerRef = useRef<HTMLDivElement | null>(null);
  const pointerStartRef = useRef<{ x: number; y: number; at: number } | null>(null);
  const gestureModeRef = useRef<'none' | 'pan' | 'swipe'>('none');
  const lastPanXRef = useRef(0);
  const swipeYRef = useRef(0);
  const lastWheelAtRef = useRef(0);
  const lastTapRef = useRef<{ at: number; x: number } | null>(null);
  const singleTapTimerRef = useRef<number | null>(null);
  const shareNoteTimerRef = useRef<number | null>(null);
  const seekBadgeTimerRef = useRef<number | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const panelRef = useRef<HTMLDivElement | null>(null);
  const hasVideo = Boolean(currentVideo);

  const isTikTokMobile = isPortraitView && !isWideScreen;

  useEffect(() => {
    const connections = [
      ['preconnect', 'https://i.ytimg.com'],
      ['preconnect', 'https://www.youtube.com'],
      ['dns-prefetch', 'https://i.ytimg.com'],
      ['dns-prefetch', 'https://www.youtube.com'],
      ['dns-prefetch', 'https://googlevideo.com'],
    ] as const;
    const links: HTMLLinkElement[] = [];
    for (const [rel, href] of connections) {
      if (document.querySelector(`link[rel="${rel}"][href="${href}"]`)) continue;
      const link = document.createElement('link');
      link.rel = rel;
      link.href = href;
      if (rel === 'preconnect') link.crossOrigin = 'anonymous';
      document.head.appendChild(link);
      links.push(link);
    }
    return () => {
      for (const link of links) link.remove();
    };
  }, []);

  useEffect(() => {
    startFeed();
    void loadYouTubeApi().catch(() => undefined);
    let cancelled = false;
    setLoading(true);
    setLoadError('');

    void (async () => {
      try {
        const feed = await loadReelsFeed(true);
        if (cancelled) return;
        if (feed === null) return;
        if (feed.length === 0) {
          setLoadError('لا توجد فيديوهات متاحة الآن.');
          setLoading(false);
          return;
        }
        setVideos(feed);
        const requested = new URLSearchParams(window.location.search).get('v');
        const startIndex = requested ? feed.findIndex((item) => item.id === requested) : -1;
        playVideo(feed[startIndex > 0 ? startIndex : 0], feed);
        setLoading(false);
      } catch (reason) {
        if (cancelled) return;
        setLoadError(reason instanceof Error ? reason.message : 'تعذّر تحميل ريلز صدى.');
        setLoading(false);
      }
    })();

    return () => {
      cancelled = true;
      endFeed();
      if (!leaveForAudioRef.current) stop();
      leaveForAudioRef.current = false;
    };
    // Context actions are stable useCallbacks; load once per visit / retry.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [reloadKey]);

  useEffect(() => {
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = previous;
    };
  }, []);

  // Reset swipe translation and expanded title smoothly whenever active clip changes.
  useLayoutEffect(() => {
    swipeYRef.current = 0;
    document.documentElement.style.setProperty('--reels-swipe-y', '0px');
    setPeekDir(null);
    setExpandedTitle(false);
  }, [currentVideo?.id]);

  const savedSet = useMemo(() => new Set(savedIds), [savedIds]);

  const filteredVideos = useMemo(() => {
    if (!videos) return [];
    if (activeTopic === 'all') return videos;
    if (activeTopic === 'saved') return videos.filter((item) => savedSet.has(item.id));
    return videos.filter((item) => item.topic === activeTopic);
  }, [videos, activeTopic, savedSet]);

  const availableTopics = useMemo(() => {
    if (!videos) return REEL_TOPICS;
    const present = new Set(videos.map((v) => v.topic).filter(Boolean));
    return REEL_TOPICS.filter((topic) => present.has(topic.id));
  }, [videos]);

  // Publish exact stage geometry as CSS variables for all device profiles.
  useEffect(() => {
    if (!hasVideo) return undefined;
    const root = document.documentElement;
    let frame = 0;

    const apply = () => {
      frame = 0;
      const vv = window.visualViewport;
      const viewportW = Math.round(vv?.width ?? window.innerWidth);
      const viewportH = Math.round(vv?.height ?? window.innerHeight);
      const portrait = viewportH > viewportW;
      const wide = viewportW >= 640;
      const compactLand = !portrait && viewportH < 560;

      setIsPortraitView(portrait);
      setIsWideScreen(wide);
      setIsCompactLandscape(compactLand);

      if (stageFit === 'fill') {
        const values: Record<string, string> = {
          '--reels-stage-w': `${viewportW}px`,
          '--reels-stage-h': `${viewportH}px`,
          '--reels-stage-center': `${Math.round(viewportH / 2)}px`,
          '--reels-stage-bottom': `${viewportH}px`,
          '--reels-rail-left': wide ? '20px' : '10px',
          '--reels-arrows-right': '20px',
        };
        for (const key of Object.keys(values)) root.style.setProperty(key, values[key]);
        return;
      }

      const headerH = zenMode
        ? 14
        : (headerRef.current?.offsetHeight ?? (compactLand ? 52 : 96));
      const panelH = zenMode
        ? 18
        : (panelRef.current?.offsetHeight ?? (compactLand ? 112 : portrait && !wide ? 156 : 196));
      const gap = compactLand ? 8 : 14;
      const region = Math.max(110, viewportH - headerH - panelH - gap);

      const sideReserve = zenMode
        ? 24
        : viewportW >= 1024
          ? 184
          : wide
            ? 124
            : 16;

      let stageW: number;
      let stageH: number;

      if (stageFit === 'balanced' && portrait) {
        const maxPortraitW = Math.min(viewportW - sideReserve, 500);
        stageW = Math.max(240, maxPortraitW);
        stageH = Math.max(200, Math.min(region, Math.round(stageW * 1.24)));
      } else {
        const maxCinemaW = Math.min(viewportW - sideReserve, 1080);
        stageW = Math.max(220, Math.min(maxCinemaW, (region * 16) / 9));
        stageH = Math.round((stageW * 9) / 16);
      }

      const center = headerH + gap / 2 + region / 2;
      const sideEdge = (viewportW - stageW) / 2;
      const railLeft = wide ? Math.max(12, Math.round(sideEdge - 58)) : 10;
      const arrowsRight = viewportW >= 1024 ? Math.max(16, Math.round(sideEdge - 58)) : 20;
      const values: Record<string, string> = {
        '--reels-stage-w': `${Math.round(stageW)}px`,
        '--reels-stage-h': `${Math.round(stageH)}px`,
        '--reels-stage-center': `${Math.round(center)}px`,
        '--reels-stage-bottom': `${Math.round(center + stageH / 2)}px`,
        '--reels-rail-left': `${railLeft}px`,
        '--reels-arrows-right': `${arrowsRight}px`,
      };
      for (const key of Object.keys(values)) root.style.setProperty(key, values[key]);
    };

    const schedule = () => {
      if (frame) return;
      frame = requestAnimationFrame(apply);
    };

    apply();
    schedule();
    window.addEventListener('resize', schedule);
    window.addEventListener('orientationchange', schedule);
    window.visualViewport?.addEventListener('resize', schedule);
    let observer: ResizeObserver | null = null;
    if (typeof ResizeObserver !== 'undefined') {
      observer = new ResizeObserver(schedule);
      if (headerRef.current) observer.observe(headerRef.current);
      if (panelRef.current) observer.observe(panelRef.current);
    }

    return () => {
      if (frame) cancelAnimationFrame(frame);
      window.removeEventListener('resize', schedule);
      window.removeEventListener('orientationchange', schedule);
      window.visualViewport?.removeEventListener('resize', schedule);
      observer?.disconnect();
      [
        '--reels-stage-w',
        '--reels-stage-h',
        '--reels-stage-center',
        '--reels-stage-bottom',
        '--reels-rail-left',
        '--reels-arrows-right',
        '--reels-swipe-y',
      ].forEach((key) => root.style.removeProperty(key));
    };
  }, [hasVideo, stageFit, zenMode]);

  useEffect(() => {
    const timer = window.setTimeout(() => setShowHint(false), 6000);
    return () => window.clearTimeout(timer);
  }, []);

  useEffect(() => {
    if (mode !== 'audio' || loading) return;
    leaveForAudioRef.current = true;
    endFeed();
    navigate('/', { replace: true });
  }, [mode, loading, navigate, endFeed]);

  useEffect(() => () => {
    if (shareNoteTimerRef.current) window.clearTimeout(shareNoteTimerRef.current);
    if (seekBadgeTimerRef.current) window.clearTimeout(seekBadgeTimerRef.current);
    if (singleTapTimerRef.current) window.clearTimeout(singleTapTimerRef.current);
  }, []);

  useEffect(() => {
    if (!drawerOpen) return;
    drawerCloseRef.current?.focus();
    const trapFocus = (event: KeyboardEvent) => {
      if (event.key !== 'Tab') return;
      const focusable = drawerRef.current?.querySelectorAll<HTMLElement>(
        'button:not([disabled]), a[href], input:not([disabled]), [tabindex]:not([tabindex="-1"])',
      );
      if (!focusable || focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };
    window.addEventListener('keydown', trapFocus);
    return () => window.removeEventListener('keydown', trapFocus);
  }, [drawerOpen]);

  // Preload adjacent thumbnails so vertical TikTok swipe feels instantaneous.
  useEffect(() => {
    if (queue.length === 0) return;
    const targets = [
      queueIndex - 2,
      queueIndex - 1,
      queueIndex + 1,
      queueIndex + 2,
      queueIndex + 3,
      queueIndex + 4,
    ];
    for (const idx of targets) {
      const item = queue[idx];
      if (!item) continue;
      const img = new Image();
      img.referrerPolicy = 'no-referrer';
      img.decoding = 'async';
      img.loading = 'eager';
      img.src = thumbnailFor(item.id);
    }
  }, [queue, queueIndex]);

  const showNote = useCallback((message: string, duration = 2200) => {
    setShareNote(message);
    if (shareNoteTimerRef.current) window.clearTimeout(shareNoteTimerRef.current);
    shareNoteTimerRef.current = window.setTimeout(() => setShareNote(''), duration);
  }, []);

  const triggerSeek = useCallback(
    (delta: number) => {
      skip(delta);
      const side: 'left' | 'right' = delta < 0 ? 'left' : 'right';
      const label = delta < 0 ? `${Math.abs(delta)}ث -` : `+ ${delta}ث`;
      setSeekBadge({ id: Date.now(), label, side });
      if (seekBadgeTimerRef.current) window.clearTimeout(seekBadgeTimerRef.current);
      seekBadgeTimerRef.current = window.setTimeout(() => setSeekBadge(null), 650);
    },
    [skip],
  );

  const handleClose = useCallback(() => {
    leaveForAudioRef.current = true;
    endFeed();
    stop();
    navigate('/');
  }, [endFeed, navigate, stop]);

  const closeDrawer = useCallback(() => {
    setDrawerOpen(false);
    window.requestAnimationFrame(() => drawerTriggerRef.current?.focus());
  }, []);

  const handleAudioOnly = useCallback(() => {
    leaveForAudioRef.current = true;
    setMode('audio');
    navigate('/', { replace: true });
  }, [navigate, setMode]);

  const handleOpenChannel = useCallback(() => {
    leaveForAudioRef.current = true;
    endFeed();
    stop();
  }, [endFeed, stop]);

  const handleShare = useCallback(async () => {
    if (!currentVideo) return;
    const url = shareUrlFor(currentVideo.id);
    const message = `شاهد «${currentVideo.title}» على ريلز صدى`;
    try {
      if (navigator.share) {
        await navigator.share({ title: currentVideo.title, text: message, url });
        return;
      }
    } catch {
      return;
    }
    try {
      await navigator.clipboard.writeText(url);
      showNote('تم نسخ رابط المقطع');
    } catch {
      showNote('تعذّر نسخ الرابط على هذا الجهاز');
    }
  }, [currentVideo, showNote]);

  const handleToggleFit = useCallback(() => {
    const nextFit: StageFit = isPortraitView
      ? stageFit === 'fill'
        ? 'balanced'
        : stageFit === 'balanced'
          ? 'contain'
          : 'fill'
      : stageFit === 'fill'
        ? 'contain'
        : 'fill';
    toggleStageFit();
    if (nextFit === 'contain') showNote('إطار كامل 16:9');
    else if (nextFit === 'balanced') showNote('عرض عمودي متوازن — اسحب أفقياً لضبط الكادر', 2600);
    else showNote('ملء الشاشة — اسحب أفقياً لضبط الكادر', 2600);
  }, [isPortraitView, showNote, stageFit, toggleStageFit]);

  const handleToggleSave = useCallback(() => {
    if (!currentVideo) return;
    setSavedIds((prev) => {
      const exists = prev.includes(currentVideo.id);
      const next = exists ? prev.filter((id) => id !== currentVideo.id) : [currentVideo.id, ...prev];
      writeSavedIds(next);
      showNote(exists ? 'تمت الإزالة من المحفوظات' : 'تم حفظ المقطع في مفضلتك');
      return next;
    });
  }, [currentVideo, showNote]);

  const handleCycleSpeed = useCallback(() => {
    const idx = SPEED_OPTIONS.indexOf(playbackRate as (typeof SPEED_OPTIONS)[number]);
    const next = SPEED_OPTIONS[(idx + 1) % SPEED_OPTIONS.length];
    setPlaybackRate(next);
    showNote(`السرعة ${next}x`, 1600);
  }, [playbackRate, setPlaybackRate, showNote]);

  const handleSelectTopic = useCallback(
    (topic: TopicFilter) => {
      setActiveTopic(topic);
      setShuffled(false);
      if (!videos) return;
      const list =
        topic === 'all'
          ? videos
          : topic === 'saved'
            ? videos.filter((item) => savedSet.has(item.id))
            : videos.filter((item) => item.topic === topic);
      if (list.length === 0) return;
      const keepCurrent = currentVideo && list.some((item) => item.id === currentVideo.id);
      playVideo(keepCurrent ? currentVideo : list[0], list);
    },
    [currentVideo, playVideo, savedSet, videos],
  );

  const handleShuffle = useCallback(() => {
    const base = filteredVideos.length > 0 ? filteredVideos : queue;
    if (base.length < 2) return;
    const mixed = shuffleKeepingFirst(base, currentVideo?.id);
    setShuffled(true);
    playVideo(mixed[0], mixed);
    showNote('تم خلط قائمة المقاطع عشوائياً');
  }, [currentVideo?.id, filteredVideos, playVideo, queue, showNote]);

  const canPanStage = stageFit === 'fill' || (stageFit === 'balanced' && isPortraitView);

  const onPointerDown = useCallback((event: React.PointerEvent<HTMLDivElement>) => {
    pointerStartRef.current = { x: event.clientX, y: event.clientY, at: Date.now() };
    gestureModeRef.current = 'none';
    lastPanXRef.current = event.clientX;
    swipeYRef.current = 0;
    try {
      event.currentTarget.setPointerCapture(event.pointerId);
    } catch {
      // Older WebViews may not support capture; drag still operates.
    }
  }, []);

  const onPointerMove = useCallback(
    (event: React.PointerEvent<HTMLDivElement>) => {
      const start = pointerStartRef.current;
      if (!start) return;
      const dx = event.clientX - start.x;
      const dy = event.clientY - start.y;

      if (gestureModeRef.current === 'none') {
        if (Math.abs(dx) < 8 && Math.abs(dy) < 8) return;
        if (canPanStage && Math.abs(dx) > Math.abs(dy) * 1.15) {
          gestureModeRef.current = 'pan';
          lastPanXRef.current = event.clientX;
          return;
        }
        if (Math.abs(dy) >= Math.abs(dx)) {
          gestureModeRef.current = 'swipe';
          setPeekDir(dy < 0 ? 'next' : 'prev');
        }
      }

      if (gestureModeRef.current === 'pan') {
        panStage(event.clientX - lastPanXRef.current);
        lastPanXRef.current = event.clientX;
        return;
      }

      if (gestureModeRef.current === 'swipe') {
        const atTopEdge = dy > 0 && queueIndex <= 0;
        const atBottomEdge = dy < 0 && queueIndex >= queue.length - 1;
        const effectiveY = atTopEdge || atBottomEdge ? dy * 0.28 : dy;
        swipeYRef.current = effectiveY;
        document.documentElement.style.setProperty('--reels-swipe-y', `${Math.round(effectiveY)}px`);
        const nextDir: 'next' | 'prev' = dy < 0 ? 'next' : 'prev';
        setPeekDir((prev) => (prev === nextDir ? prev : nextDir));
      }
    },
    [canPanStage, panStage, queue.length, queueIndex],
  );

  const onPointerUp = useCallback(
    (event: React.PointerEvent<HTMLDivElement>) => {
      const start = pointerStartRef.current;
      const gesture = gestureModeRef.current;
      pointerStartRef.current = null;
      gestureModeRef.current = 'none';

      if (gesture === 'swipe') {
        const elapsed = start ? Math.max(1, Date.now() - start.at) : 999;
        const dy = start ? event.clientY - start.y : 0;
        const isFastFlick = Math.abs(dy) > 22 && elapsed < 240;
        const shouldAdvance = Math.abs(dy) > 58 || isFastFlick;

        swipeYRef.current = 0;
        document.documentElement.style.setProperty('--reels-swipe-y', '0px');
        setPeekDir(null);

        if (shouldAdvance) {
          if (dy < 0) playNext();
          else playPrev();
        }
        return;
      }

      if (!start || gesture === 'pan') return;

      const dx = event.clientX - start.x;
      const dy = event.clientY - start.y;
      if (Math.abs(dx) < 12 && Math.abs(dy) < 12) {
        const now = Date.now();
        const prev = lastTapRef.current;
        if (prev && now - prev.at < 260 && Math.abs(event.clientX - prev.x) < 90) {
          if (singleTapTimerRef.current) {
            window.clearTimeout(singleTapTimerRef.current);
            singleTapTimerRef.current = null;
          }
          lastTapRef.current = null;
          const forward = event.clientX >= window.innerWidth / 2;
          triggerSeek(forward ? 10 : -10);
          return;
        }
        lastTapRef.current = { at: now, x: event.clientX };
        if (singleTapTimerRef.current) window.clearTimeout(singleTapTimerRef.current);
        singleTapTimerRef.current = window.setTimeout(() => {
          singleTapTimerRef.current = null;
          lastTapRef.current = null;
          togglePlay();
        }, 220);
      }
    },
    [playNext, playPrev, togglePlay, triggerSeek],
  );

  const onPointerCancel = useCallback(() => {
    pointerStartRef.current = null;
    gestureModeRef.current = 'none';
    swipeYRef.current = 0;
    document.documentElement.style.setProperty('--reels-swipe-y', '0px');
    setPeekDir(null);
  }, []);

  const onWheel = useCallback(
    (event: React.WheelEvent<HTMLDivElement>) => {
      if (drawerOpen || Math.abs(event.deltaY) < 24) return;
      const now = Date.now();
      if (now - lastWheelAtRef.current < 380) return;
      lastWheelAtRef.current = now;
      if (event.deltaY > 0) playNext();
      else playPrev();
    },
    [drawerOpen, playNext, playPrev],
  );

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      const target = event.target as HTMLElement | null;
      if (target && ['INPUT', 'TEXTAREA', 'SELECT', 'BUTTON', 'A'].includes(target.tagName)) return;
      if (event.key === 'ArrowDown') {
        event.preventDefault();
        playNext();
      } else if (event.key === 'ArrowUp') {
        event.preventDefault();
        playPrev();
      } else if (event.key === 'ArrowRight') {
        event.preventDefault();
        triggerSeek(10);
      } else if (event.key === 'ArrowLeft') {
        event.preventDefault();
        triggerSeek(-10);
      } else if (event.key === ' ' || event.key === 'Spacebar') {
        event.preventDefault();
        togglePlay();
      } else if (event.key === 'f' || event.key === 'F') {
        event.preventDefault();
        handleToggleFit();
      } else if (event.key === 'm' || event.key === 'M') {
        event.preventDefault();
        setVolume(volume > 0 ? 0 : 1);
      } else if (event.key === 'h' || event.key === 'H') {
        event.preventDefault();
        setZenMode((prev) => !prev);
      } else if (event.key === 's' || event.key === 'S') {
        event.preventDefault();
        handleToggleSave();
      } else if (event.key === 'q' || event.key === 'Q') {
        event.preventDefault();
        setDrawerOpen((prev) => !prev);
      } else if (event.key === 'Escape') {
        if (drawerOpen) closeDrawer();
        else if (zenMode) setZenMode(false);
        else handleClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [
    drawerOpen,
    closeDrawer,
    handleClose,
    handleToggleFit,
    handleToggleSave,
    playNext,
    playPrev,
    setVolume,
    togglePlay,
    triggerSeek,
    volume,
    zenMode,
  ]);

  const hasQueue = queue.length > 1;
  const isSaved = Boolean(currentVideo && savedSet.has(currentVideo.id));
  const peekVideo =
    peekDir === 'next'
      ? queue[queueIndex + 1] ?? null
      : peekDir === 'prev'
        ? queue[queueIndex - 1] ?? null
        : null;
  const channelLink = currentVideo?.channelSlug ? `/hosts/${currentVideo.channelSlug}` : '';
  const channelInitial = useMemo(
    () => (currentVideo?.channelName || 'ص').trim().charAt(0),
    [currentVideo?.channelName],
  );
  const currentTopicLabel = useMemo(
    () => REEL_TOPICS.find((item) => item.id === currentVideo?.topic)?.label,
    [currentVideo?.topic],
  );

  const FitIcon = fitIcon(stageFit);

  const restart = () => {
    if (!videos || videos.length === 0) return;
    setActiveTopic('all');
    playVideo(videos[0], videos);
  };

  if (loading) {
    return (
      <div className="fixed inset-0 z-[95] flex flex-col items-center justify-center gap-5 overflow-hidden bg-neutral-950 text-white">
        <div className="pointer-events-none absolute -top-24 right-1/4 h-72 w-72 rounded-full bg-primary-500/20 blur-3xl" />
        <div className="pointer-events-none absolute -bottom-24 left-1/4 h-72 w-72 rounded-full bg-accent-500/15 blur-3xl" />
        <div className="relative flex h-16 w-16 items-center justify-center rounded-2xl bg-gradient-to-br from-primary-500 to-accent-500 shadow-[0_0_50px_-10px_rgba(16,185,129,0.8)]">
          <Sparkles size={28} />
        </div>
        <div className="relative text-center">
          <p className="font-display text-lg font-extrabold">ريـلز صـدى</p>
          <p className="mt-1 inline-flex items-center gap-2 text-xs text-white/60">
            <Loader2 size={13} className="animate-spin" />
            نجهّز لك مقاطع مختارة...
          </p>
        </div>
      </div>
    );
  }

  if (loadError) {
    return (
      <div className="fixed inset-0 z-[95] flex flex-col items-center justify-center gap-4 bg-neutral-950 px-6 text-center text-white">
        <div className="flex h-14 w-14 items-center justify-center rounded-2xl bg-white/10">
          <Info size={26} />
        </div>
        <p className="max-w-sm text-sm font-bold leading-relaxed">{loadError}</p>
        <div className="flex flex-wrap items-center justify-center gap-2">
          <button
            type="button"
            onClick={() => setReloadKey((key) => key + 1)}
            className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white hover:bg-primary-700"
          >
            <RefreshCw size={15} />
            إعادة المحاولة
          </button>
          <button
            type="button"
            onClick={() => navigate('/hosts')}
            className="inline-flex items-center gap-2 rounded-xl bg-white/10 px-4 py-2.5 text-sm font-bold text-white hover:bg-white/20"
          >
            تصفّح المقدمين
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="fixed inset-0 z-[95] select-none overflow-hidden bg-transparent text-white">
      {/* Live incoming TikTok swipe-peek poster layer */}
      {peekVideo && peekDir && (
        <div
          aria-hidden="true"
          className="pointer-events-none fixed inset-0 z-[1] overflow-hidden bg-black"
          style={{
            transform:
              peekDir === 'next'
                ? 'translate3d(0, calc(100% + var(--reels-swipe-y, 0px)), 0)'
                : 'translate3d(0, calc(-100% + var(--reels-swipe-y, 0px)), 0)',
          }}
        >
          <img
            src={thumbnailFor(peekVideo.id)}
            alt=""
            referrerPolicy="no-referrer"
            className="h-full w-full object-cover opacity-80"
          />
          <div className="absolute inset-0 bg-gradient-to-t from-black/85 via-black/20 to-black/45" />
          <div className="absolute inset-x-4 bottom-20 text-right">
            <p className="text-xs font-extrabold text-primary-300">{peekVideo.channelName}</p>
            <p className="mt-1 line-clamp-2 text-sm font-bold text-white">{peekVideo.title}</p>
          </div>
        </div>
      )}

      {/* Swipe / horizontal pan / double-tap surface under every interactive control */}
      <div
        role="presentation"
        className="absolute inset-0 z-10 cursor-pointer touch-none"
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerCancel}
        onWheel={onWheel}
      />

      {/* Top Header: lightweight TikTok top tabs on portrait phones, full bar on desktop/landscape */}
      <header
        ref={headerRef}
        className={`pointer-events-none absolute inset-x-0 top-0 z-30 transition-opacity duration-200 ${
          isTikTokMobile
            ? 'bg-gradient-to-b from-black/60 via-black/25 to-transparent px-3 pb-4 pt-[calc(0.5rem+env(safe-area-inset-top))]'
            : `bg-gradient-to-b from-neutral-950/85 via-neutral-950/45 to-transparent px-4 pt-[calc(0.55rem+env(safe-area-inset-top))] sm:px-6 ${
                isCompactLandscape ? 'pb-3' : 'pb-6'
              }`
        } ${zenMode ? 'pointer-events-none opacity-0' : 'opacity-100'}`}
      >
        <div className="flex items-center justify-between gap-2">
          <div className="pointer-events-auto flex items-center gap-2">
            <button
              type="button"
              onClick={handleClose}
              className={`flex h-9 w-9 items-center justify-center rounded-full transition-colors ${
                isTikTokMobile
                  ? 'bg-black/25 text-white drop-shadow hover:bg-black/45'
                  : 'border border-white/15 bg-white/10 backdrop-blur-md hover:bg-white/20'
              }`}
              aria-label="إغلاق ريلز"
            >
              <X size={18} />
            </button>
            {!isTikTokMobile && (
              <div className="leading-tight">
                <p className="flex items-center gap-1.5 font-display text-sm font-extrabold">
                  ريلز صدى
                  <span className="inline-flex items-center gap-1 rounded-full bg-white/10 px-1.5 py-0.5 text-[9px] font-bold text-white/75">
                    <span className="h-1.5 w-1.5 rounded-full bg-primary-400 animate-pulse-soft" />
                    مباشر
                  </span>
                </p>
                {!isCompactLandscape && (
                  <p className="mt-0.5 text-[10px] text-white/55">
                    اسحب للتنقل · انقر مرتين للتقديم 10ث
                  </p>
                )}
              </div>
            )}
          </div>

          {/* TikTok portrait mobile places clean top tabs right in the middle of the top row */}
          {isTikTokMobile && (
            <div className="pointer-events-auto flex min-w-0 flex-1 items-center gap-3 overflow-x-auto px-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
              <TikTokTab
                active={activeTopic === 'all'}
                label="لك"
                onClick={() => handleSelectTopic('all')}
              />
              <TikTokTab
                active={activeTopic === 'saved'}
                label={savedIds.length > 0 ? `المحفوظة (${savedIds.length})` : 'المحفوظة'}
                onClick={() => handleSelectTopic('saved')}
              />
              {availableTopics.map((topic) => (
                <TikTokTab
                  key={topic.id}
                  active={activeTopic === topic.id}
                  label={topic.label}
                  onClick={() => handleSelectTopic(topic.id)}
                />
              ))}
            </div>
          )}

          <div className="pointer-events-auto flex items-center gap-1.5 sm:gap-2">
            {user ? (
              <ReelsHeaderCredit compact={isTikTokMobile} />
            ) : !isTikTokMobile ? (
              <Link
                to="/auth"
                className="flex h-9 items-center gap-1.5 rounded-full border border-white/15 bg-white/10 px-3 text-[11px] font-bold text-white/90 backdrop-blur-md transition-colors hover:bg-white/20"
              >
                <LogIn size={13} />
                <span>النقاط</span>
              </Link>
            ) : null}

            {!isTikTokMobile && (
              <button
                type="button"
                onClick={handleShuffle}
                className={`flex h-9 w-9 items-center justify-center rounded-full border backdrop-blur-md transition-colors ${
                  shuffled
                    ? 'border-primary-300/60 bg-primary-500/80 text-white'
                    : 'border-white/15 bg-white/10 text-white/85 hover:bg-white/20'
                }`}
                aria-label="ترتيب عشوائي"
                title="ترتيب عشوائي"
              >
                <Shuffle size={15} />
              </button>
            )}

            <button
              type="button"
              ref={drawerTriggerRef}
              onClick={() => setDrawerOpen(true)}
              className={`flex h-9 items-center gap-1.5 rounded-full transition-colors ${
                isTikTokMobile
                  ? 'w-9 justify-center bg-black/25 text-white drop-shadow hover:bg-black/45'
                  : 'border border-white/15 bg-white/10 px-3 text-[11px] font-bold backdrop-blur-md hover:bg-white/20'
              }`}
              aria-label="قائمة المقاطع وإعدادات العرض"
            >
              <ListVideo size={16} />
              {!isTikTokMobile && <span className="hidden sm:inline">القائمة</span>}
            </button>

            <button
              type="button"
              onClick={handleAudioOnly}
              className={`flex h-9 items-center gap-1.5 rounded-full transition-colors ${
                isTikTokMobile
                  ? 'w-9 justify-center bg-black/25 text-white drop-shadow hover:bg-black/45'
                  : 'border border-white/15 bg-white/10 px-3 text-[11px] font-bold backdrop-blur-md hover:bg-white/20'
              }`}
              aria-label="الاستماع للصوت فقط"
              title="صوت فقط"
            >
              <Headphones size={16} />
              {!isTikTokMobile && <span className="hidden md:inline">صوت فقط</span>}
            </button>
          </div>
        </div>

        {/* Desktop / Tablet topic chips */}
        {!isTikTokMobile && !isCompactLandscape && (
          <div className="pointer-events-auto mt-2.5 flex items-center gap-1.5 overflow-x-auto pb-0.5 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
            <TopicChip
              active={activeTopic === 'all'}
              label="الكل"
              onClick={() => handleSelectTopic('all')}
            />
            <TopicChip
              active={activeTopic === 'saved'}
              label={savedIds.length > 0 ? `المحفوظة (${savedIds.length})` : 'المحفوظة'}
              onClick={() => handleSelectTopic('saved')}
            />
            {availableTopics.map((topic) => (
              <TopicChip
                key={topic.id}
                active={activeTopic === topic.id}
                label={topic.label}
                onClick={() => handleSelectTopic(topic.id)}
              />
            ))}
          </div>
        )}
      </header>

      {/* Restore HUD pill when Zen/Focus mode is enabled */}
      {zenMode && (
        <button
          type="button"
          onClick={() => setZenMode(false)}
          className="absolute left-3 top-[calc(0.75rem+env(safe-area-inset-top))] z-40 inline-flex items-center gap-1.5 rounded-full border border-white/20 bg-neutral-950/70 px-3 py-1.5 text-[11px] font-bold text-white/90 shadow-lg backdrop-blur-md transition-colors hover:bg-neutral-900"
        >
          <Eye size={14} />
          إظهار التحكم
        </button>
      )}

      {/* Empty saved filter state */}
      {activeTopic === 'saved' && filteredVideos.length === 0 && (
        <div className="absolute inset-0 z-30 flex flex-col items-center justify-center gap-3 bg-neutral-950/85 px-6 text-center backdrop-blur-md">
          <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-white/10 text-primary-300">
            <Bookmark size={22} />
          </div>
          <p className="text-sm font-extrabold">لا توجد مقاطع محفوظة بعد</p>
          <p className="max-w-xs text-xs text-white/60">
            اضغط على أيقونة الحفظ بجانب أي فيديو لتجميع مقاطعك المفضلة هنا.
          </p>
          <button
            type="button"
            onClick={() => handleSelectTopic('all')}
            className="mt-1 rounded-xl bg-primary-600 px-4 py-2 text-xs font-extrabold text-white hover:bg-primary-700"
          >
            عرض كل المقاطع
          </button>
        </div>
      )}

      {/* Stopped fallback */}
      {!currentVideo && !(activeTopic === 'saved' && filteredVideos.length === 0) && (
        <div className="absolute inset-0 z-20 flex flex-col items-center justify-center gap-4 px-6 text-center">
          <p className="text-sm font-bold text-white/80">الفيديو متوقف الآن</p>
          <button
            type="button"
            onClick={restart}
            className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-extrabold text-white shadow-lg hover:bg-primary-700"
          >
            <Play size={17} fill="currentColor" />
            ابدأ الريلز من جديد
          </button>
          <button
            type="button"
            onClick={handleClose}
            className="text-xs font-bold text-white/55 underline-offset-4 hover:text-white hover:underline"
          >
            العودة للرئيسية
          </button>
        </div>
      )}

      {currentVideo && (
        <>
          {/* Center play / buffering / seek feedback */}
          <div
            className="pointer-events-none absolute inset-x-0 z-20 flex -translate-y-1/2 items-center justify-center"
            style={{ top: stageFit === 'fill' ? '50%' : 'var(--reels-stage-center, 42%)' }}
          >
            {seekBadge ? (
              <span
                key={seekBadge.id}
                className="inline-flex items-center gap-1.5 rounded-full border border-white/20 bg-neutral-950/75 px-4 py-2 text-sm font-extrabold text-white shadow-2xl backdrop-blur-md animate-fade-in"
                dir="ltr"
              >
                {seekBadge.side === 'left' ? <RotateCcw size={16} /> : <RotateCw size={16} />}
                {seekBadge.label}
              </span>
            ) : error ? (
              <button
                type="button"
                onClick={() => playVideo(currentVideo, queue)}
                className="pointer-events-auto mx-6 flex max-w-sm items-center gap-2 rounded-2xl border border-white/10 bg-neutral-950/85 px-4 py-3 text-xs font-bold text-white shadow-xl backdrop-blur"
              >
                <RefreshCw size={16} />
                {error}
              </button>
            ) : !isReady || (isBuffering && !isPlaying) ? (
              <span className="pointer-events-none flex items-center gap-2 rounded-full bg-neutral-950/60 px-3 py-1.5 text-[11px] font-bold text-white/80 backdrop-blur">
                <Loader2 size={13} className="animate-spin" />
                جارٍ التحميل...
              </span>
            ) : !isPlaying ? (
              <button
                type="button"
                onClick={togglePlay}
                className={`pointer-events-auto flex items-center justify-center rounded-full shadow-2xl transition-transform hover:scale-105 active:scale-95 ${
                  isTikTokMobile
                    ? 'h-16 w-16 bg-black/35 text-white/95 backdrop-blur-sm'
                    : 'h-16 w-16 bg-white/95 text-neutral-900'
                }`}
                aria-label="تشغيل الفيديو"
              >
                <Play size={30} fill="currentColor" className="mr-1" />
              </button>
            ) : null}
          </div>

          {/* Subtle swipe hint */}
          {showHint && !error && !zenMode && !isCompactLandscape && (
            <div
              className="pointer-events-none absolute inset-x-0 z-20 flex flex-col items-center gap-1 text-white/65 drop-shadow animate-fade-in"
              style={{
                top: isTikTokMobile
                  ? 'calc(4.4rem + env(safe-area-inset-top))'
                  : stageFit === 'fill'
                    ? 'calc(50% + 72px)'
                    : 'calc(var(--reels-stage-bottom, 58%) + 8px)',
              }}
            >
              {!isTikTokMobile && <ArrowUp size={16} className="animate-bounce" />}
              <span className="rounded-full bg-black/30 px-2.5 py-0.5 text-[10px] font-bold backdrop-blur-sm">
                {canPanStage
                  ? 'اسحب للأعلى للتالي · اسحب أفقياً لضبط الكادر'
                  : 'اسحب للأعلى للمقطع التالي'}
              </span>
            </div>
          )}

          <ReelsRewardToast />

          {shareNote && (
            <div className="pointer-events-none absolute inset-x-0 top-[calc(5.8rem+env(safe-area-inset-top))] z-40 flex justify-center">
              <span className="rounded-full border border-white/15 bg-neutral-900/90 px-4 py-2 text-xs font-bold text-white shadow-xl backdrop-blur">
                {shareNote}
              </span>
            </div>
          )}

          {/* Action Rail: Bottom-left TikTok column on portrait mobile, docked next to stage on wider screens */}
          {!zenMode && (
            <div
              className={`absolute z-30 flex flex-col items-center transition-opacity duration-200 ${
                isTikTokMobile
                  ? 'bottom-[calc(4.75rem+env(safe-area-inset-bottom))] right-2.5 gap-3'
                  : `-translate-y-1/2 ${isCompactLandscape ? 'gap-1.5' : 'gap-2.5'}`
              }`}
              style={
                isTikTokMobile
                  ? undefined
                  : {
                      top: stageFit === 'fill' ? '50%' : 'var(--reels-stage-center, 42%)',
                      left: 'var(--reels-rail-left, 10px)',
                    }
              }
            >
              {channelLink && (
                <Link
                  to={channelLink}
                  onClick={handleOpenChannel}
                  className="group relative flex flex-col items-center"
                  aria-label={`فتح صفحة ${currentVideo.channelName}`}
                >
                  <span
                    className={`flex items-center justify-center rounded-full border-2 border-white bg-gradient-to-br from-primary-500 to-accent-500 font-extrabold shadow-lg transition-transform group-hover:scale-105 ${
                      isTikTokMobile ? 'h-11 w-11 text-base' : 'h-10 w-10 text-sm sm:h-11 sm:w-11 sm:text-base'
                    }`}
                  >
                    {channelInitial}
                  </span>
                  {isTikTokMobile ? (
                    <span className="-mt-2 flex h-4 w-4 items-center justify-center rounded-full bg-primary-500 text-white shadow ring-2 ring-black/60">
                      <Plus size={10} strokeWidth={3} />
                    </span>
                  ) : (
                    !isCompactLandscape && (
                      <span className="mt-0.5 text-[9px] font-bold text-white/75">المقدم</span>
                    )
                  )}
                </Link>
              )}

              <RailButton
                icon={Bookmark}
                label={isSaved ? 'محفوظ' : 'حفظ'}
                active={isSaved}
                tiktok={isTikTokMobile}
                compact={isCompactLandscape}
                onClick={handleToggleSave}
              />

              <button
                type="button"
                onClick={handleCycleSpeed}
                aria-label={`سرعة التشغيل الحالية ${playbackRate}x`}
                title="تغيير سرعة التشغيل"
                className="group flex flex-col items-center gap-0.5"
              >
                <span
                  className={`flex items-center justify-center font-extrabold text-white transition-all group-hover:scale-105 ${
                    isTikTokMobile
                      ? 'h-9 w-9 rounded-full bg-black/25 text-[11px] drop-shadow-[0_2px_6px_rgba(0,0,0,0.85)]'
                      : 'h-9 w-9 rounded-full border border-white/15 bg-white/10 text-[11px] shadow-lg backdrop-blur-md group-hover:bg-white/20 sm:h-10 sm:w-10'
                  }`}
                >
                  {playbackRate}x
                </span>
                {!isCompactLandscape && (
                  <span className="text-[10px] font-bold text-white/85 drop-shadow-[0_1px_4px_rgba(0,0,0,0.9)]">
                    سرعة
                  </span>
                )}
              </button>

              <RailButton
                icon={volume > 0 ? Volume2 : VolumeX}
                label={volume > 0 ? 'صوت' : 'مكتوم'}
                tiktok={isTikTokMobile}
                compact={isCompactLandscape}
                onClick={() => setVolume(volume > 0 ? 0 : 1)}
              />

              <RailButton
                icon={FitIcon}
                label={fitLabel(stageFit)}
                ariaLabel="تغيير حجم ومقاس عرض الفيديو"
                active={!isTikTokMobile && stageFit !== 'contain'}
                tiktok={isTikTokMobile}
                compact={isCompactLandscape}
                onClick={handleToggleFit}
              />

              {!isTikTokMobile && !isCompactLandscape && (
                <RailButton
                  icon={EyeOff}
                  label="صفاء"
                  ariaLabel="وضع التركيز بدون عناصر"
                  onClick={() => setZenMode(true)}
                />
              )}

              <RailButton
                icon={Share2}
                label="مشاركة"
                tiktok={isTikTokMobile}
                compact={isCompactLandscape}
                onClick={() => void handleShare()}
              />
            </div>
          )}

          {/* Desktop/Tablet Up & Down Arrows docked beside the stage */}
          {!zenMode && (
            <div
              className="pointer-events-auto absolute top-1/2 z-30 hidden -translate-y-1/2 flex-col gap-2 lg:flex"
              style={{
                top: stageFit === 'fill' ? '50%' : 'var(--reels-stage-center, 42%)',
                right: 'var(--reels-arrows-right, 20px)',
              }}
            >
              <button
                type="button"
                onClick={playPrev}
                disabled={!hasQueue}
                className="flex h-10 w-10 items-center justify-center rounded-full border border-white/15 bg-white/10 text-white/80 backdrop-blur-md transition-colors hover:bg-white/20 hover:text-white disabled:opacity-25"
                aria-label="المقطع السابق"
              >
                <ArrowUp size={17} />
              </button>
              <button
                type="button"
                onClick={playNext}
                disabled={!hasQueue}
                className="flex h-10 w-10 items-center justify-center rounded-full border border-white/15 bg-white/10 text-white/80 backdrop-blur-md transition-colors hover:bg-white/20 hover:text-white disabled:opacity-25"
                aria-label="المقطع التالي"
              >
                <ArrowDown size={17} />
              </button>
            </div>
          )}

          {/* Bottom Caption & Controls: Authentic TikTok floating overlay on portrait phones,
              cinema bottom panel on desktop / landscape */}
          {isTikTokMobile ? (
            <div
              ref={panelRef}
              className={`pointer-events-none absolute inset-x-0 bottom-0 z-20 bg-gradient-to-t from-black/95 via-black/65 to-transparent pb-[calc(0.55rem+env(safe-area-inset-bottom))] pt-12 transition-opacity duration-200 ${
                zenMode ? 'opacity-0' : 'opacity-100'
              }`}
            >
              <div className="pointer-events-auto pr-16 pl-3.5">
                <div className="flex flex-wrap items-center gap-1.5">
                  {channelLink ? (
                    <Link
                      to={channelLink}
                      onClick={handleOpenChannel}
                      className="truncate text-[13px] font-extrabold text-white drop-shadow-[0_1px_4px_rgba(0,0,0,0.9)] hover:text-primary-200"
                    >
                      @{currentVideo.channelName}
                    </Link>
                  ) : (
                    <span className="truncate text-[13px] font-extrabold text-white drop-shadow">
                      @{currentVideo.channelName}
                    </span>
                  )}
                  {currentTopicLabel && (
                    <span className="rounded-full bg-white/15 px-2 py-0.5 text-[9px] font-bold text-white/90 backdrop-blur-sm">
                      {currentTopicLabel}
                    </span>
                  )}
                  <span className="text-[10px] font-bold tabular-nums text-white/70 drop-shadow">
                    {queueIndex + 1}/{queue.length}
                  </span>
                </div>

                <button
                  type="button"
                  onClick={() => setExpandedTitle((prev) => !prev)}
                  dir="auto"
                  className={`mt-1 block w-full text-right text-[13px] font-semibold leading-snug text-white/95 drop-shadow-[0_1px_4px_rgba(0,0,0,0.9)] ${
                    expandedTitle ? '' : 'line-clamp-2'
                  }`}
                >
                  {currentVideo.title}
                </button>

                <div className="mt-1.5 flex items-center gap-3 text-[10px] font-bold text-white/75 drop-shadow">
                  <ReelsDurationLabel />
                  {user ? (
                    <ReelsSessionCredit inline />
                  ) : (
                    <Link to="/auth" className="inline-flex items-center gap-1 text-accent-200 hover:text-white">
                      <Zap size={10} fill="currentColor" />
                      سجّل لنقاط الفيديو
                    </Link>
                  )}
                </div>
              </div>

              {/* Razor-thin TikTok edge-to-edge bottom progress bar */}
              <div className="pointer-events-auto mt-2.5 px-3">
                <TikTokProgressBar seek={seek} />
              </div>
            </div>
          ) : (
            <div
              ref={panelRef}
              className={`absolute inset-x-0 bottom-0 z-20 bg-gradient-to-t from-neutral-950 via-neutral-950/90 to-transparent px-4 pb-[calc(0.65rem+env(safe-area-inset-bottom))] transition-opacity duration-200 sm:px-8 ${
                isCompactLandscape ? 'pt-5' : 'pt-10 sm:pt-12'
              } ${zenMode ? 'pointer-events-none opacity-0' : 'opacity-100'}`}
            >
              <div className="mx-auto max-w-3xl">
                <div className="flex flex-wrap items-center gap-2">
                  {channelLink ? (
                    <Link
                      to={channelLink}
                      onClick={handleOpenChannel}
                      className="truncate text-xs font-extrabold text-primary-300 hover:text-primary-200"
                    >
                      {currentVideo.channelName}
                    </Link>
                  ) : (
                    <span className="truncate text-xs font-extrabold text-primary-300">
                      {currentVideo.channelName}
                    </span>
                  )}
                  {currentTopicLabel && (
                    <span className="rounded-full bg-primary-500/20 px-2 py-0.5 text-[9px] font-bold text-primary-200">
                      {currentTopicLabel}
                    </span>
                  )}
                  <span className="rounded-full bg-white/10 px-1.5 py-0.5 text-[9px] font-bold tabular-nums text-white/65">
                    {queueIndex + 1} / {queue.length}
                  </span>
                </div>

                <h1
                  dir="auto"
                  className={`mt-1 font-extrabold leading-snug text-white ${
                    isCompactLandscape ? 'line-clamp-1 text-sm' : 'line-clamp-2 text-sm sm:text-base'
                  }`}
                >
                  {currentVideo.title}
                </h1>

                {!isCompactLandscape && (
                  <div className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-[10px] font-bold text-white/55">
                    <ReelsDurationLabel />
                    <span className="inline-flex items-center gap-1 text-accent-200/90">
                      <Zap size={11} fill="currentColor" />
                      نقطة لكل دقيقة مشاهدة
                    </span>
                  </div>
                )}

                <ReelsProgressSlider seek={seek} compact={isCompactLandscape} />

                <div className="mt-1 flex items-center justify-between gap-2">
                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => triggerSeek(-10)}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-white/75 transition-colors hover:bg-white/10 hover:text-white sm:h-10 sm:w-10"
                      aria-label="رجوع 10 ثوانٍ"
                      title="رجوع 10 ثوانٍ"
                    >
                      <RotateCcw size={16} />
                    </button>
                    <button
                      type="button"
                      onClick={playPrev}
                      disabled={!hasQueue}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-white/75 transition-colors hover:bg-white/10 hover:text-white disabled:opacity-30 sm:h-10 sm:w-10"
                      aria-label="المقطع السابق"
                    >
                      <ArrowUp size={18} />
                    </button>
                    <button
                      type="button"
                      onClick={togglePlay}
                      className={`flex items-center justify-center rounded-full bg-white text-neutral-900 shadow-xl transition-transform hover:scale-105 active:scale-95 ${
                        isCompactLandscape ? 'h-10 w-10' : 'h-12 w-12 sm:h-14 sm:w-14'
                      }`}
                      aria-label={isPlaying ? 'إيقاف مؤقت' : 'تشغيل'}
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
                      type="button"
                      onClick={playNext}
                      disabled={!hasQueue}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-white/75 transition-colors hover:bg-white/10 hover:text-white disabled:opacity-30 sm:h-10 sm:w-10"
                      aria-label="المقطع التالي"
                    >
                      <ArrowDown size={18} />
                    </button>
                    <button
                      type="button"
                      onClick={() => triggerSeek(10)}
                      className="flex h-9 w-9 items-center justify-center rounded-full text-white/75 transition-colors hover:bg-white/10 hover:text-white sm:h-10 sm:w-10"
                      aria-label="تقديم 10 ثوانٍ"
                      title="تقديم 10 ثوانٍ"
                    >
                      <RotateCw size={16} />
                    </button>
                  </div>

                  <div className="min-w-0 text-left" dir="rtl">
                    {user ? (
                      <ReelsSessionCredit />
                    ) : (
                      <Link
                        to="/auth"
                        className="inline-flex items-center gap-1 text-[10px] font-bold text-white/75 hover:text-white"
                      >
                        <LogIn size={11} />
                        سجّل لنقاط الفيديو
                      </Link>
                    )}
                    {!isCompactLandscape && (
                      <p className="mt-0.5 hidden text-[9px] text-white/35 sm:block">
                        يُتحقق من الوقت على الخادم — القفز لا يمنح نقاطاً
                      </p>
                    )}
                  </div>
                </div>
              </div>
            </div>
          )}
        </>
      )}

      {/* Slide-over / Bottom-sheet Queue & Display Options Drawer */}
      {drawerOpen && (
        <div
          className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 backdrop-blur-sm sm:items-center sm:justify-start"
          onClick={closeDrawer}
        >
          <div
            ref={drawerRef}
            role="dialog"
            aria-modal="true"
            aria-labelledby="reels-drawer-title"
            className="flex max-h-[82vh] w-full flex-col overflow-hidden rounded-t-3xl border border-white/15 bg-neutral-950/95 text-white shadow-2xl sm:h-full sm:max-h-full sm:w-96 sm:rounded-none sm:rounded-l-3xl"
            onClick={(event) => event.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-white/10 px-5 py-4">
              <div>
                <h2 id="reels-drawer-title" className="font-display text-base font-extrabold">قائمة المقاطع</h2>
                <p className="text-[11px] text-white/55">{queue.length} مقطع جاهز للتشغيل</p>
              </div>
              <button
                type="button"
                ref={drawerCloseRef}
                onClick={closeDrawer}
                className="flex h-8 w-8 items-center justify-center rounded-full bg-white/10 hover:bg-white/20"
                aria-label="إغلاق القائمة"
              >
                <X size={16} />
              </button>
            </div>

            {/* Responsive Display Mode Selector & Auto-advance & Zen */}
            <div className="space-y-3 border-b border-white/10 px-5 py-3.5">
              <div>
                <p className="mb-2 text-[11px] font-bold text-white/65">طريقة عرض الفيديو وحجمه</p>
                <div className="grid grid-cols-3 gap-1.5">
                  <FitOptionButton
                    active={stageFit === 'fill'}
                    label="ملء الشاشة"
                    hint="أسلوب تيك توك"
                    onClick={() => setStageFit('fill')}
                  />
                  <FitOptionButton
                    active={stageFit === 'balanced'}
                    label="متوازن"
                    hint={isPortraitView ? 'عمودي 4:5' : 'مقاس ذكي'}
                    onClick={() => setStageFit('balanced')}
                  />
                  <FitOptionButton
                    active={stageFit === 'contain'}
                    label="إطار كامل"
                    hint="16:9 كامل"
                    onClick={() => setStageFit('contain')}
                  />
                </div>
              </div>

              <div className="flex flex-wrap items-center justify-between gap-2 pt-1">
                <button
                  type="button"
                  onClick={toggleAutoAdvance}
                  className={`flex flex-1 items-center justify-between rounded-xl border px-3 py-2 text-xs font-bold transition-colors ${
                    autoAdvance
                      ? 'border-primary-400/50 bg-primary-500/20 text-primary-100'
                      : 'border-white/10 bg-white/5 text-white/70'
                  }`}
                >
                  <span>انتقال تلقائي</span>
                  <span className="text-[10px] font-extrabold">
                    {autoAdvance ? 'مفعّل' : 'متوقف'}
                  </span>
                </button>
                <button
                  type="button"
                  onClick={handleShuffle}
                  className={`inline-flex items-center gap-1.5 rounded-xl border px-3 py-2 text-xs font-bold transition-colors ${
                    shuffled
                      ? 'border-primary-400/50 bg-primary-500/20 text-primary-100'
                      : 'border-white/10 bg-white/5 text-white/85 hover:bg-white/15'
                  }`}
                >
                  <Shuffle size={14} />
                  خلط
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setZenMode(true);
                    closeDrawer();
                  }}
                  className="inline-flex items-center gap-1.5 rounded-xl border border-white/10 bg-white/5 px-3 py-2 text-xs font-bold text-white/85 hover:bg-white/15"
                >
                  <EyeOff size={14} />
                  صفاء
                </button>
              </div>
            </div>

            {/* Queue Items */}
            <div className="flex-1 space-y-1.5 overflow-y-auto p-3 pb-[calc(1rem+env(safe-area-inset-bottom))]">
              {queue.map((item, idx) => {
                const active = currentVideo?.id === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => {
                      playVideo(item, queue);
                      closeDrawer();
                    }}
                    className={`flex w-full items-center gap-3 rounded-2xl p-2 text-right transition-colors ${
                      active ? 'bg-primary-500/25 ring-1 ring-primary-400/50' : 'hover:bg-white/10'
                    }`}
                  >
                    <div className="relative h-14 w-20 shrink-0 overflow-hidden rounded-xl bg-black">
                      <img
                        src={thumbnailFor(item.id)}
                        alt=""
                        loading="lazy"
                        referrerPolicy="no-referrer"
                        className="h-full w-full object-cover"
                      />
                      <span className="absolute bottom-1 right-1 rounded bg-black/75 px-1 text-[9px] font-bold tabular-nums text-white/85">
                        {idx + 1}
                      </span>
                    </div>
                    <div className="min-w-0 flex-1">
                      <p className="line-clamp-2 text-xs font-bold leading-snug text-white">
                        {item.title}
                      </p>
                      <p className="mt-0.5 truncate text-[10px] font-semibold text-primary-300">
                        {item.channelName}
                      </p>
                    </div>
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

function TikTokTab({
  active,
  label,
  onClick,
}: {
  active: boolean;
  label: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`relative shrink-0 pb-1 text-xs font-extrabold whitespace-nowrap drop-shadow-[0_1px_4px_rgba(0,0,0,0.9)] transition-colors ${
        active ? 'text-white' : 'text-white/65 hover:text-white/90'
      }`}
    >
      {label}
      {active && (
        <span className="absolute inset-x-1 bottom-0 h-[2px] rounded-full bg-white shadow" />
      )}
    </button>
  );
}

function TopicChip({
  active,
  label,
  onClick,
}: {
  active: boolean;
  label: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`shrink-0 rounded-full border px-3 py-1 text-[11px] font-bold backdrop-blur-md transition-colors ${
        active
          ? 'border-white bg-white text-neutral-950 shadow'
          : 'border-white/15 bg-white/10 text-white/80 hover:bg-white/20 hover:text-white'
      }`}
    >
      {label}
    </button>
  );
}

function FitOptionButton({
  active,
  label,
  hint,
  onClick,
}: {
  active: boolean;
  label: string;
  hint: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex flex-col items-center rounded-xl border px-2 py-2 text-center transition-colors ${
        active
          ? 'border-primary-400 bg-primary-500/25 text-white'
          : 'border-white/10 bg-white/5 text-white/75 hover:bg-white/10'
      }`}
    >
      <span className="text-[11px] font-extrabold">{label}</span>
      <span className="mt-0.5 text-[9px] text-white/55">{hint}</span>
    </button>
  );
}

function ReelsHeaderCredit({ compact = false }: { compact?: boolean }) {
  const { credit } = useVideoProgress();
  return (
    <Link
      to="/progress"
      className={`flex items-center gap-1 rounded-full font-extrabold text-accent-200 transition-colors ${
        compact
          ? 'h-8 bg-black/30 px-2 text-[10px] drop-shadow'
          : 'h-9 border border-accent-400/30 bg-accent-500/15 px-3 text-[11px] backdrop-blur-md hover:bg-accent-500/25'
      }`}
      title="نقاط الفيديو المحتسبة على الخادم"
    >
      <Zap size={12} className="text-accent-300" fill="currentColor" />
      <span>{credit.totalMinutes} د</span>
    </Link>
  );
}

function ReelsRewardToast() {
  const { credit } = useVideoProgress();
  const [award, setAward] = useState<{ id: number; xp: number } | null>(null);
  const lastAwardAtRef = useRef(0);

  useEffect(() => {
    if (!credit.lastAwardAt || credit.lastAwardAt === lastAwardAtRef.current) return;
    lastAwardAtRef.current = credit.lastAwardAt;
    setAward({ id: credit.lastAwardAt, xp: credit.lastAwardXp || 1 });
    const timer = window.setTimeout(() => setAward(null), 2500);
    return () => window.clearTimeout(timer);
  }, [credit.lastAwardAt, credit.lastAwardXp]);

  if (!award) return null;
  return (
    <div
      key={award.id}
      className="pointer-events-none absolute inset-x-0 top-[calc(5.8rem+env(safe-area-inset-top))] z-40 flex justify-center animate-reward-pop"
    >
      <span className="inline-flex items-center gap-1.5 rounded-full border border-accent-300/40 bg-accent-500 px-4 py-2 text-sm font-extrabold text-accent-contrast shadow-[0_10px_40px_-10px_rgba(251,191,36,0.9)]">
        <Zap size={15} fill="currentColor" />
        +{award.xp} نقطة فيديو
      </span>
    </div>
  );
}

function ReelsDurationLabel() {
  const { duration } = useVideoProgress();
  return (
    <span className="inline-flex items-center gap-1">
      <Clock3 size={11} />
      {duration > 0 ? formatTime(duration) : '—'}
    </span>
  );
}

function TikTokProgressBar({ seek }: { seek: (time: number) => void }) {
  const { currentTime, duration } = useVideoProgress();
  const [scrubbing, setScrubbing] = useState(false);
  const progress = duration > 0 ? Math.min(100, (currentTime / duration) * 100) : 0;

  return (
    <div>
      {scrubbing && (
        <div className="mb-1 flex items-center justify-between text-[10px] font-bold tabular-nums text-white drop-shadow" dir="ltr">
          <span>{formatTime(currentTime)}</span>
          <span className="text-white/70">{duration > 0 ? formatTime(duration) : '--:--'}</span>
        </div>
      )}
      <input
        type="range"
        dir="ltr"
        min={0}
        max={duration || 1}
        step={1}
        value={Math.min(currentTime, duration || 1)}
        onPointerDown={() => setScrubbing(true)}
        onPointerUp={() => setScrubbing(false)}
        onPointerCancel={() => setScrubbing(false)}
        onChange={(event) => seek(Number(event.target.value))}
        aria-label="موضع الفيديو"
        className={`w-full cursor-pointer accent-white transition-[height] ${
          scrubbing ? 'h-1.5' : 'h-[3px]'
        }`}
        style={{
          background: `linear-gradient(to right, rgba(255,255,255,0.95) ${progress}%, rgba(255,255,255,0.28) ${progress}%)`,
          borderRadius: 999,
          appearance: 'none',
        }}
      />
    </div>
  );
}

function ReelsProgressSlider({
  seek,
  compact = false,
}: {
  seek: (time: number) => void;
  compact?: boolean;
}) {
  const { currentTime, duration } = useVideoProgress();
  const progress = duration > 0 ? Math.min(100, (currentTime / duration) * 100) : 0;
  return (
    <div className={compact ? 'mt-1' : 'mt-1.5'}>
      <input
        type="range"
        dir="ltr"
        min={0}
        max={duration || 1}
        step={1}
        value={Math.min(currentTime, duration || 1)}
        onChange={(event) => seek(Number(event.target.value))}
        aria-label="موضع الفيديو"
        className="h-1.5 w-full cursor-pointer accent-primary-400"
        style={{
          background: `linear-gradient(to right, rgb(var(--primary-400)) ${progress}%, rgba(255,255,255,0.18) ${progress}%)`,
          borderRadius: 999,
          appearance: 'none',
        }}
      />
      <div
        className="mt-0.5 flex items-center justify-between text-[10px] font-bold tabular-nums text-white/50"
        dir="ltr"
      >
        <span className="text-white/80">{formatTime(currentTime)}</span>
        <span>{duration > 0 ? formatTime(duration) : '--:--'}</span>
      </div>
    </div>
  );
}

function ReelsSessionCredit({ inline = false }: { inline?: boolean }) {
  const { credit } = useVideoProgress();
  if (inline) {
    return (
      <span className="inline-flex items-center gap-1 text-accent-200">
        <Zap size={10} fill="currentColor" />
        {credit.sessionXp > 0 ? `${credit.sessionXp} نقطة` : 'نقاط تلقائية'}
      </span>
    );
  }
  return (
    <p className="truncate text-[10px] font-bold text-accent-200/90">
      <Zap size={11} className="ml-1 inline" fill="currentColor" />
      {credit.sessionXp > 0
        ? `${credit.sessionXp} نقطة في هذه الجلسة`
        : 'تُحتسب النقاط تلقائياً'}
      {credit.pendingSeconds >= 1 && (
        <span className="mr-1 text-white/45">· جارٍ الاحتساب…</span>
      )}
    </p>
  );
}

const RailButton = memo(function RailButton({
  icon: Icon,
  label,
  ariaLabel,
  active = false,
  tiktok = false,
  compact = false,
  onClick,
}: {
  icon: typeof Zap;
  label: string;
  ariaLabel?: string;
  active?: boolean;
  tiktok?: boolean;
  compact?: boolean;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={ariaLabel ?? label}
      title={ariaLabel ?? label}
      className="group flex flex-col items-center gap-0.5"
    >
      <span
        className={`flex items-center justify-center rounded-full transition-all group-hover:scale-105 group-active:scale-95 ${
          tiktok
            ? `h-10 w-10 drop-shadow-[0_2px_8px_rgba(0,0,0,0.85)] ${
                active ? 'bg-primary-500/85 text-white' : 'bg-black/25 text-white'
              }`
            : `h-9 w-9 border shadow-lg backdrop-blur-md sm:h-10 sm:w-10 ${
                active
                  ? 'border-primary-300/60 bg-primary-500/80 text-white group-hover:bg-primary-500'
                  : 'border-white/15 bg-white/10 text-white/85 group-hover:bg-white/20'
              }`
        }`}
      >
        <Icon size={tiktok ? 20 : 16} />
      </span>
      {!compact && (
        <span
          className={`whitespace-nowrap font-bold ${
            tiktok
              ? 'text-[10px] text-white/90 drop-shadow-[0_1px_4px_rgba(0,0,0,0.9)]'
              : 'text-[9px] text-white/65 group-hover:text-white/90'
          }`}
        >
          {label}
        </span>
      )}
    </button>
  );
});
