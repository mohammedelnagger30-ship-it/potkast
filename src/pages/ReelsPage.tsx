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
  Heart,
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
  WifiOff,
} from 'lucide-react';
import {
  useVideoPlayer,
  useVideoProgress,
  type PlayableVideo,
  type StageFit,
} from '@/context/VideoPlayerContext';
import { useAuth } from '@/context/AuthContext';
import { useTheme } from '@/context/ThemeContext';
import { isNativeApp } from '@/lib/platform';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { formatTime } from '@/types/podcast';
import { loadReelsFeed, REEL_TOPICS, type ReelTopicId } from '@/lib/reelsFeed';
import { loadYouTubeApi } from '@/lib/youtubeApi';

type TopicFilter = 'all' | 'saved' | ReelTopicId;

const SAVED_REELS_KEY = 'sada:saved-reels:v1';
const LIKED_REELS_KEY = 'sada:liked-reels:v1';
const REELS_SETTINGS_KEY = 'sada:reels-settings:v1';
const SPEED_OPTIONS = [1, 1.25, 1.5, 2, 0.75] as const;

const thumbnailFor = (id: string) => `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;
const thumbnailBlurFor = (id: string) => `https://i.ytimg.com/vi/${id}/mqdefault.jpg`;

const shareBase =
  (import.meta.env.VITE_SITE_URL as string | undefined)?.replace(/\/$/, '') ||
  'https://potkast-iota.vercel.app';
const shareUrlFor = (id: string) => `${shareBase}/reels?v=${id}`;

function readStored(key: string, fallback: unknown): unknown {
  if (typeof localStorage === 'undefined') return fallback;
  try {
    const raw = localStorage.getItem(key);
    if (!raw) return fallback;
    return JSON.parse(raw);
  } catch {
    return fallback;
  }
}

function writeStored(key: string, value: unknown) {
  if (typeof localStorage === 'undefined') return;
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // private browsing / full storage: ignore
  }
}

function readSavedIds(): string[] {
  const raw = readStored(SAVED_REELS_KEY, []);
  return Array.isArray(raw) ? raw.filter((id): id is string => typeof id === 'string') : [];
}

function writeSavedIds(ids: string[]) {
  writeStored(SAVED_REELS_KEY, ids);
}

function readLikedIds(): string[] {
  const raw = readStored(LIKED_REELS_KEY, []);
  return Array.isArray(raw) ? raw.filter((id): id is string => typeof id === 'string') : [];
}

function writeLikedIds(ids: string[]) {
  writeStored(LIKED_REELS_KEY, ids);
}

function readReelsSettings() {
  const raw = readStored(REELS_SETTINGS_KEY, {});
  return raw as Partial<{
    stageFit: StageFit;
    playbackRate: number;
    volume: number;
    autoAdvance: boolean;
    hideHints: boolean;
  }> | undefined;
}

function writeReelsSettings(settings: Partial<Record<string, unknown>>) {
  const current = readReelsSettings() ?? {};
  writeStored(REELS_SETTINGS_KEY, { ...current, ...settings });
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
 * ريلز صدى — versión عالمية.
 * تجربة رأسية على غرار تيك توك للهواتف، وتجربة سينمائية للأجهزة الأكبر.
 *
 * تحسينات هذا الإصدار:
 * - تحميل مبكر لواجهة يوتيوب + تحميل مسبق agressif للصور والفيديوهات المجاورة.
 * - تأثير blur-up + لون سائد لكل فيديو، כך لا يظهر شاشة فارغة أبداً.
 * - واجهة Glassmorphism متقدمة، تدرجات لونية متحركة، وتفاعلات دقيقة (micro-interactions).
 * - زر إعجاب (like)، حفظ، مشاركة، شاشة كاملة، اختصارات لوحة مفاتيح، وتفضيلات محفوظة.
 * - عداد انتقال تلقائي، مؤشر جودة، ופניות ergonomic لكل يد.
 */
export default function ReelsPage() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { theme } = useTheme();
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

  /* ---------------- الحالة ---------------- */
  const [videos, setVideos] = useState<PlayableVideo[] | null>(null);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');
  const [reloadKey, setReloadKey] = useState(0);

  const [activeTopic, setActiveTopic] = useState<TopicFilter>('all');
  const [savedIds, setSavedIds] = useState<string[]>(readSavedIds);
  const [likedIds, setLikedIds] = useState<string[]>(readLikedIds);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [zenMode, setZenMode] = useState(false);
  const [shuffled, setShuffled] = useState(false);
  const [expandedTitle, setExpandedTitle] = useState(false);
  const [peekDir, setPeekDir] = useState<'next' | 'prev' | null>(null);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const [hideHints, setHideHints] = useState(() => readReelsSettings()?.hideHints === true);
  const [shareNote, setShareNote] = useState('');
  const [seekBadge, setSeekBadge] = useState<{ id: number; label: string; side: 'left' | 'right' } | null>(null);
  const [showHint, setShowHint] = useState(true);
  const [immersiveStart, setImmersiveStart] = useState(true);
  const [keyboardHelp, setKeyboardHelp] = useState(false);
  const [isCompactLandscape, setIsCompactLandscape] = useState(
    () => typeof window !== 'undefined' && window.innerWidth > window.innerHeight && window.innerHeight < 560,
  );
  const [isPortraitView, setIsPortraitView] = useState(
    () => typeof window !== 'undefined' && window.innerHeight > window.innerWidth,
  );
  const [isWideScreen, setIsWideScreen] = useState(
    () => typeof window !== 'undefined' && window.innerWidth >= 640,
  );
  /* ---------------- refs ---------------- */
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
  const swipeSurfaceRef = useRef<HTMLDivElement | null>(null);
  const headerRef = useRef<HTMLElement | null>(null);
  const panelRef = useRef<HTMLDivElement | null>(null);
  const hasVideo = Boolean(currentVideo);

  const isTikTokMobile = isPortraitView && !isWideScreen;
  const savedSet = useMemo(() => new Set(savedIds), [savedIds]);
  const likedSet = useMemo(() => new Set(likedIds), [likedIds]);
  const isLiked = Boolean(currentVideo && likedSet.has(currentVideo.id));
  const isSaved = Boolean(currentVideo && savedSet.has(currentVideo.id));

  useEffect(() => {
    if (!currentVideo?.id) return;
    setImmersiveStart(true);
    const timer = window.setTimeout(() => setImmersiveStart(false), 3500);
    return () => window.clearTimeout(timer);
  }, [currentVideo?.id]);

  /* ---------------- الأداء: تحميل مبكر ---------------- */
  useEffect(() => {
    const connections = [
      ['preconnect', 'https://i.ytimg.com'],
      ['preconnect', 'https://www.youtube.com'],
      ['preconnect', 'https://www.youtube-nocookie.com'],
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

    const apiPreload = document.createElement('link');
    apiPreload.rel = 'preload';
    apiPreload.as = 'script';
    apiPreload.href = 'https://www.youtube.com/iframe_api';
    document.head.appendChild(apiPreload);
    links.push(apiPreload);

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
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [reloadKey]);

  useEffect(() => {
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = previous;
    };
  }, []);

  // Keep Android system status/navigation bars dark while the immersive dark
  // Reels experience is active, and restore the user's app theme on exit.
  useEffect(() => {
    if (!isNativeApp) return undefined;
    const cap = (window as Window & {
      Capacitor?: {
        Plugins?: {
          SystemTheme?: { apply?: (opts: { dark: boolean; color: string }) => Promise<void> };
          SystemBars?: { setStyle?: (opts: { style: 'DARK' | 'LIGHT' }) => Promise<void> };
        };
      };
    }).Capacitor;
    if (cap?.Plugins?.SystemTheme?.apply) {
      void cap.Plugins.SystemTheme.apply({ dark: true, color: '#0A0A0A' }).catch(() => undefined);
    } else {
      void cap?.Plugins?.SystemBars?.setStyle?.({ style: 'DARK' })?.catch(() => undefined);
    }
    return () => {
      const dark = theme === 'dark';
      if (cap?.Plugins?.SystemTheme?.apply) {
        void cap.Plugins.SystemTheme.apply({
          dark,
          color: dark ? '#0A0A0A' : '#FAFAFA',
        }).catch(() => undefined);
      } else {
        void cap?.Plugins?.SystemBars?.setStyle?.({ style: dark ? 'DARK' : 'LIGHT' })?.catch(() => undefined);
      }
    };
  }, [theme]);

  /* استعادة السرعة المحفوظة من إعدادات الريلز */
  useEffect(() => {
    const stored = readReelsSettings();
    if (stored?.playbackRate && stored.playbackRate !== 1) setPlaybackRate(stored.playbackRate);
  }, [setPlaybackRate]);

  useLayoutEffect(() => {
    swipeYRef.current = 0;
    document.documentElement.style.setProperty('--reels-swipe-y', '0px');
    setPeekDir(null);
    setExpandedTitle(false);
  }, [currentVideo?.id]);

  /* ---------------- إعدادات المسرح ---------------- */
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
          '--reels-stage-left': '0px',
          '--reels-stage-top': '0px',
          '--reels-stage-center': `${Math.round(viewportH / 2)}px`,
          '--reels-stage-bottom': `${viewportH}px`,
        };
        for (const key of Object.keys(values)) root.style.setProperty(key, values[key]);
        return;
      }

      const headerH = zenMode ? 14 : headerRef.current?.offsetHeight ?? (compactLand ? 52 : 96);
      const panelH = zenMode ? 18 : panelRef.current?.offsetHeight ?? (compactLand ? 112 : portrait && !wide ? 156 : 196);
      const gap = compactLand ? 8 : 14;
      const region = Math.max(110, viewportH - headerH - panelH - gap);

      const sideReserve = zenMode ? 24 : viewportW >= 1024 ? 184 : wide ? 124 : 16;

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

      const roundedW = Math.round(stageW);
      const roundedH = Math.round(stageH);
      const center = headerH + gap / 2 + region / 2;
      const values: Record<string, string> = {
        '--reels-stage-w': `${roundedW}px`,
        '--reels-stage-h': `${roundedH}px`,
        '--reels-stage-left': `${Math.round((viewportW - roundedW) / 2)}px`,
        '--reels-stage-top': `${Math.round(center - roundedH / 2)}px`,
        '--reels-stage-center': `${Math.round(center)}px`,
        '--reels-stage-bottom': `${Math.round(center + roundedH / 2)}px`,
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
        '--reels-stage-left',
        '--reels-stage-top',
        '--reels-stage-center',
        '--reels-stage-bottom',
        '--reels-swipe-y',
      ].forEach((key) => root.style.removeProperty(key));
    };
  }, [hasVideo, stageFit, zenMode]);

  /* ---------------- تحميل مسبق agressif للصور المجاورة ---------------- */
  useEffect(() => {
    if (queue.length === 0) return;
    const targets = [queueIndex - 3, queueIndex - 2, queueIndex - 1, queueIndex + 1, queueIndex + 2, queueIndex + 3];
    for (const idx of targets) {
      const item = queue[idx];
      if (!item) continue;
      const img = new Image();
      img.referrerPolicy = 'no-referrer';
      img.decoding = 'async';
      img.loading = 'eager';
      img.fetchPriority = 'high';
      img.src = thumbnailFor(item.id);
    }
  }, [queue, queueIndex]);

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

  const showHintEffective = showHint && !hideHints && !zenMode;

  /* ---------------- helper callbacks ---------------- */
  const showNote = useCallback((message: string, duration = 2200) => {
    setShareNote(message);
    if (shareNoteTimerRef.current) window.clearTimeout(shareNoteTimerRef.current);
    shareNoteTimerRef.current = window.setTimeout(() => setShareNote(''), duration);
  }, []);

  const triggerSeek = useCallback((delta: number) => {
    skip(delta);
    const side: 'left' | 'right' = delta < 0 ? 'left' : 'right';
    const label = delta < 0 ? `${Math.abs(delta)}ث -` : `+ ${delta}ث`;
    setSeekBadge({ id: Date.now(), label, side });
    if (seekBadgeTimerRef.current) window.clearTimeout(seekBadgeTimerRef.current);
    seekBadgeTimerRef.current = window.setTimeout(() => setSeekBadge(null), 650);
  }, [skip]);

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
    setStageFit(nextFit);
    writeReelsSettings({ stageFit: nextFit });
    if (nextFit === 'contain') showNote('إطار كامل 16:9');
    else if (nextFit === 'balanced') showNote('عرض عمودي متوازن — اسحب أفقياً لضبط الكادر', 2600);
    else showNote('ملء الشاشة — اسحب أفقياً لضبط الكادر', 2600);
  }, [isPortraitView, setStageFit, showNote, stageFit]);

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

  const handleToggleLike = useCallback(() => {
    if (!currentVideo) return;
    setLikedIds((prev) => {
      const exists = prev.includes(currentVideo.id);
      const next = exists ? prev.filter((id) => id !== currentVideo.id) : [currentVideo.id, ...prev];
      writeLikedIds(next);
      showNote(exists ? 'تمت إزالة الإعجاب' : 'أعجبك المقطع');
      return next;
    });
  }, [currentVideo, showNote]);

  const handleCycleSpeed = useCallback(() => {
    const idx = SPEED_OPTIONS.indexOf(playbackRate as (typeof SPEED_OPTIONS)[number]);
    const next = SPEED_OPTIONS[(idx + 1) % SPEED_OPTIONS.length];
    setPlaybackRate(next);
    writeReelsSettings({ playbackRate: next });
    showNote(`السرعة ${next}x`, 1600);
  }, [playbackRate, setPlaybackRate, showNote]);

  const handleToggleFullscreen = useCallback(() => {
    const el = document.documentElement;
    if (!isFullscreen) {
      void el.requestFullscreen?.().catch(() => undefined);
      setIsFullscreen(true);
    } else {
      void document.exitFullscreen?.().catch(() => undefined);
      setIsFullscreen(false);
    }
  }, [isFullscreen]);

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
  const hasQueue = queue.length > 1;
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

  /* ---------------- لوحة المفاتيح ---------------- */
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
      } else if (event.key === 'F11') {
        event.preventDefault();
        handleToggleFullscreen();
      } else if (event.key === 'm' || event.key === 'M') {
        event.preventDefault();
        setVolume(volume > 0 ? 0 : 1);
      } else if (event.key === 'h' || event.key === 'H') {
        event.preventDefault();
        setZenMode((prev) => !prev);
      } else if (event.key === 's' || event.key === 'S') {
        event.preventDefault();
        handleToggleSave();
      } else if (event.key === 'l' || event.key === 'L') {
        event.preventDefault();
        handleToggleLike();
      } else if (event.key === 'q' || event.key === 'Q') {
        event.preventDefault();
        setDrawerOpen((prev) => !prev);
      } else if (event.key === '?') {
        event.preventDefault();
        setKeyboardHelp((prev) => !prev);
      } else if (event.key === 'Escape') {
        if (drawerOpen) closeDrawer();
        else if (zenMode) setZenMode(false);
        else if (isFullscreen) handleToggleFullscreen();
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
    handleToggleLike,
    playNext,
    playPrev,
    setVolume,
    togglePlay,
    triggerSeek,
    volume,
    zenMode,
    isFullscreen,
    handleToggleFullscreen,
  ]);

  useEffect(() => {
    const onBack = (event: Event) => {
      event.preventDefault();
      if (drawerOpen) closeDrawer();
      else if (zenMode) setZenMode(false);
      else if (keyboardHelp) setKeyboardHelp(false);
      else handleClose();
    };
    window.addEventListener('sada:back-button', onBack);
    return () => window.removeEventListener('sada:back-button', onBack);
  }, [closeDrawer, drawerOpen, handleClose, keyboardHelp, zenMode]);

  /* ------------- أحداث اللمس والسحب ------------ */
  const startGesture = useCallback((x: number, y: number) => {
    setImmersiveStart(false);
    pointerStartRef.current = { x, y, at: Date.now() };
    gestureModeRef.current = 'none';
    lastPanXRef.current = x;
    swipeYRef.current = 0;
  }, []);

  const moveGesture = useCallback(
    (x: number, y: number): 'none' | 'pan' | 'swipe' => {
      const start = pointerStartRef.current;
      if (!start) return 'none';
      const dx = x - start.x;
      const dy = y - start.y;

      if (gestureModeRef.current === 'none') {
        if (Math.abs(dx) < 8 && Math.abs(dy) < 8) return 'none';
        if (!hideHints) setShowHint(false);
        if (canPanStage && Math.abs(dx) > Math.abs(dy) * 1.15) {
          gestureModeRef.current = 'pan';
          lastPanXRef.current = x;
          return 'pan';
        }
        if (Math.abs(dy) >= Math.abs(dx)) {
          gestureModeRef.current = 'swipe';
          setPeekDir(dy < 0 ? 'next' : 'prev');
        }
      }

      if (gestureModeRef.current === 'pan') {
        panStage(x - lastPanXRef.current);
        lastPanXRef.current = x;
        return 'pan';
      }

      if (gestureModeRef.current === 'swipe') {
        const atTopEdge = dy > 0 && queueIndex <= 0;
        const atBottomEdge = dy < 0 && queueIndex >= queue.length - 1;
        const effectiveY = atTopEdge || atBottomEdge ? dy * 0.28 : dy;
        swipeYRef.current = effectiveY;
        document.documentElement.style.setProperty('--reels-swipe-y', `${Math.round(effectiveY)}px`);
        const nextDir: 'next' | 'prev' = dy < 0 ? 'next' : 'prev';
        setPeekDir((prev) => (prev === nextDir ? prev : nextDir));
        return 'swipe';
      }

      return gestureModeRef.current;
    },
    [canPanStage, panStage, queue.length, queueIndex, hideHints],
  );

  const endGesture = useCallback(
    (x: number, y: number, allowTap: boolean) => {
      const start = pointerStartRef.current;
      const gesture = gestureModeRef.current;
      pointerStartRef.current = null;
      gestureModeRef.current = 'none';

      if (gesture === 'swipe') {
        const elapsed = start ? Math.max(1, Date.now() - start.at) : 999;
        const dy = start ? y - start.y : swipeYRef.current;
        const isFastFlick = Math.abs(dy) > 22 && elapsed < 260;
        const shouldAdvance = Math.abs(dy) > 54 || isFastFlick;

        swipeYRef.current = 0;
        document.documentElement.style.setProperty('--reels-swipe-y', '0px');
        setPeekDir(null);

        if (shouldAdvance) {
          if (dy < 0) playNext();
          else playPrev();
        }
        return;
      }

      if (!start || gesture === 'pan' || !allowTap) return;

      const dx = x - start.x;
      const dy = y - start.y;
      if (Math.abs(dx) < 12 && Math.abs(dy) < 12) {
        const now = Date.now();
        const prev = lastTapRef.current;
        if (prev && now - prev.at < 260 && Math.abs(x - prev.x) < 90) {
          if (singleTapTimerRef.current) {
            window.clearTimeout(singleTapTimerRef.current);
            singleTapTimerRef.current = null;
          }
          lastTapRef.current = null;
          const forward = x >= window.innerWidth / 2;
          triggerSeek(forward ? 10 : -10);
          return;
        }
        lastTapRef.current = { at: now, x };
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

  // Use native non-passive touch listeners so Android WebView (including older
  // WebView 70 on Android 8.1) never intercepts vertical swipes or drops them
  // with pointercancel before touchend fires.
  useEffect(() => {
    const surface = swipeSurfaceRef.current;
    if (!surface) return undefined;

    const onTouchStart = (event: TouchEvent) => {
      if (event.touches.length !== 1) return;
      const t = event.touches[0];
      startGesture(t.clientX, t.clientY);
    };

    const onTouchMove = (event: TouchEvent) => {
      if (event.touches.length !== 1) return;
      const t = event.touches[0];
      const mode = moveGesture(t.clientX, t.clientY);
      if (mode !== 'none') {
        event.preventDefault();
      }
    };

    const onTouchEnd = (event: TouchEvent) => {
      const t = event.changedTouches[0];
      if (!t) {
        endGesture(0, 0, false);
        return;
      }
      endGesture(t.clientX, t.clientY, true);
    };

    const onTouchCancel = () => {
      endGesture(
        pointerStartRef.current?.x ?? 0,
        (pointerStartRef.current?.y ?? 0) + swipeYRef.current,
        false,
      );
    };

    surface.addEventListener('touchstart', onTouchStart, { passive: true });
    surface.addEventListener('touchmove', onTouchMove, { passive: false });
    surface.addEventListener('touchend', onTouchEnd, { passive: true });
    surface.addEventListener('touchcancel', onTouchCancel, { passive: true });
    return () => {
      surface.removeEventListener('touchstart', onTouchStart);
      surface.removeEventListener('touchmove', onTouchMove);
      surface.removeEventListener('touchend', onTouchEnd);
      surface.removeEventListener('touchcancel', onTouchCancel);
    };
  }, [endGesture, loadError, loading, moveGesture, startGesture]);

  const onPointerDown = useCallback((event: React.PointerEvent<HTMLDivElement>) => {
    if (event.pointerType === 'touch') return;
    startGesture(event.clientX, event.clientY);
    try {
      event.currentTarget.setPointerCapture(event.pointerId);
    } catch {
      // لا شيء
    }
  }, [startGesture]);

  const onPointerMove = useCallback(
    (event: React.PointerEvent<HTMLDivElement>) => {
      if (event.pointerType === 'touch') return;
      moveGesture(event.clientX, event.clientY);
    },
    [moveGesture],
  );

  const onPointerUp = useCallback(
    (event: React.PointerEvent<HTMLDivElement>) => {
      if (event.pointerType === 'touch') return;
      endGesture(event.clientX, event.clientY, true);
    },
    [endGesture],
  );

  const onPointerCancel = useCallback((event: React.PointerEvent<HTMLDivElement>) => {
    if (event.pointerType === 'touch') return;
    endGesture(
      pointerStartRef.current?.x ?? 0,
      (pointerStartRef.current?.y ?? 0) + swipeYRef.current,
      false,
    );
  }, [endGesture]);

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

  /* ------------- focus trap for drawer ------------- */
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

  /* ============================== حالات العرض ============================== */
  if (loading) {
    return (
      <div className="fixed inset-0 z-[95] flex flex-col items-center justify-center overflow-hidden bg-neutral-950 text-white">
        <div className="relative flex h-24 w-24 items-center justify-center rounded-[2rem] bg-gradient-to-br from-primary-500 via-accent-500 to-primary-600 shadow-[0_0_80px_-20px_rgba(16,185,129,0.7)]">
          <Sparkles size={34} className="text-white" />
        </div>
        <div className="relative text-center mt-10">
          <h1 className="font-display text-2xl font-extrabold tracking-tight">ريـلز صـدى</h1>
          <p className="mt-3 inline-flex items-center gap-2.5 text-xs text-white/60">
            <Loader2 size={13} className="animate-spin" />
            <span>نجهّز لك مقاطع مختارة…</span>
          </p>
        </div>
      </div>
    );
  }

  if (loadError) {
    return (
      <div className="fixed inset-0 z-[95] flex flex-col items-center justify-center gap-6 bg-neutral-950 px-6 text-center text-white">
        <div className="flex h-20 w-20 items-center justify-center rounded-[2rem] border border-white/10 bg-white/5 shadow-2xl">
          <WifiOff size={32} className="text-white/60" />
        </div>
        <h1 className="font-display text-lg font-extrabold">{loadError}</h1>
        <p className="max-w-sm text-sm text-white/50 leading-relaxed">
          يمكنك إعادة المحاولة أو تصفّح المقدمين من الصفحة الرئيسية.
        </p>
        <div className="flex flex-wrap items-center justify-center gap-3">
          <button
            type="button"
            onClick={() => setReloadKey((key) => key + 1)}
            className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-extrabold text-white shadow-[0_10px_30px_-10px_rgba(16,185,129,0.6)] hover:bg-primary-700 transition-all active:scale-95"
          >
            <RefreshCw size={16} />
            إعادة المحاولة
          </button>
          <button
            type="button"
            onClick={() => navigate('/hosts')}
            className="inline-flex items-center gap-2 rounded-xl border border-white/15 bg-white/10 px-5 py-3 text-sm font-extrabold text-white/90 hover:bg-white/15 hover:text-white transition-all active:scale-95"
          >
            تصفّح المقدمين
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="fixed inset-0 z-[95] select-none overflow-hidden bg-transparent text-white">
      {/* ================= معاينة المقطع التالي/السابق ================= */}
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
          <div
            className="absolute inset-0 h-full w-full bg-cover bg-center opacity-50"
            style={{ backgroundImage: `url(${thumbnailBlurFor(peekVideo.id)})` }}
          />
          <img
            src={thumbnailFor(peekVideo.id)}
            alt=""
            width={480}
            height={360}
            loading="eager"
            decoding="async"
            // @ts-expect-error -- fetchpriority is valid in modern browsers but
            // React 18's ImgHTMLAttributes only types the camelCase prop.
            fetchpriority="high"
            referrerPolicy="no-referrer"
            onLoad={(e) => {
              e.currentTarget.style.opacity = '1';
            }}
            className="relative h-full w-full object-cover opacity-0 transition-opacity duration-200"
          />
          <div className="absolute inset-0 bg-gradient-to-t from-black/95 via-black/20 to-black/60" />
          <div className="absolute inset-x-4 bottom-24 text-right pointer-events-none">
            <span className="inline-flex items-center gap-1.5 rounded-full border border-primary-400/40 bg-black/70 px-2.5 py-0.5 text-[9px] font-extrabold text-primary-200">
              <Sparkles size={10} className="text-primary-400" />
              {peekDir === 'prev' ? 'السابق' : 'التالي'}
            </span>
            <p className="mt-1.5 line-clamp-2 text-sm font-extrabold text-white [text-shadow:0_2px_8px_rgba(0,0,0,0.9)]">{peekVideo.title}</p>
            <p className="mt-1 text-xs font-bold text-white/75 [text-shadow:0_1px_6px_rgba(0,0,0,0.9)]">
              @{peekVideo.channelName}
            </p>
          </div>
          <div className="absolute inset-x-4 top-8 flex justify-between items-start pointer-events-none">
            <span className="rounded-full border border-white/20 bg-black/70 px-2 py-0.5 text-[9px] font-extrabold text-white/90">
              {peekDir === 'prev' ? queueIndex : queueIndex + 2}/{queue.length}
            </span>
          </div>
        </div>
      )}

      {/* ================= سطح التفاعل ================= */}
      <div
        ref={swipeSurfaceRef}
        role="presentation"
        className="absolute inset-0 z-10 cursor-pointer touch-none"
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerCancel}
        onWheel={onWheel}
      />

      {/* ================= الرأس ================= */}
      <header
        ref={headerRef}
        className={`pointer-events-none absolute inset-x-0 top-0 z-30 transition-opacity duration-200 ${
          isTikTokMobile
            ? 'bg-gradient-to-b from-black/70 via-black/20 to-transparent px-2.5 pb-2 pt-[calc(0.4rem+env(safe-area-inset-top))]'
            : `bg-gradient-to-b from-neutral-950/90 via-neutral-950/55 to-transparent px-4 pt-[calc(0.55rem+env(safe-area-inset-top))] sm:px-6 ${
                isCompactLandscape ? 'pb-3' : 'pb-6'
              }`
        } ${zenMode ? 'pointer-events-none opacity-0' : 'opacity-100'}`}
      >
        <div className="flex items-center justify-between gap-2">
          <div className="pointer-events-auto flex items-center gap-2">
            <button
              type="button"
              onClick={handleClose}
              className={`flex shrink-0 items-center justify-center rounded-full transition-all active:scale-95 ${
                isTikTokMobile
                  ? 'bg-black/55 text-white shadow-lg hover:bg-black/70'
                  : 'border border-white/20 bg-neutral-950/75 text-white/90 hover:bg-neutral-900 shadow-lg'
              }`}
              style={{ width: '44px', height: '44px' }}
              aria-label="إغلاق الريلز"
              title="إغلاق"
            >
              <X style={{ width: 'clamp(16px, 2vw, 18px)', height: 'clamp(16px, 2vw, 18px)' }} />
            </button>
            {!isTikTokMobile && !immersiveStart && (
              <div className="leading-tight">
                <p className="flex items-center gap-1.5 font-display text-sm font-extrabold tracking-tight">
                  ريلز صدى
                  <span className="inline-flex items-center gap-1.5 rounded-full bg-neutral-900/80 px-2 py-0.5 text-[9px] font-bold text-white/85">
                    <span className="h-1.5 w-1.5 rounded-full bg-primary-400" />
                    مباشر
                  </span>
                </p>
                {!isCompactLandscape && (
                  <p className="mt-0.5 text-[10px] text-white/60 tracking-wide">
                    اسحب للتنقل · انقر مرتين للتقديم 10ث · {isLiked ? '❤' : 'L'} للإعجاب
                  </p>
                )}
              </div>
            )}
          </div>

          {isTikTokMobile && showHintEffective && !immersiveStart && (
            <div className="pointer-events-auto flex min-w-0 flex-1 items-center gap-2 overflow-x-auto px-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
              <TopicPill active={activeTopic === 'all'} label="لك" onClick={() => handleSelectTopic('all')} />
              <TopicPill
                active={activeTopic === 'saved'}
                label={savedIds.length > 0 ? `المحفوظة (${savedIds.length})` : 'المحفوظة'}
                onClick={() => handleSelectTopic('saved')}
              />
              {availableTopics.map((topic) => (
                <TopicPill
                  key={topic.id}
                  active={activeTopic === topic.id}
                  label={topic.label}
                  onClick={() => handleSelectTopic(topic.id)}
                />
              ))}
            </div>
          )}

          <div className="pointer-events-auto flex items-center gap-1 sm:gap-2 min-w-0">
            {user ? (
              <ReelsHeaderCredit compact={isTikTokMobile} />
            ) : !isTikTokMobile ? (
              <Link
                to="/auth"
                className="flex items-center justify-center gap-[clamp(3px,0.5vw,6px)] rounded-full border border-white/20 bg-neutral-950/75 font-extrabold text-white/90 transition-all hover:bg-neutral-900 active:scale-95 whitespace-nowrap"
                style={{ height: '44px', paddingInline: '12px', fontSize: '11px' }}
              >
                <LogIn className="shrink-0" style={{ width: 'clamp(13px, 1.5vw, 15px)', height: 'clamp(13px, 1.5vw, 15px)' }} />
                <span className="leading-none">تسجيل الدخول</span>
              </Link>
            ) : null}

            {!isTikTokMobile && !immersiveStart && (
              <button
                type="button"
                onClick={handleShuffle}
                className={`flex shrink-0 items-center justify-center rounded-full border transition-all active:scale-95 ${
                  shuffled
                    ? 'border-primary-400/70 bg-gradient-to-br from-primary-500 to-accent-500 text-white shadow-[0_0_25px_rgba(16,185,129,0.5)]'
                    : 'border-white/20 bg-neutral-950/75 text-white/90 hover:bg-neutral-900'
                }`}
                style={{ width: '44px', height: '44px' }}
                aria-label="ترتيب عشوائي"
                title="ترتيب عشوائي"
              >
                <Shuffle className="transition-transform duration-300 hover:rotate-90" style={{ width: 'clamp(14px, 1.7vw, 16px)', height: 'clamp(14px, 1.7vw, 16px)' }} />
              </button>
            )}

            <button
              type="button"
              ref={drawerTriggerRef}
              onClick={() => setDrawerOpen(true)}
              className={`flex items-center justify-center gap-[clamp(3px,0.5vw,6px)] rounded-full font-extrabold transition-all active:scale-95 whitespace-nowrap ${
                isTikTokMobile
                  ? 'bg-black/55 text-white shadow-lg hover:bg-black/70'
                  : 'border border-white/20 bg-neutral-950/75 text-white/90 hover:bg-neutral-900'
              }`}
              style={{ height: '44px', paddingInline: '12px', fontSize: '11px' }}
              aria-label="القائمة والإعدادات"
              title="القائمة والإعدادات"
            >
              <ListVideo className="shrink-0" style={{ width: 'clamp(14px, 1.7vw, 17px)', height: 'clamp(14px, 1.7vw, 17px)' }} />
              <span className="leading-none">القائمة</span>
            </button>

            <button
              type="button"
              onClick={handleAudioOnly}
              className={`flex items-center justify-center gap-[clamp(3px,0.5vw,6px)] rounded-full font-extrabold transition-all active:scale-95 whitespace-nowrap ${
                isTikTokMobile
                  ? 'bg-black/55 text-white shadow-lg hover:bg-black/70'
                  : 'border border-white/20 bg-neutral-950/75 text-white/90 hover:bg-neutral-900'
              }`}
              style={{ height: '44px', paddingInline: '12px', fontSize: '11px' }}
              aria-label="صوت فقط"
              title="صوت فقط"
            >
              <Headphones className="shrink-0" style={{ width: 'clamp(14px, 1.7vw, 17px)', height: 'clamp(14px, 1.7vw, 17px)' }} />
              <span className="leading-none">صوت فقط</span>
            </button>
          </div>
        </div>

        {!isTikTokMobile && !isCompactLandscape && !immersiveStart && (
          <div className="pointer-events-auto mt-3 flex items-center gap-1 overflow-x-auto pb-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
            <TopicChip active={activeTopic === 'all'} label="الكل" onClick={() => handleSelectTopic('all')} />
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

      {zenMode && (
        <button
          type="button"
          onClick={() => setZenMode(false)}
          className="absolute left-3 top-[calc(0.75rem+env(safe-area-inset-top))] z-40 inline-flex items-center gap-1.5 rounded-full border border-white/25 bg-neutral-950/90 px-3 py-1.5 text-[11px] font-extrabold text-white/90 shadow-xl transition-all hover:bg-neutral-900 active:scale-95"
        >
          <Eye size={14} />
          إظهار التحكم
        </button>
      )}

      {/* ================= حالة المحفوظات الفارغة ================= */}
      {activeTopic === 'saved' && filteredVideos.length === 0 && (
        <div className="absolute inset-0 z-30 flex flex-col items-center justify-center gap-4 bg-neutral-950/95 px-6 text-center">
          <div className="flex h-16 w-16 items-center justify-center rounded-[2rem] bg-white/5 border border-white/10 text-primary-300 shadow-xl">
            <Bookmark size={26} />
          </div>
          <h3 className="font-extrabold">لا توجد مقاطع محفوظة بعد</h3>
          <p className="max-w-xs text-xs text-white/60 leading-relaxed">
            اضغط على أيقونة الحفظ بجانب أي فيديو لتجميع مقاطعك المفضلة هنا.
          </p>
          <button
            type="button"
            onClick={() => handleSelectTopic('all')}
            className="mt-3 rounded-xl bg-primary-600 px-5 py-2.5 text-xs font-extrabold text-white shadow-[0_10px_25px_-5px_rgba(16,185,129,0.4)] hover:bg-primary-700 transition-colors active:scale-95"
          >
            عرض كل المقاطع
          </button>
        </div>
      )}

      {/* ================= حالة التوقف ================= */}
      {!currentVideo && !(activeTopic === 'saved' && filteredVideos.length === 0) && (
        <div className="absolute inset-0 z-20 flex flex-col items-center justify-center gap-4 px-6 text-center">
          <div className="flex h-[4.5rem] w-[4.5rem] items-center justify-center rounded-full bg-white/5 border border-white/10 shadow-xl">
            <Play size={32} className="text-primary-400" />
          </div>
          <h3 className="font-bold text-white/80">الفيديو متوقف الآن</h3>
          <button
            type="button"
            onClick={restart}
            className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-extrabold text-white shadow-[0_20px_40px_-10px_rgba(16,185,129,0.5)] hover:bg-primary-700 transition-all active:scale-95"
          >
            <Play size={18} fill="currentColor" />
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
          {/* ================= مؤشر وسط الشاشة ================= */}
          <div
            className="pointer-events-none absolute inset-x-0 z-20 flex -translate-y-1/2 items-center justify-center"
            style={{ top: stageFit === 'fill' ? '50%' : 'var(--reels-stage-center, 42%)' }}
          >
            {seekBadge ? (
              <span
                key={seekBadge.id}
                className="inline-flex items-center gap-2 rounded-full border border-white/25 bg-neutral-950/90 px-4 py-2 text-sm font-extrabold text-white shadow-2xl animate-scale-in"
                dir="ltr"
              >
                {seekBadge.side === 'left' ? <RotateCcw size={17} /> : <RotateCw size={17} />}
                {seekBadge.label}
              </span>
            ) : error ? (
              <button
                type="button"
                onClick={() => playVideo(currentVideo, queue)}
                className="pointer-events-auto mx-6 flex max-w-sm items-center gap-2 rounded-2xl border border-white/10 bg-neutral-950/95 px-4 py-3 text-xs font-bold text-white shadow-xl transition-all hover:bg-neutral-900 active:scale-95"
              >
                <RefreshCw size={17} />
                {error}
              </button>
            ) : !isReady || (isBuffering && !isPlaying) ? (
              <span className="flex items-center gap-2.5 rounded-full border border-white/10 bg-neutral-950/85 px-3.5 py-1.5 text-[11px] font-bold text-white/85 shadow-lg">
                <Loader2 size={13} className="animate-spin text-primary-400" />
                جارٍ تجهيز الفيديو…
              </span>
            ) : !isPlaying ? (
              <button
                type="button"
                onClick={togglePlay}
                className={`pointer-events-auto flex items-center justify-center rounded-full shadow-2xl transition-all hover:scale-105 active:scale-95 ${
                  isTikTokMobile
                    ? 'h-[4.5rem] w-[4.5rem] bg-black/70 text-white/95'
                    : 'h-[4.25rem] w-[4.25rem] bg-white text-neutral-900 shadow-[0_20px_40px_-10px_rgba(0,0,0,0.3)]'
                }`}
                aria-label="تشغيل الفيديو"
              >
                <Play size={32} fill="currentColor" className="mr-1" />
              </button>
            ) : null}
          </div>

          {/* ================= تلميح السحب ================= */}
          {showHintEffective && !immersiveStart && !error && !isCompactLandscape && (
            <div
              className="pointer-events-none absolute inset-x-0 z-20 flex flex-col items-center gap-1.5 text-white/75 animate-fade-in"
              style={{
                top: isTikTokMobile
                  ? 'calc(4.8rem + env(safe-area-inset-top))'
                  : stageFit === 'fill'
                    ? 'calc(50% + 84px)'
                    : 'calc(var(--reels-stage-bottom, 58%) + 12px)',
              }}
            >
              {!isTikTokMobile && <ArrowUp size={17} className="text-white" />}
              <span className="rounded-full border border-white/20 bg-black/65 px-3 py-0.5 text-[10px] font-bold">
                {canPanStage ? 'اسحب للأعلى للمقطع التالي · اسحب أفقياً لضبط الكادر' : 'اسحب للأعلى للمقطع التالي'}
              </span>
            </div>
          )}

          <ReelsRewardToast />

          {shareNote && (
            <div className="pointer-events-none absolute inset-x-0 top-[calc(6.2rem+env(safe-area-inset-top))] z-40 flex justify-center">
              <span className="rounded-full border border-white/20 bg-neutral-900/95 px-4 py-2 text-xs font-extrabold text-white shadow-xl animate-scale-in">
                {shareNote}
              </span>
            </div>
          )}

          {/* Action rail */}
          {!zenMode && !immersiveStart && (
            <>
              <div
                className={`absolute z-30 flex flex-col items-center ${isTikTokMobile ? 'right-2 gap-2' : `w-[clamp(64px,7vw,78px)] -translate-y-1/2 ${isCompactLandscape ? 'gap-1' : 'gap-2.5'}`} ${!isTikTokMobile ? `${isCompactLandscape ? 'max-h-[calc(100dvh-7rem)]' : 'max-h-[calc(100dvh-8rem)]'} overflow-y-auto overflow-x-visible [scrollbar-width:none] [&::-webkit-scrollbar]:hidden py-1 px-0.5` : ''}`}
                style={isTikTokMobile
                  ? { bottom: 'calc(9.2rem + env(safe-area-inset-bottom))' }
                  : { top: '50%', left: 'clamp(10px, 1.8vw, 28px)' }}
              >
                {channelLink && (
                  <Link to={channelLink} onClick={handleOpenChannel} className="group relative mb-0.5 flex flex-col items-center" aria-label={`افتح قناة ${currentVideo.channelName}`}>
                    <span className="flex items-center justify-center rounded-full border-2 border-white/90 bg-gradient-to-br from-primary-500 via-accent-400 to-primary-600 font-extrabold text-white shadow-[0_8px_24px_rgba(0,0,0,0.45)] transition-all group-hover:scale-105 active:scale-95" style={{ width: isCompactLandscape ? 30 : 'clamp(42px, 5.6vw, 50px)', height: isCompactLandscape ? 30 : 'clamp(42px, 5.6vw, 50px)', fontSize: isCompactLandscape ? 12 : 'clamp(14px, 1.8vw, 18px)' }}>
                      {channelInitial}
                    </span>
                    <span className="absolute -bottom-1 flex items-center justify-center rounded-full bg-primary-500 text-white ring-2 ring-black/70 shadow" style={{ width: isCompactLandscape ? 13 : 'clamp(16px, 2.2vw, 18px)', height: isCompactLandscape ? 13 : 'clamp(16px, 2.2vw, 18px)' }}>
                      <Plus strokeWidth={3} style={{ width: isCompactLandscape ? 7 : 'clamp(9px, 1.2vw, 11px)', height: isCompactLandscape ? 7 : 'clamp(9px, 1.2vw, 11px)' }} />
                    </span>
                  </Link>
                )}

                <RailButton icon={Heart} filled={isLiked} label={isLiked ? 'أعجبك' : 'إعجاب'} active={isLiked} tiktok={isTikTokMobile} compact={isCompactLandscape} onClick={handleToggleLike} />
                <RailButton icon={Bookmark} filled={isSaved} label={isSaved ? 'محفوظ' : 'حفظ'} active={isSaved} tiktok={isTikTokMobile} compact={isCompactLandscape} onClick={handleToggleSave} />
                <RailButton icon={Share2} label="مشاركة" tiktok={isTikTokMobile} compact={isCompactLandscape} onClick={() => void handleShare()} />

                <button type="button" onClick={handleCycleSpeed} aria-label={`سرعة التشغيل ${playbackRate}x`} title="السرعة" className="group flex flex-col items-center gap-0.5">
                  <span className={`flex items-center justify-center rounded-full font-extrabold text-white transition-all group-hover:scale-105 group-active:scale-95 ${isTikTokMobile ? 'border border-white/15 bg-black/55 shadow-lg' : 'border border-white/20 bg-neutral-950/75 shadow-lg hover:bg-neutral-900'}`} style={{ width: isCompactLandscape ? 30 : isTikTokMobile ? 'clamp(40px, 5.2vw, 44px)' : 'clamp(38px, 4.4vw, 44px)', height: isCompactLandscape ? 30 : isTikTokMobile ? 'clamp(40px, 5.2vw, 44px)' : 'clamp(38px, 4.4vw, 44px)', fontSize: isCompactLandscape ? 9 : 'clamp(10px, 1.2vw, 11px)' }}>
                    {playbackRate}x
                  </span>
                  {!isCompactLandscape && <span className={`whitespace-nowrap font-bold ${isTikTokMobile ? 'text-white/95 [text-shadow:0_1px_4px_rgba(0,0,0,0.9)]' : 'text-white/65 group-hover:text-white/90'}`} style={{ fontSize: 'clamp(9px, 1vw, 10px)' }}>السرعة</span>}
                </button>

                <RailButton icon={volume > 0 ? Volume2 : VolumeX} label={volume > 0 ? 'الصوت' : 'صامت'} tiktok={isTikTokMobile} compact={isCompactLandscape} onClick={() => setVolume(volume > 0 ? 0 : 1)} />
                {!isTikTokMobile && <RailButton icon={FitIcon} label={fitLabel(stageFit)} ariaLabel="بدّل ملء/احتواء الفيديو" active={stageFit !== 'contain'} tiktok={false} compact={isCompactLandscape} onClick={handleToggleFit} />}
                {!isTikTokMobile && !isCompactLandscape && <RailButton icon={EyeOff} label="إخفِ" ariaLabel="إخفاء واجهة المشغل" onClick={() => setZenMode(true)} />}
                {!isNativeApp && !isTikTokMobile && !isCompactLandscape && <RailButton icon={isFullscreen ? Minimize2 : Maximize2} label={isFullscreen ? 'تصغير' : 'ملء الشاشة'} ariaLabel="ملء الشاشة" onClick={handleToggleFullscreen} />}
              </div>

              {/* Desktop nav arrows */}
              {!isTikTokMobile && (
                <div className="pointer-events-auto absolute top-1/2 z-30 hidden -translate-y-1/2 flex-col gap-2.5 lg:flex" style={{ top: '50%', right: 'clamp(10px, 1.8vw, 28px)' }}>
                  <button type="button" onClick={playPrev} disabled={!hasQueue} className="flex h-11 w-11 items-center justify-center rounded-full border border-white/20 bg-neutral-950/75 text-white/90 shadow-lg transition-all hover:bg-neutral-900 hover:scale-105 disabled:opacity-20 disabled:cursor-not-allowed active:scale-95" aria-label="الفيديو السابق"><ArrowUp size={18} /></button>
                  <button type="button" onClick={playNext} disabled={!hasQueue} className="flex h-11 w-11 items-center justify-center rounded-full border border-white/20 bg-neutral-950/75 text-white/90 shadow-lg transition-all hover:bg-neutral-900 hover:scale-105 disabled:opacity-20 disabled:cursor-not-allowed active:scale-95" aria-label="الفيديو التالي"><ArrowDown size={18} /></button>
                </div>
              )}

              {/* Video info / controls */}
              {isTikTokMobile ? (
                <div ref={panelRef} className={`pointer-events-none absolute inset-x-0 bottom-0 z-20 ${immersiveStart ? 'hidden' : ''}`}>
                  <div className="bg-gradient-to-t from-black via-black/85 to-transparent px-3 pb-[calc(0.4rem+env(safe-area-inset-bottom))] pt-28">
                    <div className="pointer-events-auto pr-[5rem]">
                      <div className="flex items-center gap-2 min-w-0">
                        {channelLink ? (
                          <Link to={channelLink} onClick={handleOpenChannel} className="min-w-0 max-w-[68%] truncate text-[13px] font-extrabold text-white [text-shadow:0_2px_8px_rgba(0,0,0,0.95)]">@{currentVideo.channelName}</Link>
                        ) : (
                          <span className="min-w-0 max-w-[68%] truncate text-[13px] font-extrabold text-white [text-shadow:0_2px_8px_rgba(0,0,0,0.95)]">@{currentVideo.channelName}</span>
                        )}
                        <span className="shrink-0 rounded-full bg-black/55 px-2 py-0.5 text-[10px] font-bold tabular-nums text-white/85">{queueIndex + 1}/{queue.length}</span>
                      </div>

                      <button type="button" onClick={() => setExpandedTitle((prev) => !prev)} dir="auto" className={`mt-2 block w-full text-right text-[14px] font-bold leading-[1.55] text-white [text-shadow:0_2px_8px_rgba(0,0,0,0.95)] ${expandedTitle ? '' : 'line-clamp-2'}`}>
                        {currentVideo.title}
                      </button>

                      <div className="mt-2 flex min-w-0 items-center gap-1.5 overflow-x-auto whitespace-nowrap text-[10px] font-semibold text-white/80 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
                        {currentTopicLabel && <span className="shrink-0 rounded-full border border-white/15 bg-black/55 px-2 py-0.5 text-[9px] font-bold text-white/90">{currentTopicLabel}</span>}
                        <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-black/55 px-2 py-0.5"><ReelsDurationLabel /></span>
                        <span className="shrink-0">
                          {user ? <ReelsSessionCredit inline /> : (
                            <Link to="/auth" className="inline-flex items-center gap-1 rounded-full bg-accent-500/15 px-2 py-0.5 text-accent-300">
                              <Zap size={10} fill="currentColor" />
                              <span>سجّل دقائقك</span>
                            </Link>
                          )}
                        </span>
                      </div>
                    </div>
                    <div className="pointer-events-auto mt-2.5"><TikTokProgressBar seek={seek} /></div>
                  </div>
                </div>
              ) : (
                <div ref={panelRef} className={`absolute inset-x-0 bottom-0 z-20 bg-gradient-to-t from-neutral-950 via-neutral-950/82 to-transparent px-4 pb-[calc(0.9rem+env(safe-area-inset-bottom))] pt-16 sm:px-8 ${immersiveStart ? 'hidden' : ''}`}>
                  <div className="mx-auto max-w-3xl">
                    <div className="flex flex-wrap items-center gap-2">
                      {channelLink ? <Link to={channelLink} onClick={handleOpenChannel} className="truncate text-xs font-extrabold text-primary-300 hover:text-primary-200 transition-colors">{currentVideo.channelName}</Link> : <span className="truncate text-xs font-extrabold text-primary-300">{currentVideo.channelName}</span>}
                      {currentTopicLabel && <span className="rounded-full bg-primary-500/20 px-2 py-0.5 text-[9px] font-bold text-primary-200">{currentTopicLabel}</span>}
                      <span className="rounded-full bg-white/10 px-2 py-0.5 text-[9px] font-bold tabular-nums text-white/70">{queueIndex + 1} / {queue.length}</span>
                    </div>
                    <h1 dir="auto" className={`mt-2 font-extrabold leading-snug text-white [text-shadow:0_1px_6px_rgba(0,0,0,0.85)] ${isCompactLandscape ? 'line-clamp-1 text-sm' : 'line-clamp-2 text-[15px] sm:text-lg'}`}>{currentVideo.title}</h1>
                    {!isCompactLandscape && (
                      <div className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-semibold text-white/60">
                        <ReelsDurationLabel />
                        <span className="inline-flex items-center gap-1 text-accent-300/90"><Zap size={11} fill="currentColor" />دقائقك بتتحسب وأنت بتتفرج</span>
                      </div>
                    )}
                    <ReelsProgressSlider seek={seek} compact={isCompactLandscape} />
                    <div className="mt-2 flex items-center justify-between gap-3">
                      <div className="flex items-center gap-1">
                        <button type="button" onClick={() => triggerSeek(-10)} className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-all hover:bg-white/10 hover:text-white active:scale-95" aria-label="رجوع 10 ثوانٍ"><RotateCcw size={17} /></button>
                        <button type="button" onClick={playPrev} disabled={!hasQueue} className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-all hover:bg-white/10 hover:text-white disabled:opacity-25 active:scale-95" aria-label="الفيديو السابق"><ArrowUp size={19} /></button>
                        <button type="button" onClick={togglePlay} className={`flex items-center justify-center rounded-full bg-white text-neutral-900 shadow-xl transition-all hover:scale-105 active:scale-95 ${isCompactLandscape ? 'h-11 w-11' : 'h-[3.25rem] w-[3.25rem] sm:h-14 sm:w-14'}`} aria-label={isPlaying ? 'إيقاف مؤقت' : 'تشغيل'}>
                          {isBuffering ? <Loader2 size={22} className="animate-spin" /> : isPlaying ? <Pause size={22} fill="currentColor" /> : <Play size={22} fill="currentColor" className="mr-0.5" />}
                        </button>
                        <button type="button" onClick={playNext} disabled={!hasQueue} className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-all hover:bg-white/10 hover:text-white disabled:opacity-25 active:scale-95" aria-label="الفيديو التالي"><ArrowDown size={19} /></button>
                        <button type="button" onClick={() => triggerSeek(10)} className="flex h-10 w-10 items-center justify-center rounded-full text-white/80 transition-all hover:bg-white/10 hover:text-white active:scale-95" aria-label="تقديم 10 ثوانٍ"><RotateCw size={17} /></button>
                      </div>
                      <div className="min-w-0 text-left" dir="rtl">
                        {user ? <ReelsSessionCredit /> : (
                          <Link to="/auth" className="inline-flex items-center gap-1.5 rounded-full border border-accent-400/40 bg-accent-500/20 px-3 py-1.5 text-[10px] font-extrabold text-accent-200 transition-all hover:bg-accent-500/30 active:scale-95">
                            <Zap size={12} fill="currentColor" />سجّل دخولك لحساب الدقائق
                          </Link>
                        )}
                      </div>
                    </div>
                  </div>
                </div>
              )}
            </>
          )}
        </>
      )}
      {/* ================= القائمة المنسدلة ================= */}
      {drawerOpen && (
        <div
          className="fixed inset-0 z-50 flex items-end justify-center bg-black/80 sm:items-center sm:justify-start"
          onClick={closeDrawer}
        >
          <div
            ref={drawerRef}
            role="dialog"
            aria-modal="true"
            aria-labelledby="reels-drawer-title"
            className="flex max-h-[86vh] w-full flex-col overflow-hidden rounded-t-3xl border border-white/20 bg-neutral-950/95 text-white shadow-2xl sm:h-full sm:max-h-full sm:w-96 sm:rounded-none sm:rounded-l-3xl"
            onClick={(event) => event.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-white/10 px-5 py-4">
              <div>
                <h2 id="reels-drawer-title" className="font-display text-base font-extrabold tracking-tight">
                  قائمة المقاطع
                </h2>
                <p className="text-[11px] text-white/55">{queue.length} مقطع جاهز للتشغيل</p>
              </div>
              <button
                type="button"
                ref={drawerCloseRef}
                onClick={closeDrawer}
                className="flex h-9 w-9 items-center justify-center rounded-full bg-white/10 hover:bg-white/20 transition-all active:scale-95"
                aria-label="إغلاق القائمة"
              >
                <X size={16} className="text-white/90" />
              </button>
            </div>

            <div className="space-y-3 border-b border-white/10 px-5 py-3.5">
              <div>
                <p className="mb-2.5 text-[11px] font-extrabold text-white/65 tracking-wide">طريقة العرض والحجم</p>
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
                  className={`flex flex-1 items-center justify-between rounded-xl border px-3 py-2 text-xs font-extrabold transition-all ${
                    autoAdvance
                      ? 'border-primary-400/60 bg-gradient-to-br from-primary-500/30 to-accent-500/20 text-primary-100 shadow-[0_0_20px_rgba(16,185,129,0.3)]'
                      : 'border-white/15 bg-white/5 text-white/75 hover:bg-white/10 active:scale-95'
                  }`}
                >
                  <span>انتقال تلقائي</span>
                  <span className="text-[10px] font-extrabold">{autoAdvance ? 'مفعّل' : 'متوقف'}</span>
                </button>
                <button
                  type="button"
                  onClick={handleShuffle}
                  className={`inline-flex items-center gap-1.5 rounded-xl border px-3 py-2 text-xs font-extrabold transition-all ${
                    shuffled
                      ? 'border-primary-400/60 bg-gradient-to-br from-primary-500/30 to-accent-500/20 text-primary-100 shadow-[0_0_20px_rgba(16,185,129,0.3)]'
                      : 'border-white/15 bg-white/5 text-white/85 hover:bg-white/10 active:scale-95'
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
                  className="inline-flex items-center gap-1.5 rounded-xl border border-white/15 bg-white/5 px-3 py-2 text-xs font-extrabold text-white/85 transition-all hover:bg-white/10 hover:text-white active:scale-95"
                >
                  <EyeOff size={14} />
                  صفاء
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setHideHints(true);
                    writeReelsSettings({ hideHints: true });
                    closeDrawer();
                    setShowHint(false);
                  }}
                  className="inline-flex items-center gap-1.5 rounded-xl border border-white/15 bg-white/5 px-3 py-2 text-xs font-extrabold text-white/85 transition-all hover:bg-white/10 hover:text-white active:scale-95"
                >
                  <EyeOff size={14} className="opacity-50" />
                  إخفاء التلميحات
                </button>
              </div>
            </div>

            <div className="flex-1 space-y-1.5 overflow-y-auto p-3 pb-[calc(1rem+env(safe-area-inset-bottom))] [scrollbar-width:thin] [scrollbar-color:white/20_transparent]">
              {queue.map((item, idx) => {
                const active = currentVideo?.id === item.id;
                const itemLiked = likedSet.has(item.id);
                const itemSaved = savedSet.has(item.id);
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => {
                      playVideo(item, queue);
                      closeDrawer();
                    }}
                    className={`flex w-full items-center gap-3 rounded-2xl p-2.5 text-right transition-all ${
                      active
                        ? 'bg-gradient-to-r from-primary-500/20 to-accent-500/10 ring-1 ring-primary-400/50 shadow-[0_0_25px_rgba(16,185,129,0.15)]'
                        : 'hover:bg-white/5 hover:border-white/10 border border-transparent active:scale-[0.98]'
                    }`}
                  >
                    <div className="relative h-14 w-20 shrink-0 overflow-hidden rounded-xl bg-black border border-white/10">
                      <div
                        className="absolute inset-0 h-full w-full object-cover opacity-60 transition-opacity duration-300"
                        style={{ backgroundImage: `url(${thumbnailBlurFor(item.id)})` }}
                      />
                      <img
                        src={thumbnailFor(item.id)}
                        alt=""
                        width={320}
                        height={180}
                        loading="lazy"
                        decoding="async"
                        // @ts-expect-error -- fetchpriority is valid in modern
                        // browsers but React 18 types only the camelCase prop.
                        fetchpriority="low"
                        referrerPolicy="no-referrer"
                        className="h-full w-full object-cover opacity-0 transition-opacity duration-500"
                      />
                      <span className="absolute bottom-1.5 right-1.5 rounded bg-black/85 px-1.5 py-0.5 text-[9px] font-extrabold tabular-nums text-white/90">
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
                    <div className="flex items-center gap-1.5">
                      <LikeBadge active={itemLiked} small />
                      <SaveBadge active={itemSaved} small />
                    </div>
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      )}

      {/* ================= اختصارات لوحة المفاتيح ================= */}
      {keyboardHelp && (
        <div
          className="fixed inset-0 z-[100] flex items-center justify-center bg-black/85"
          onClick={() => setKeyboardHelp(false)}
        >
          <div
            className="relative z-[101] max-w-md rounded-2xl border border-white/20 bg-neutral-950/95 p-6 text-white shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <h3 className="font-extrabold mb-4">اختصارات لوحة المفاتيح</h3>
            <div className="space-y-2 text-sm">
              <div className="flex justify-between items-center">
                <span className="text-white/70">السهم الأعلى / الأسفل</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">التالي / السابق</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">السهم الأيمن / الأيسر</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">تقديم / رجوع 10ث</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">مسافة</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">تشغيل / إيقاف</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">F</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">تغيير عرض الفيديو</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">F11</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">شاشة كاملة</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">S</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">حفظ / إلغاء الحفظ</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">L</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">إعجاب / إلغاء الإعجاب</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">H</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">وضع التركيز (زين)</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">Q</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">فتح القائمة</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">?</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">عرض هذه القائمة</span>
              </div>
              <div className="flex justify-between items-center">
                <span className="text-white/70">Esc</span>
                <span className="bg-white/10 px-2 py-0.5 rounded text-[10px] font-bold">إغلاق / الخروج</span>
              </div>
            </div>
            <button
              type="button"
              onClick={() => setKeyboardHelp(false)}
              className="mt-5 w-full rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-extrabold text-white hover:bg-primary-700 transition-colors active:scale-95"
            >
              فهمت، شكراً
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

/* ============================== المكونات الفرعية ============================== */

function TopicPill({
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
      className={`relative min-h-9 shrink-0 px-3 py-1.5 rounded-xl text-xs font-extrabold whitespace-nowrap transition-all ${
        active
          ? 'bg-white text-neutral-950 shadow-[0_0_25px_rgba(255,255,255,0.3)]'
          : 'bg-white/5 text-white/65 hover:bg-white/10 hover:text-white border border-transparent hover:border-white/10 active:scale-95'
      }`}
    >
      {label}
      {active && (
        <span className="absolute inset-x-1.5 bottom-0 h-[2.5px] rounded-full bg-gradient-to-r from-primary-400 to-accent-400 shadow" />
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
      className={`shrink-0 rounded-full border px-3 py-1.5 text-[10px] font-extrabold transition-all ${
        active
          ? 'bg-white text-neutral-950 border-white shadow-[0_0_20px_rgba(255,255,255,0.25)] active:scale-95'
          : 'border-white/20 bg-neutral-900/75 text-white/85 hover:bg-neutral-800 hover:text-white hover:border-white/40 active:scale-95'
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
      className={`flex flex-col items-center rounded-xl border p-2 text-center transition-all ${
        active
          ? 'bg-gradient-to-b from-primary-500/30 to-accent-500/20 border-primary-400/60 text-white shadow-[0_0_30px_rgba(16,185,129,0.4)] active:scale-95'
          : 'border-white/15 bg-white/5 text-white/75 hover:bg-white/10 hover:border-white/30 active:scale-95'
      }`}
    >
      <span className="text-[10px] font-extrabold">{label}</span>
      <span className="mt-0.5 text-[8px] text-white/50">{hint}</span>
    </button>
  );
}

function ReelsHeaderCredit({ compact = false }: { compact?: boolean }) {
  const { credit } = useVideoProgress();
  return (
    <Link
      to="/progress"
      className={`flex items-center justify-center gap-[clamp(3px,0.5vw,6px)] rounded-full font-extrabold text-accent-300 transition-all active:scale-95 whitespace-nowrap ${
        compact
          ? 'bg-black/55 shadow-lg'
          : 'border border-accent-400/35 bg-neutral-950/75 shadow-lg hover:bg-neutral-900'
      }`}
      style={{ height: '44px', paddingInline: '12px', fontSize: '11px' }}
      title="شاهد دقائق التعلم الخاصة بك"
    >
      <Zap className="shrink-0 text-accent-200" fill="currentColor" style={{ width: 'clamp(12px, 1.4vw, 14px)', height: 'clamp(12px, 1.4vw, 14px)' }} />
      <span className="tabular-nums leading-none">{credit.totalMinutes} د</span>
    </Link>
  );
}

const ReelsRewardToast = memo(function ReelsRewardToast() {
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
      className="pointer-events-none absolute inset-x-0 top-[calc(6.2rem+env(safe-area-inset-top))] z-40 flex justify-center animate-reward-pop"
    >
      <span className="inline-flex items-center gap-1.5 rounded-full border border-accent-300/50 bg-gradient-to-br from-accent-500 to-accent-600 px-4 py-2 text-sm font-extrabold text-accent-contrast shadow-[0_0_50px_-10px_rgba(245,158,11,0.9)]">
        <Zap size={15} fill="currentColor" />
        +{award.xp} نقطة فيديو
      </span>
    </div>
  );
});

function ReelsDurationLabel() {
  const { duration } = useVideoProgress();
  return (
    <span className="inline-flex items-center gap-1.5">
      <Clock3 size={11} className="text-white/80" />
      {duration > 0 ? formatTime(duration) : '—'}
    </span>
  );
}

const ReelsSessionCredit = memo(function ReelsSessionCredit({ inline = false }: { inline?: boolean }) {
  const { credit } = useVideoProgress();
  if (inline) {
    return (
      <span className="inline-flex items-center gap-1 text-accent-300">
        <Zap size={10} fill="currentColor" />
        {credit.sessionXp > 0 ? `${credit.sessionXp} نقطة` : 'نقاط تلقائية'}
      </span>
    );
  }
  return (
    <p className="truncate text-[10px] font-bold text-accent-300/90">
      <Zap size={11} className="ml-1 inline" fill="currentColor" />
      {credit.sessionXp > 0
        ? `${credit.sessionXp} نقطة في هذه الجلسة`
        : 'تُحتسب النقاط تلقائياً'}
      {credit.pendingSeconds >= 1 && (
        <span className="mr-1 text-white/55">· جارٍ الاحتساب…</span>
      )}
    </p>
  );
});

function TikTokProgressBar({ seek }: { seek: (time: number) => void }) {
  const { currentTime, duration } = useVideoProgress();
  const [scrubbing, setScrubbing] = useState(false);
  const ratio = duration > 0 ? Math.min(1, Math.max(0, currentTime / duration)) : 0;

  return (
    <div>
      {scrubbing && (
        <div className="mb-2 flex items-center justify-between text-[10px] font-extrabold tabular-nums text-white [text-shadow:0_1px_6px_rgba(0,0,0,0.9)]" dir="ltr">
          <span className="text-white">{formatTime(currentTime)}</span>
          <span className="text-white/70">{duration > 0 ? formatTime(duration) : '--:--'}</span>
        </div>
      )}
      <div className={`relative w-full ${scrubbing ? 'h-3' : 'h-2'} flex items-center`} dir="ltr">
        <div className={`pointer-events-none relative w-full overflow-hidden rounded-full bg-white/25 ${scrubbing ? 'h-1.5' : 'h-[3px]'}`}>
          <div
            className="h-full w-full origin-left bg-white"
            style={{ transform: `scaleX(${ratio})` }}
          />
        </div>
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
          className="absolute inset-0 h-full w-full cursor-pointer opacity-0"
        />
      </div>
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
  const ratio = duration > 0 ? Math.min(1, Math.max(0, currentTime / duration)) : 0;
  return (
    <div className={compact ? 'mt-1' : 'mt-1.5'}>
      <div className="relative flex h-4 w-full items-center" dir="ltr">
        <div className="pointer-events-none relative h-1.5 w-full overflow-hidden rounded-full bg-white/20">
          <div
            className="h-full w-full origin-left bg-primary-400"
            style={{ transform: `scaleX(${ratio})` }}
          />
        </div>
        <input
          type="range"
          dir="ltr"
          min={0}
          max={duration || 1}
          step={1}
          value={Math.min(currentTime, duration || 1)}
          onChange={(event) => seek(Number(event.target.value))}
          aria-label="موضع الفيديو"
          className="absolute inset-0 h-full w-full cursor-pointer opacity-0"
        />
      </div>
      <div
        className="mt-0.5 flex items-center justify-between text-[10px] font-bold tabular-nums text-white/50"
        dir="ltr"
      >
        <span className="text-white/85">{formatTime(currentTime)}</span>
        <span>{duration > 0 ? formatTime(duration) : '--:--'}</span>
      </div>
    </div>
  );
}

function LikeBadge({
  active = false,
  onClick = () => undefined,
  small = false,
}: {
  active?: boolean;
  onClick?: () => void;
  small?: boolean;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex h-9 w-9 items-center justify-center rounded-full border transition-all ${
        active
          ? 'border-rose-500 bg-rose-500/20 text-rose-400 shadow-[0_0_20px_rgba(244,63,94,0.5)] active:scale-95'
          : 'border-white/15 bg-white/5 text-white/50 hover:bg-white/10 hover:text-white active:scale-95'
      }`}
      aria-label={active ? 'إلغاء الإعجاب' : 'إعجاب'}
    >
      <Heart size={small ? 14 : 18} fill="currentColor" />
    </button>
  );
}

function SaveBadge({
  active = false,
  onClick = () => undefined,
  small = false,
}: {
  active?: boolean;
  onClick?: () => void;
  small?: boolean;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex h-9 w-9 items-center justify-center rounded-full border transition-all ${
        active
          ? 'border-primary-500 bg-primary-500/20 text-primary-400 shadow-[0_0_20px_rgba(16,185,129,0.5)] active:scale-95'
          : 'border-white/15 bg-white/5 text-white/50 hover:bg-white/10 hover:text-white active:scale-95'
      }`}
      aria-label={active ? 'إلغاء الحفظ' : 'حفظ'}
    >
      <Bookmark size={small ? 14 : 18} fill="currentColor" />
    </button>
  );
}

const RailButton = memo(function RailButton({
  icon: Icon,
  label,
  ariaLabel,
  active = false,
  filled = false,
  tiktok = false,
  compact = false,
  onClick,
}: {
  icon: typeof Zap;
  label: string;
  ariaLabel?: string;
  active?: boolean;
  filled?: boolean;
  tiktok?: boolean;
  compact?: boolean;
  onClick: () => void;
}) {
  const size = compact ? 30 : tiktok ? 'clamp(40px, 5.2vw, 46px)' : 'clamp(36px, 4.4vw, 44px)';
  const iconSize = compact ? 14 : tiktok ? 'clamp(18px, 2.4vw, 22px)' : 'clamp(15px, 1.9vw, 18px)';
  const labelSize = tiktok ? 'clamp(9px, 1.1vw, 10px)' : 'clamp(8px, 1vw, 10px)';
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
            ? `shadow-lg ${
                filled || active
                  ? 'bg-gradient-to-br from-primary-500 via-accent-400 to-primary-600 text-white shadow-[0_0_24px_rgba(16,185,129,0.55)]'
                  : 'bg-black/55 text-white border border-white/15 hover:bg-black/70 active:scale-95'
              }`
            : `border shadow-xl ${
                filled || active
                  ? 'border-primary-400/70 bg-gradient-to-br from-primary-500/75 to-accent-500/65 text-white group-hover:bg-primary-500/85 active:scale-95'
                  : 'border-white/20 bg-neutral-950/75 text-white/90 group-hover:bg-neutral-900 group-hover:text-white active:scale-95'
              }`
        }`}
        style={{ width: size, height: size }}
      >
        <Icon className="text-white" style={{ width: iconSize, height: iconSize }} />
      </span>
      {!compact && (
        <span
          className={`whitespace-nowrap font-bold ${
            tiktok
              ? 'text-white/95 [text-shadow:0_1px_4px_rgba(0,0,0,0.9)]'
              : 'text-white/65 group-hover:text-white/90'
          }`}
          style={{ fontSize: labelSize }}
        >
          {label}
        </span>
      )}
    </button>
  );
});
