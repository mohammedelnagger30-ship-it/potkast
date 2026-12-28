import { Fragment, useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { useParams, useNavigate, useLocation, Link } from 'react-router-dom';
import {
  ArrowRight,
  Play,
  Pause,
  Heart,
  Clock,
  Mic,
  ChevronLeft,
  CheckCircle2,
  Bookmark,
  StickyNote,
  Trash2,
  ChevronDown,
  BadgeCheck,
  Headphones,
  Star,
  BookOpen,
  Video,
  Search,
  X,
} from 'lucide-react';
import { Layout } from '@/components/layout';
import { Badge, Button, Percent } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer, useAudioProgress } from '@/context/AudioPlayerContext';
import { DownloadButton, DownloadPodcastButton } from '@/components/DownloadButton';
import { useVideoPlayer } from '@/context/VideoPlayerContext';
import { youtubeIdForEpisode } from '@/lib/episodeYoutubeMap';
import { OptimizedImage } from '@/components/OptimizedImage';
import { hostPhotoUrl } from '@/lib/hostPhotos';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import { loadFirstEpisodeBatch } from '@/lib/podcastFeed';
import { canonicalHostSlug } from '@/lib/hostAliases';
import { byLatest, byOldest, byPlays, bySeries, episodeNumber, episodeSeason } from '@/lib/episodeOrder';
import { supabase } from '@/lib/supabase';
import { podcastLevelLabel } from '@/lib/podcastLevels';
import { matchesAnyArabicSearch } from '@/lib/arabicSearch';
import type { Podcast, Episode, ListeningHistory } from '@/types/podcast';
import type { EpisodeBookmark, EpisodeNote } from '@/types/features';
import {
  typeLabels,
  formatDuration,
  formatRelativeTime,
  formatCount,
} from '@/types/podcast';

const EPISODES_PER_PAGE = 40;

type EpisodeSort = 'latest' | 'oldest' | 'series' | 'plays';
type SeasonFilter = 'all' | 'unassigned' | number;

const episodeSortOptions: { value: EpisodeSort; label: string }[] = [
  { value: 'latest', label: 'الأحدث' },
  { value: 'series', label: 'الموسم والحلقة' },
  { value: 'oldest', label: 'الأقدم' },
  { value: 'plays', label: 'الأكثر استماعاً' },
];

// A small LRU of podcast pages makes revisits instant and keeps the last opened
// shows readable offline. Only the first batch is stored, never the whole show.
const DETAIL_CACHE_KEY = 'sada:podcast-detail-cache-v2';
const DETAIL_CACHE_LIMIT = 20;
const DETAIL_MAX_AGE_MS = 7 * 24 * 60 * 60 * 1000;

interface CachedDetail {
  podcast: Podcast;
  episodes: Episode[];
  usesHostFeed?: boolean;
  at: number;
}

function readDetailCache(id: string): CachedDetail | null {
  try {
    const all = JSON.parse(localStorage.getItem(DETAIL_CACHE_KEY) || '{}') as Record<string, CachedDetail>;
    const item = all[id];
    if (item && Date.now() - item.at < DETAIL_MAX_AGE_MS) return item;
  } catch {
    // Ignore a corrupted cache.
  }
  return null;
}

function writeDetailCache(
  id: string,
  podcast: Podcast,
  episodes: Episode[],
  usesHostFeed = false
) {
  try {
    const all = JSON.parse(localStorage.getItem(DETAIL_CACHE_KEY) || '{}') as Record<string, CachedDetail>;
    all[id] = { podcast, episodes: episodes.slice(0, 100), usesHostFeed, at: Date.now() };
    const keys = Object.keys(all);
    if (keys.length > DETAIL_CACHE_LIMIT) {
      keys
        .sort((a, b) => (all[a].at || 0) - (all[b].at || 0))
        .slice(0, keys.length - DETAIL_CACHE_LIMIT)
        .forEach((key) => { delete all[key]; });
    }
    localStorage.setItem(DETAIL_CACHE_KEY, JSON.stringify(all));
  } catch {
    // Storage is optional — the network result is already in memory.
  }
}

/** RSS descriptions often arrive as HTML; show clean text, never raw tags. */
function plainText(value: string | null | undefined): string {
  return String(value || '')
    .replace(/<br\s*\/?>/gi, ' ')
    .replace(/<\/(p|div|li|h\d)>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;|&#x27;/gi, "'")
    .replace(/&#(\d+);/g, (_, code: string) => String.fromCharCode(Number(code)))
    .replace(/\s+/g, ' ')
    .trim();
}

interface LearningPathPlaybackIntent {
  pathId: string;
  stepId: string;
  episodeId: string;
  nextStepId: string | null;
}

function getLearningPathPlaybackIntent(value: unknown): LearningPathPlaybackIntent | null {
  if (!value || typeof value !== 'object') return null;
  const intent = (value as { learningPathPlayback?: unknown }).learningPathPlayback;
  if (!intent || typeof intent !== 'object') return null;

  const playback = intent as {
    pathId?: unknown;
    stepId?: unknown;
    episodeId?: unknown;
    nextStepId?: unknown;
  };
  if (
    typeof playback.pathId !== 'string'
    || typeof playback.stepId !== 'string'
    || typeof playback.episodeId !== 'string'
    || !(typeof playback.nextStepId === 'string' || playback.nextStepId === null)
  ) return null;

  return {
    pathId: playback.pathId,
    stepId: playback.stepId,
    episodeId: playback.episodeId,
    nextStepId: playback.nextStepId,
  };
}

export default function PodcastDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const location = useLocation();
  const { user } = useAuth();
  const { currentEpisode, isPlaying, togglePlay, playEpisode } = useAudioPlayer();
  const { currentTime, duration } = useAudioProgress();
  const { playVideo, currentVideo } = useVideoPlayer();
  const pathIntent = useMemo(
    () => getLearningPathPlaybackIntent(location.state),
    [location.state]
  );
  const pathIntentKey = pathIntent
    ? `${pathIntent.pathId}:${pathIntent.stepId}:${pathIntent.episodeId}`
    : null;
  const autoStartedPathIntentRef = useRef<string | null>(null);
  const completingPathIntentRef = useRef<string | null>(null);

  const [podcast, setPodcast] = useState<Podcast | null>(null);
  const [episodes, setEpisodes] = useState<Episode[]>([]);
  const [usesHostFeed, setUsesHostFeed] = useState(false);
  const [isFavorited, setIsFavorited] = useState(false);
  const [favoriteEpisodeIds, setFavoriteEpisodeIds] = useState<Set<string>>(new Set());
  const [historyMap, setHistoryMap] = useState<Map<string, ListeningHistory>>(new Map());
  const [bookmarks, setBookmarks] = useState<EpisodeBookmark[]>([]);
  const [notes, setNotes] = useState<EpisodeNote[]>([]);
  const [expandedEp, setExpandedEp] = useState<string | null>(null);
  const [noteText, setNoteText] = useState('');
  const [bookmarkNote, setBookmarkNote] = useState('');
  const [bookmarkTime, setBookmarkTime] = useState('0:00');
  const [visibleEpisodes, setVisibleEpisodes] = useState(EPISODES_PER_PAGE);
  const [hasMoreServerEpisodes, setHasMoreServerEpisodes] = useState(false);
  const serverOffsetRef = useRef(100);
  const loadingMoreServerRef = useRef(false);
  const [loadingMoreEpisodes, setLoadingMoreEpisodes] = useState(false);
  const [episodeSort, setEpisodeSort] = useState<EpisodeSort>('series');
  const [episodeSearch, setEpisodeSearch] = useState('');
  const [seasonFilter, setSeasonFilter] = useState<SeasonFilter>('all');
  const [descExpanded, setDescExpanded] = useState(false);
  const [loading, setLoading] = useState(true);
  const [pathCompletionStatus, setPathCompletionStatus] = useState<'idle' | 'saving' | 'error'>('idle');
  const [pathCompletionError, setPathCompletionError] = useState<string | null>(null);

  useEffect(() => {
    if (!id) return;

    let cancelled = false;
    setEpisodeSearch('');
    setSeasonFilter('all');
    setEpisodeSort('series');
    setVisibleEpisodes(EPISODES_PER_PAGE);
    setHasMoreServerEpisodes(false);
    serverOffsetRef.current = 100;
    loadingMoreServerRef.current = false;
    const fetchData = async () => {
      const cached = readDetailCache(id);
      if (cached) {
        setPodcast(cached.podcast);
        setEpisodes(cached.episodes);
        setUsesHostFeed(!!cached.usesHostFeed);
        setVisibleEpisodes(EPISODES_PER_PAGE);
        serverOffsetRef.current = cached.episodes.length;
        setHasMoreServerEpisodes(!cached.usesHostFeed && cached.episodes.length >= 100);
        setDescExpanded(false);
        setLoading(false);
      } else {
        setLoading(true);
      }

      // Podcast details and the first episode batch are independent. Fetch them
      // together and show the page as soon as they arrive — the rest of a long
      // show's episodes load in the background instead of blocking first paint.
      const [podRes, firstBatch] = await Promise.all([
        supabase
          .from('podcasts')
          .select('*, category:categories(*), host:hosts(*)')
          .eq('id', id)
          .maybeSingle(),
        loadFirstEpisodeBatch(id, 100),
      ]);

      if (cancelled) return;
      const podData = podRes.data;
      if (!podData) {
        setLoading(false);
        return;
      }
      setPodcast(podData as Podcast);
      setDescExpanded(false);

      setEpisodes(firstBatch.episodes);
      setUsesHostFeed(firstBatch.usesHostFeed);
      setVisibleEpisodes(EPISODES_PER_PAGE);
      setLoading(false);
      writeDetailCache(id, podData as Podcast, firstBatch.episodes, firstBatch.usesHostFeed);

      void (async () => {
        const allEpisodes = [...firstBatch.episodes];
        serverOffsetRef.current = firstBatch.episodes.length;
        setHasMoreServerEpisodes(!firstBatch.usesHostFeed && firstBatch.episodes.length === 100);

        const loadUserState = async (episodeIds: string[]) => {
          if (!user || episodeIds.length === 0) return;
          const ids = episodeIds.slice(0, 1000);
          const [favResult, epFavResult, histResult, bmResult, notesResult] = await Promise.all([
            supabase.from('favorites').select('podcast_id').eq('user_id', user.id).eq('podcast_id', id).maybeSingle(),
            supabase.from('episode_favorites').select('episode_id').eq('user_id', user.id).in('episode_id', ids),
            supabase.from('listening_history').select('user_id,episode_id,progress_seconds,completed,updated_at').eq('user_id', user.id).in('episode_id', ids),
            supabase.from('episode_bookmarks').select('id,episode_id,user_id,timestamp_seconds,note,created_at').eq('user_id', user.id).in('episode_id', ids),
            supabase.from('episode_notes').select('id,episode_id,user_id,content,created_at,updated_at').eq('user_id', user.id).in('episode_id', ids),
          ]);
          if (cancelled) return;

          setIsFavorited(!!favResult.data);
          setFavoriteEpisodeIds(new Set((epFavResult.data || []).map((r: { episode_id: string }) => r.episode_id)));
          const hMap = new Map<string, ListeningHistory>();
          ((histResult.data || []) as Array<Pick<ListeningHistory, 'episode_id' | 'progress_seconds' | 'completed' | 'updated_at'>>).forEach((h) => {
            hMap.set(h.episode_id, {
              user_id: user.id,
              episode_id: h.episode_id,
              progress_seconds: h.progress_seconds ?? 0,
              completed: !!h.completed,
              updated_at: h.updated_at,
            } as ListeningHistory);
          });
          setHistoryMap(hMap);
          setBookmarks(((bmResult.data || []) as EpisodeBookmark[]));
          setNotes(((notesResult.data || []) as EpisodeNote[]));
        };

        // Load per-user state for the first visible batch immediately.
        void loadUserState(allEpisodes.map((e) => e.id));

        if (!firstBatch.usesHostFeed && firstBatch.episodes.length === 100) {
          // Prefetch only a small amount automatically to keep open fast.
          // Remaining episodes are fetched on demand ("show more").
          const AUTO_PREFETCH_BATCHES = 2; // +200 episodes max
          for (let i = 0; i < AUTO_PREFETCH_BATCHES; i += 1) {
            const offset = serverOffsetRef.current;
            const { data } = await supabase
              .from('episodes')
              .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url')
              .eq('podcast_id', id)
              .order('title', { ascending: true })
              .range(offset, offset + 99);
            const batch = (data || []) as Episode[];
            if (batch.length === 0) {
              if (!cancelled) setHasMoreServerEpisodes(false);
              break;
            }
            const existing = new Set(allEpisodes.map((e) => e.id));
            batch.forEach((ep) => { if (!existing.has(ep.id)) allEpisodes.push(ep); });
            serverOffsetRef.current = offset + batch.length;
            if (!cancelled) {
              setEpisodes([...allEpisodes]);
              setHasMoreServerEpisodes(batch.length === 100);
            }
            if (batch.length < 100) break;
            if (cancelled) return;
          }
          if (!cancelled) void loadUserState(allEpisodes.map((e) => e.id));
        } else if (!cancelled) {
          setEpisodes(allEpisodes);
          setHasMoreServerEpisodes(false);
        }
      })();
    };

    fetchData();
    return () => { cancelled = true; };
  }, [id, user]);

  const toggleFavorite = useCallback(async () => {
    if (!user || !podcast) return;
    const newFav = !isFavorited;
    setIsFavorited(newFav);

    if (newFav) {
      await supabase.from('favorites').insert({ user_id: user.id, podcast_id: podcast.id });
    } else {
      await supabase.from('favorites').delete().eq('user_id', user.id).eq('podcast_id', podcast.id);
    }
  }, [user, podcast, isFavorited]);

  const toggleEpisodeFavorite = useCallback(async (episodeId: string) => {
    if (!user) return;
    const isFav = favoriteEpisodeIds.has(episodeId);
    setFavoriteEpisodeIds((prev) => {
      const next = new Set(prev);
      if (isFav) next.delete(episodeId);
      else next.add(episodeId);
      return next;
    });

    if (isFav) {
      await supabase.from('episode_favorites').delete().eq('user_id', user.id).eq('episode_id', episodeId);
    } else {
      await supabase.from('episode_favorites').insert({ user_id: user.id, episode_id: episodeId });
    }
  }, [user, favoriteEpisodeIds]);

  // The earliest episode with its own artwork is the show's downloaded cover.
  const episodeCover = useMemo(() => {
    let earliest: Episode | undefined;
    episodes.forEach((ep) => {
      if (!ep.image_url) return;
      if (!earliest || Date.parse(ep.published_at) < Date.parse(earliest.published_at)) earliest = ep;
    });
    return earliest?.image_url || '';
  }, [episodes]);

  const latestEpisode = useMemo(
    () => [...episodes].sort(byLatest)[0],
    [episodes]
  );

  const seasonNumbers = useMemo(
    () => [...new Set(episodes.map((episode) => episodeSeason(episode.title))
      .filter((season): season is number => season !== null))].sort((a, b) => a - b),
    [episodes]
  );
  const hasUnassignedSeason = episodes.some((episode) => episodeSeason(episode.title) === null);
  const hasSeasonGroups = seasonNumbers.length + (hasUnassignedSeason ? 1 : 0) > 1;

  const orderedEpisodes = useMemo(() => {
    const sorted = [...episodes];
    if (episodeSort === 'series') sorted.sort(bySeries);
    else if (episodeSort === 'oldest') sorted.sort(byOldest);
    else if (episodeSort === 'plays') sorted.sort(byPlays);
    else sorted.sort(byLatest);
    return sorted;
  }, [episodes, episodeSort]);

  const matchingEpisodes = useMemo(() => {
    const query = episodeSearch.trim();
    if (!query) return orderedEpisodes;
    return orderedEpisodes.filter((episode) =>
      matchesAnyArabicSearch(query, episode.title, episode.description, episode.source_podcast_title || '')
    );
  }, [episodeSearch, orderedEpisodes]);

  const seasonFilteredEpisodes = useMemo(() => {
    const filtered = seasonFilter === 'all'
      ? matchingEpisodes
      : matchingEpisodes.filter((episode) => {
      const season = episodeSeason(episode.title);
      return seasonFilter === 'unassigned' ? season === null : season === seasonFilter;
    });
    const groups = new Map<number | null, Episode[]>();
    filtered.forEach((episode) => {
      const season = episodeSeason(episode.title);
      const group = groups.get(season);
      if (group) group.push(episode);
      else groups.set(season, [episode]);
    });
    return [...groups.keys()]
      .sort((a, b) => a === null ? 1 : b === null ? -1 : a - b)
      .flatMap((season) => groups.get(season) || []);
  }, [matchingEpisodes, seasonFilter]);

  const seasonEpisodeCounts = useMemo(() => {
    const counts = new Map<number | null, number>();
    seasonFilteredEpisodes.forEach((episode) => {
      const season = episodeSeason(episode.title);
      counts.set(season, (counts.get(season) || 0) + 1);
    });
    return counts;
  }, [seasonFilteredEpisodes]);

  const visibleEpisodeList = seasonFilteredEpisodes.slice(0, visibleEpisodes);

  useEffect(() => {
    completingPathIntentRef.current = null;
    setPathCompletionStatus('idle');
    setPathCompletionError(null);
  }, [pathIntentKey]);

  useEffect(() => {
    if (!pathIntent || !pathIntentKey || !podcast) return;
    const episode = episodes.find((item) => item.id === pathIntent.episodeId);
    if (!episode) return;

    const episodeIndex = orderedEpisodes.findIndex((item) => item.id === episode.id);
    if (episodeIndex >= 0) {
      setVisibleEpisodes((current) => Math.max(current, episodeIndex + 1));
    }

    if (autoStartedPathIntentRef.current === pathIntentKey) return;
    autoStartedPathIntentRef.current = pathIntentKey;
    if (currentEpisode?.id === episode.id) {
      if (!isPlaying) togglePlay();
    } else if (episode.audio_url) {
      playEpisode(episode, podcast, [episode]);
    }
  }, [
    currentEpisode?.id,
    episodes,
    isPlaying,
    orderedEpisodes,
    pathIntent,
    pathIntentKey,
    playEpisode,
    podcast,
    togglePlay,
  ]);

  useEffect(() => {
    if (!pathIntent) return undefined;
    const episodeIndex = orderedEpisodes.findIndex((item) => item.id === pathIntent.episodeId);
    if (episodeIndex < 0 || episodeIndex >= visibleEpisodes) return undefined;

    const frame = window.requestAnimationFrame(() => {
      document.getElementById(`podcast-episode-${pathIntent.episodeId}`)?.scrollIntoView({
        behavior: 'smooth',
        block: 'center',
      });
    });
    return () => window.cancelAnimationFrame(frame);
  }, [orderedEpisodes, pathIntent, visibleEpisodes]);

  useEffect(() => {
    if (
      !pathIntent
      || !pathIntentKey
      || !user
      || currentEpisode?.id !== pathIntent.episodeId
      || duration <= 0
      || currentTime < duration * 0.9
      || pathCompletionStatus !== 'idle'
      || completingPathIntentRef.current === pathIntentKey
    ) return;

    completingPathIntentRef.current = pathIntentKey;
    setPathCompletionStatus('saving');
    void (async () => {
      try {
        const { data, error } = await supabase.rpc('complete_learning_step', {
          p_step_id: pathIntent.stepId,
          p_completed: true,
        });
        if (error) throw error;
        if (!(data as { success?: boolean } | null)?.success) {
          throw new Error('تعذّر حفظ إكمال الخطوة في المسار.');
        }
        navigate('/learning-paths', {
          replace: true,
          state: {
            learningPathResume: {
              pathId: pathIntent.pathId,
              stepId: pathIntent.nextStepId || pathIntent.stepId,
            },
          },
        });
      } catch (error) {
        console.error('Failed to complete learning path step after listening', error);
        completingPathIntentRef.current = null;
        setPathCompletionError(
          error instanceof Error ? error.message : 'تعذّر حفظ إكمال الخطوة في المسار.'
        );
        setPathCompletionStatus('error');
      }
    })();
  }, [
    currentEpisode?.id,
    currentTime,
    duration,
    navigate,
    pathCompletionStatus,
    pathIntent,
    pathIntentKey,
    user,
  ]);

  const handlePlayEpisode = (ep: Episode) => {
    if (currentEpisode?.id === ep.id) {
      togglePlay();
    } else {
      playEpisode(ep, podcast || undefined, orderedEpisodes);
    }
  };

  const addBookmark = async (episodeId: string) => {
    if (!user) return;
    const parts = bookmarkTime.split(':');
    const seconds = parts.length === 2 ? parseInt(parts[0], 10) * 60 + parseInt(parts[1], 10) : parseInt(bookmarkTime, 10) || 0;
    const { data } = await supabase
      .from('episode_bookmarks')
      .insert({ user_id: user.id, episode_id: episodeId, timestamp_seconds: seconds, note: bookmarkNote.trim() })
      .select('id,episode_id,user_id,timestamp_seconds,note,created_at')
      .maybeSingle();
    if (data) setBookmarks([...bookmarks, data as EpisodeBookmark]);
    setBookmarkNote('');
    setBookmarkTime('0:00');
  };

  const deleteBookmark = async (bmId: string) => {
    await supabase.from('episode_bookmarks').delete().eq('id', bmId);
    setBookmarks(bookmarks.filter((b) => b.id !== bmId));
  };

  const saveNote = async (episodeId: string) => {
    if (!user || !noteText.trim()) return;
    const existing = notes.find((n) => n.episode_id === episodeId);
    if (existing) {
      await supabase.from('episode_notes').update({ content: noteText.trim(), updated_at: new Date().toISOString() }).eq('id', existing.id);
      setNotes(notes.map((n) => n.id === existing.id ? { ...n, content: noteText.trim() } : n));
    } else {
      const { data } = await supabase
        .from('episode_notes')
        .insert({ user_id: user.id, episode_id: episodeId, content: noteText.trim() })
        .select('id,episode_id,user_id,content,created_at,updated_at')
        .maybeSingle();
      if (data) setNotes([...notes, data as EpisodeNote]);
    }
    setNoteText('');
  };

  const deleteNote = async (noteId: string) => {
    await supabase.from('episode_notes').delete().eq('id', noteId);
    setNotes(notes.filter((n) => n.id !== noteId));
  };

  if (loading) {
    return (
      <Layout title="البودكاست">
        <div role="status" aria-live="polite" className="flex flex-col items-center justify-center gap-3 py-20">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
          <p className="text-sm font-semibold text-neutral-500 dark:text-neutral-400">جارٍ تحميل البودكاست والحلقات...</p>
        </div>
      </Layout>
    );
  }

  if (!podcast) {
    return (
      <Layout title="البودكاست">
        <div className="flex flex-col items-center justify-center py-20 text-center">
          <p className="text-neutral-500 dark:text-neutral-400 font-semibold mb-4">لم يتم العثور على هذا البودكاست</p>
          <Link to="/podcasts">
            <Button variant="primary" size="md" rightIcon={<ChevronLeft size={18} />}>
              العودة للبودكاست
            </Button>
          </Link>
        </div>
      </Layout>
    );
  }

  const cleanDescription = plainText(podcast.description);
  const host = podcast.host;
  const hostSlug = host?.slug ? canonicalHostSlug(host.slug) : '';
  const hostLink = hostSlug ? `/hosts/${hostSlug}` : '';

  return (
    <Layout title="البودكاست">
      {pathIntent && (
        <div
          role={pathCompletionStatus === 'error' ? 'alert' : 'status'}
          className={`mb-4 flex flex-wrap items-center justify-between gap-3 rounded-xl border px-4 py-3 text-sm ${
            pathCompletionStatus === 'error'
              ? 'border-error-200 bg-error-50 text-error-700 dark:border-error-900/40 dark:bg-error-900/20 dark:text-error-300'
              : 'border-primary-200 bg-primary-50 text-primary-800 dark:border-primary-900/40 dark:bg-primary-900/20 dark:text-primary-200'
          }`}
        >
          <p>
            {pathCompletionStatus === 'saving'
              ? 'تم الاستماع إلى 90٪ من الحلقة. جارٍ حفظ الخطوة والعودة للمسار...'
              : pathCompletionError || 'ستكتمل خطوة المسار تلقائياً بعد الاستماع إلى 90٪ من الحلقة المرتبطة.'}
          </p>
          {pathCompletionStatus === 'error' && (
            <button
              type="button"
              onClick={() => {
                completingPathIntentRef.current = null;
                setPathCompletionError(null);
                setPathCompletionStatus('idle');
              }}
              className="shrink-0 rounded-lg bg-error-600 px-3 py-1.5 text-xs font-bold text-white hover:bg-error-700"
            >
              أعد المحاولة
            </button>
          )}
        </div>
      )}

      {/* Back button */}
      <button
        onClick={() => navigate('/podcasts')}
        className="inline-flex min-h-9 items-center gap-1 text-sm font-semibold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 dark:hover:text-primary-400 transition-all mb-4"
      >
        <ArrowRight size={18} />
        عودة للبودكاست
      </button>

      {/* Header card */}
      <div className="card-base mb-6 animate-fade-in-up">
        <div className="px-5 lg:px-6 py-6">
          <div className="flex flex-col sm:flex-row gap-4">
            {/* Cover */}
            <div className="flex-shrink-0">
              {(() => {
                const cover = podcastCoverUrl(podcast, episodeCover);
                return cover ? (
                  <OptimizedImage
                    src={cover}
                    alt={podcast.title}
                    width={256}
                    priority
                    sizes="128px"
                    className="w-28 h-28 lg:w-32 lg:h-32 rounded-2xl object-cover shadow-lg border-4 border-white dark:border-neutral-900"
                  />
                ) : (
                  <div className="w-28 h-28 lg:w-32 lg:h-32 rounded-2xl bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white text-4xl font-extrabold shadow-lg border-4 border-white dark:border-neutral-900">
                    {podcast.title.charAt(0)}
                  </div>
                );
              })()}
            </div>

            {/* Info */}
            <div className="flex-1 pt-1 sm:pt-2">
              <div className="flex items-center gap-2 mb-2 flex-wrap">
                <Badge variant="primary" size="sm">{typeLabels[podcast.type]}</Badge>
                <Badge variant="neutral" size="sm">{podcastLevelLabel(podcast.audience_level)}</Badge>
                {podcast.category && (
                  <Badge variant="accent" size="sm">{podcast.category.name_ar}</Badge>
                )}
              </div>
              <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white mb-1">
                {podcast.title}
              </h2>
              <p className="text-sm text-neutral-500 dark:text-neutral-400 flex items-center gap-1.5">
                <Mic size={14} />
                {host && hostLink ? (
                  <Link
                    to={hostLink}
                    className="hover:text-primary-600 dark:hover:text-primary-400 transition-colors inline-flex items-center gap-1 font-semibold"
                  >
                    {host.name_ar}
                    {host.is_verified && <BadgeCheck size={14} className="text-primary-600" />}
                  </Link>
                ) : (
                  podcast.host_name
                )}
              </p>
            </div>

            {/* Favorite + offline download */}
            <div className="sm:pt-2 flex flex-col gap-2">
              <button
                onClick={toggleFavorite}
                className={`flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-sm transition-all ${
                  isFavorited
                    ? 'bg-error-50 dark:bg-error-900/20 text-error-600 dark:text-error-400'
                    : 'border border-neutral-300 dark:border-neutral-700 text-neutral-600 dark:text-neutral-300 hover:border-primary-400'
                }`}
              >
                <Heart size={18} fill={isFavorited ? 'currentColor' : 'none'} />
                {isFavorited ? 'في المفضلة' : 'أضف للمفضلة'}
              </button>
              <DownloadPodcastButton podcastId={podcast.id} count={episodes.length} />
            </div>
          </div>

          {/* Description */}
          {cleanDescription && (
            <div className="relative mt-5 overflow-hidden rounded-2xl border border-primary-100 dark:border-primary-900/40 bg-gradient-to-l from-primary-50/80 via-white to-white dark:from-primary-950/30 dark:via-neutral-900 dark:to-neutral-900">
              <div className="pointer-events-none absolute -right-10 -top-12 h-32 w-32 rounded-full bg-primary-200/50 dark:bg-primary-800/20 blur-2xl" />
              <div className="relative p-4">
                <div className="mb-2 flex items-center gap-2">
                  <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-primary-100 text-primary-600 dark:bg-primary-900/40 dark:text-primary-300">
                    <BookOpen size={16} />
                  </span>
                  <h2 className="text-sm font-extrabold text-neutral-900 dark:text-white">عن هذا البودكاست</h2>
                </div>
                <p className={`text-[13px] leading-7 text-neutral-600 dark:text-neutral-300 ${descExpanded ? '' : 'line-clamp-3'}`}>
                  {cleanDescription}
                </p>
                {cleanDescription.length > 160 && (
                  <button
                    onClick={() => setDescExpanded((v) => !v)}
                    className="mt-2 text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline"
                  >
                    {descExpanded ? 'عرض أقل' : 'اقرأ المزيد'}
                  </button>
                )}
              </div>
            </div>
          )}

          {host && hostLink ? (
            <Link
              to={hostLink}
              className="mt-3 p-3 rounded-xl bg-neutral-50 dark:bg-neutral-800/50 flex items-center gap-3 hover:ring-1 hover:ring-primary-300 transition-all group"
            >
              <div className="w-11 h-11 rounded-full overflow-hidden flex-shrink-0 bg-neutral-200 dark:bg-neutral-700">
                {hostPhotoUrl(host) ? (
                  <OptimizedImage src={hostPhotoUrl(host)} alt={host.name_ar} width={88} className="w-full h-full object-cover" />
                ) : (
                  <div className="w-full h-full flex items-center justify-center font-extrabold text-primary-600">
                    {host.name_ar.charAt(0)}
                  </div>
                )}
              </div>
              <div className="flex-1 min-w-0">
                <p className="text-xs font-semibold text-neutral-500 dark:text-neutral-400 mb-0.5 flex items-center gap-1">
                  المقدم
                  {host.is_verified && <BadgeCheck size={12} className="text-primary-600" />}
                </p>
                <p className="text-sm font-bold text-neutral-900 dark:text-white group-hover:text-primary-600 dark:group-hover:text-primary-400 transition-colors truncate">
                  {host.title_ar ? `${host.title_ar} ${host.name_ar}` : host.name_ar}
                  {host.specialty_ar && <span className="font-normal text-neutral-500 dark:text-neutral-400"> — {host.specialty_ar}</span>}
                </p>
              </div>
              <ChevronLeft size={18} className="text-neutral-500 dark:text-neutral-400 flex-shrink-0" />
            </Link>
          ) : podcast.host_bio && (
            <div className="mt-3 p-3 rounded-xl bg-neutral-50 dark:bg-neutral-800/50">
              <p className="text-xs font-semibold text-neutral-500 dark:text-neutral-400 mb-1">عن المقدم</p>
              <p className="text-sm text-neutral-600 dark:text-neutral-400">{podcast.host_bio}</p>
            </div>
          )}

          {/* Stats */}
          <div className="flex flex-wrap items-center gap-x-4 gap-y-1 mt-4 text-sm text-neutral-500 dark:text-neutral-400">
            <span className="flex items-center gap-1">
              <Clock size={14} />
              {episodes.length} {usesHostFeed ? 'حلقة من مكتبة المقدم' : 'حلقة'}
            </span>
            {podcast.plays_count > 0 && (
              <span className="flex items-center gap-1">
                <Headphones size={14} />
                {formatCount(podcast.plays_count)} تشغيل
              </span>
            )}
            {podcast.rating_avg > 0 && (
              <span className="flex items-center gap-1">
                <Star size={14} className="text-accent-500" fill="currentColor" />
                {podcast.rating_avg.toFixed(1)}
              </span>
            )}
          </div>
        </div>
      </div>

      {latestEpisode && (
        <section
          aria-label="أحدث حلقة"
          className="relative mb-6 overflow-hidden rounded-3xl border border-primary-800/20 bg-gradient-to-br from-neutral-950 via-primary-950 to-primary-900 text-white shadow-xl shadow-primary-950/10"
        >
          <div className="pointer-events-none absolute -left-12 -top-16 h-56 w-56 rounded-full bg-accent-400/15 blur-3xl" />
          <div className="pointer-events-none absolute -bottom-24 right-1/3 h-56 w-56 rounded-full bg-primary-300/10 blur-3xl" />
          <div className="relative flex flex-col gap-5 p-5 sm:flex-row sm:items-center sm:p-6">
            <div className="relative h-24 w-24 flex-shrink-0 overflow-hidden rounded-2xl border border-white/15 bg-white/10 shadow-lg sm:h-28 sm:w-28">
              {(() => {
                const cover = podcastCoverUrl(podcast, latestEpisode.image_url || episodeCover);
                return cover ? (
                  <OptimizedImage src={cover} alt="" width={224} className="h-full w-full object-cover" />
                ) : (
                  <div className="flex h-full w-full items-center justify-center text-3xl font-extrabold text-white">
                    {latestEpisode.title.charAt(0)}
                  </div>
                );
              })()}
            </div>
            <div className="min-w-0 flex-1">
              <span className="inline-flex items-center gap-1.5 rounded-full border border-accent-300/25 bg-accent-300/10 px-3 py-1 text-xs font-bold text-accent-200">
                <Star size={13} fill="currentColor" />
                أحدث حلقة
              </span>
              <h2 className="mt-3 line-clamp-2 text-lg font-extrabold leading-snug sm:text-xl">
                {latestEpisode.title}
              </h2>
              <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-primary-100/75">
                {latestEpisode.duration_seconds > 0 && (
                  <span className="inline-flex items-center gap-1">
                    <Clock size={13} />
                    {formatDuration(latestEpisode.duration_seconds)}
                  </span>
                )}
                <span>{formatRelativeTime(latestEpisode.published_at)}</span>
              </div>
            </div>
            <Button
              variant="accent"
              size="lg"
              disabled={!latestEpisode.audio_url}
              onClick={() => handlePlayEpisode(latestEpisode)}
              rightIcon={
                currentEpisode?.id === latestEpisode.id && isPlaying
                  ? <Pause size={18} fill="currentColor" />
                  : <Play size={18} fill="currentColor" />
              }
              className="w-full justify-center sm:w-auto"
            >
              {currentEpisode?.id === latestEpisode.id && isPlaying ? 'إيقاف مؤقت' : 'استمع الآن'}
            </Button>
          </div>
        </section>
      )}

      {/* Episodes list */}
      <section aria-labelledby="podcast-episodes-heading" className="mb-4">
        <div className="mb-4 rounded-2xl border border-neutral-200 bg-white p-3 shadow-sm dark:border-neutral-800 dark:bg-neutral-900 sm:p-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-primary-600 text-white shadow-lg shadow-primary-600/20">
                <Headphones size={20} />
              </span>
              <div>
                <h2 id="podcast-episodes-heading" className="text-lg font-extrabold text-neutral-900 dark:text-white">الحلقات</h2>
                <p className="mt-0.5 text-xs text-neutral-500 dark:text-neutral-400">ابحث عن حلقة أو رتّب القائمة بالطريقة التي تناسبك</p>
              </div>
            </div>
            <span className="shrink-0 rounded-full bg-primary-50 px-3 py-1.5 text-xs font-bold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
              {seasonFilter !== 'all'
                ? `${seasonFilteredEpisodes.length} حلقة`
                : episodeSearch
                  ? `${seasonFilteredEpisodes.length} من ${orderedEpisodes.length} حلقة`
                  : `${orderedEpisodes.length}${usesHostFeed ? ' حلقة من المكتبة' : ' حلقة'}`}
            </span>
          </div>

          {hasSeasonGroups && (
            <div role="group" aria-label="تصفية حسب الموسم" className="mt-4 flex gap-2 overflow-x-auto border-t border-neutral-100 pt-3 no-scrollbar dark:border-neutral-800">
              <button
                type="button"
                onClick={() => {
                  setSeasonFilter('all');
                  setVisibleEpisodes(EPISODES_PER_PAGE);
                }}
                aria-pressed={seasonFilter === 'all'}
                className={`flex-shrink-0 rounded-full px-3.5 py-1.5 text-xs font-bold transition ${
                  seasonFilter === 'all'
                    ? 'bg-primary-700 text-white'
                    : 'bg-neutral-100 text-neutral-600 hover:bg-primary-50 dark:bg-neutral-800 dark:text-neutral-300'
                }`}
              >
                كل المواسم
              </button>
              {seasonNumbers.map((season) => (
                <button
                  key={season}
                  type="button"
                  onClick={() => {
                    setSeasonFilter(season);
                    setVisibleEpisodes(EPISODES_PER_PAGE);
                  }}
                  aria-pressed={seasonFilter === season}
                  className={`flex-shrink-0 rounded-full px-3.5 py-1.5 text-xs font-bold transition ${
                    seasonFilter === season
                      ? 'bg-primary-700 text-white'
                      : 'bg-neutral-100 text-neutral-600 hover:bg-primary-50 dark:bg-neutral-800 dark:text-neutral-300'
                  }`}
                >
                  الموسم {season}
                </button>
              ))}
              {hasUnassignedSeason && (
                <button
                  type="button"
                  onClick={() => {
                    setSeasonFilter('unassigned');
                    setVisibleEpisodes(EPISODES_PER_PAGE);
                  }}
                  aria-pressed={seasonFilter === 'unassigned'}
                  className={`flex-shrink-0 rounded-full px-3.5 py-1.5 text-xs font-bold transition ${
                    seasonFilter === 'unassigned'
                      ? 'bg-primary-700 text-white'
                      : 'bg-neutral-100 text-neutral-600 hover:bg-primary-50 dark:bg-neutral-800 dark:text-neutral-300'
                  }`}
                >
                  حلقات أخرى
                </button>
              )}
            </div>
          )}

          <div className="mt-4 flex flex-col gap-3 sm:flex-row sm:items-center">
            <div className="relative min-w-0 flex-1">
              <Search size={17} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
              <input
                type="search"
                value={episodeSearch}
                onChange={(event) => {
                  setEpisodeSearch(event.target.value);
                  setVisibleEpisodes(EPISODES_PER_PAGE);
                }}
                placeholder="ابحث في عناوين الحلقات..."
                aria-label="ابحث في حلقات البودكاست"
                className="w-full rounded-xl border border-neutral-200 bg-neutral-50 py-2.5 pl-10 pr-10 text-sm text-neutral-900 outline-none transition focus:border-primary-500 focus:bg-white focus:ring-2 focus:ring-primary-500/15 dark:border-neutral-700 dark:bg-neutral-800 dark:text-white dark:focus:bg-neutral-900"
              />
              {episodeSearch && (
                <button
                  type="button"
                  onClick={() => {
                    setEpisodeSearch('');
                    setVisibleEpisodes(EPISODES_PER_PAGE);
                  }}
                  aria-label="مسح البحث عن الحلقات"
                  className="absolute left-2 top-1/2 -translate-y-1/2 rounded-lg p-1 text-neutral-500 dark:text-neutral-400 transition hover:bg-neutral-200 hover:text-neutral-700 dark:hover:bg-neutral-700 dark:hover:text-neutral-200"
                >
                  <X size={16} />
                </button>
              )}
            </div>
            <div role="group" aria-label="ترتيب الحلقات" className="flex min-w-0 gap-1.5 overflow-x-auto no-scrollbar">
              {episodeSortOptions.map((option) => (
                <button
                  key={option.value}
                  onClick={() => {
                    setEpisodeSort(option.value);
                    setVisibleEpisodes(EPISODES_PER_PAGE);
                  }}
                  aria-pressed={episodeSort === option.value}
                  className={`rounded-lg px-3 py-2 text-xs font-bold whitespace-nowrap transition-all ${
                    episodeSort === option.value
                      ? 'bg-primary-600 text-white shadow-sm'
                      : 'bg-neutral-100 text-neutral-600 hover:bg-primary-50 hover:text-primary-700 dark:bg-neutral-800 dark:text-neutral-300 dark:hover:bg-primary-900/30'
                  }`}
                >
                  {option.label}
                </button>
              ))}
            </div>
          </div>
        </div>

      <div className="space-y-2.5">
        {visibleEpisodeList.map((ep, idx) => {
          const season = episodeSeason(ep.title);
          const previousSeason = idx > 0 ? episodeSeason(visibleEpisodeList[idx - 1].title) : null;
          const startsSeasonGroup = seasonNumbers.length > 0 && (idx === 0 || season !== previousSeason);
          const seasonEpisodeCount = seasonEpisodeCounts.get(season) || 0;
          const isCurrent = currentEpisode?.id === ep.id;
          const hist = historyMap.get(ep.id);
          const isCompleted = hist?.completed;
          const progressPct = hist && !hist.completed && ep.duration_seconds > 0
            ? (hist.progress_seconds / ep.duration_seconds) * 100
            : 0;

          return (
            <Fragment key={ep.id}>
            {startsSeasonGroup && (
              <div className="flex items-center justify-between gap-3 px-1 pb-1 pt-3 first:pt-0">
                <h3 className="text-sm font-extrabold text-neutral-800 dark:text-neutral-100">
                  {season === null ? 'حلقات أخرى' : `الموسم ${season}`}
                </h3>
                <span className="text-xs font-semibold text-neutral-500 dark:text-neutral-400">{seasonEpisodeCount} حلقة</span>
              </div>
            )}
            <div
              id={`podcast-episode-${ep.id}`}
              className={`group relative card-base overflow-hidden transition-all animate-fade-in-up hover:shadow-card-hover ${
                isCurrent ? 'ring-2 ring-primary-500' : 'hover:-translate-y-0.5'
              }`}
              style={{ animationDelay: `${idx * 40}ms` }}
            >
              {isCurrent && <span className="absolute right-0 top-0 h-full w-1 bg-primary-500" />}

              <div className="flex items-start gap-3 p-3 sm:items-center sm:gap-3.5 sm:p-4">
                {/* Episode image */}
                <div className="relative flex-shrink-0 w-14 h-14 sm:w-16 sm:h-16 rounded-xl overflow-hidden bg-neutral-200 dark:bg-neutral-800">
                  {(() => {
                    const thumb = ep.image_url || podcastCoverUrl(podcast, episodeCover);
                    return thumb ? (
                      <OptimizedImage src={thumb} alt={ep.title} width={160} className="w-full h-full object-cover" />
                    ) : (
                      <div className="w-full h-full bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white text-lg font-extrabold">
                        {ep.title.charAt(0)}
                      </div>
                    );
                  })()}
                  <button
                    onClick={() => handlePlayEpisode(ep)}
                    disabled={!ep.audio_url}
                    aria-label={isCurrent && isPlaying ? 'إيقاف مؤقت' : 'تشغيل الحلقة'}
                    className={`absolute inset-0 flex items-center justify-center transition-all disabled:cursor-not-allowed ${isCurrent ? 'bg-black/35' : 'bg-black/0 hover:bg-black/25'}`}
                  >
                    <span className={`flex h-8 w-8 items-center justify-center rounded-full transition-all ${isCurrent ? 'bg-primary-600 text-white shadow-lg' : 'bg-white/90 text-primary-700 opacity-90 group-hover:opacity-100'}`}>
                      {isCurrent && isPlaying ? <Pause size={14} fill="currentColor" /> : <Play size={14} fill="currentColor" className="mr-0.5" />}
                    </span>
                  </button>
                  <span className="absolute -left-1 -top-1 flex min-w-[20px] items-center justify-center rounded-full border border-neutral-200 bg-white px-1 text-[10px] font-extrabold text-neutral-500 shadow-sm dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400">
                    {episodeNumber(ep.title) ?? idx + 1}
                  </span>
                </div>

                {/* Info */}
                <div className="min-w-0 flex-1">
                  <div className="mb-0.5 flex items-center gap-2">
                    {isCompleted && <CheckCircle2 size={15} className="flex-shrink-0 text-success-500" />}
                    <h3 className="line-clamp-2 break-words text-sm font-extrabold leading-snug text-neutral-900 dark:text-neutral-100">
                      {ep.title}
                    </h3>
                  </div>
                  {ep.description && (
                    <p className="mt-1 line-clamp-2 text-xs leading-5 text-neutral-500 dark:text-neutral-400">
                      {plainText(ep.description)}
                    </p>
                  )}
                  <div className="mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1">
                    {ep.duration_seconds > 0 && (
                      <span className="flex items-center gap-1 text-[11px] text-neutral-500 dark:text-neutral-400">
                        <Clock size={12} />
                        {formatDuration(ep.duration_seconds)}
                      </span>
                    )}
                    <span className="text-[11px] text-neutral-500 dark:text-neutral-400">{formatRelativeTime(ep.published_at)}</span>
                    {ep.source_podcast_title && (
                      <span className="max-w-[15rem] truncate text-[11px] font-semibold text-primary-600 dark:text-primary-400">
                        من {ep.source_podcast_title}
                      </span>
                    )}
                    {isCompleted && (
                      <span className="text-[11px] font-bold text-success-500">مكتملة</span>
                    )}
                  </div>
                  {progressPct > 0 && !isCompleted && (
                    <div className="mt-2 flex items-center gap-2">
                      <div className="h-1 flex-1 overflow-hidden rounded-full bg-neutral-100 dark:bg-neutral-800">
                        <div
                          className="h-full rounded-full bg-gradient-to-l from-primary-500 to-accent-500"
                          style={{ width: `${progressPct}%` }}
                        />
                      </div>
                      <span className="text-[10px] font-extrabold text-primary-600 dark:text-primary-400">
                        <Percent value={progressPct} />
                      </span>
                    </div>
                  )}
                </div>

                {/* Actions */}
                <div className="flex flex-shrink-0 items-center gap-1 sm:gap-1.5">
                  <button
                    onClick={() => toggleEpisodeFavorite(ep.id)}
                    disabled={!user}
                    aria-label={favoriteEpisodeIds.has(ep.id) ? 'إزالة الحلقة من المفضلة' : 'إضافة الحلقة للمفضلة'}
                    title={user ? (favoriteEpisodeIds.has(ep.id) ? 'إزالة من المفضلة' : 'إضافة للمفضلة') : 'سجّل دخول لإضافة للمفضلة'}
                    className={`flex h-9 w-9 items-center justify-center rounded-lg transition-colors disabled:opacity-40 sm:h-10 sm:w-10 sm:rounded-xl ${
                      favoriteEpisodeIds.has(ep.id)
                        ? 'bg-error-50 text-error-500 dark:bg-error-900/20'
                        : 'text-neutral-500 dark:text-neutral-400 hover:bg-neutral-100 hover:text-error-500 dark:hover:bg-neutral-800'
                    }`}
                  >
                    <Heart size={16} fill={favoriteEpisodeIds.has(ep.id) ? 'currentColor' : 'none'} />
                  </button>
                  {(() => {
                    const ytId = youtubeIdForEpisode(ep.id, ep.description);
                    if (!ytId) return null;
                    return (
                      <button
                        type="button"
                        onClick={() => playVideo({
                          id: ytId,
                          title: ep.title,
                          channelName: podcast?.host?.name_ar || podcast?.host_name || '',
                          channelSlug: hostSlug,
                          channelUrl: host?.social_links?.youtube || '',
                        }, orderedEpisodes
                          .map((e) => {
                            const vid = youtubeIdForEpisode(e.id, e.description);
                            if (!vid) return null;
                            return {
                              id: vid,
                              title: e.title,
                              channelName: podcast?.host?.name_ar || podcast?.host_name || '',
                              channelSlug: hostSlug,
                              channelUrl: host?.social_links?.youtube || '',
                            };
                          })
                          .filter((v): v is NonNullable<typeof v> => v !== null))}
                        className={`flex h-9 w-9 items-center justify-center rounded-lg transition-colors sm:h-10 sm:w-10 sm:rounded-xl ${
                          currentVideo?.id === ytId ? 'bg-red-50 text-red-600 dark:bg-red-900/20' : 'text-neutral-500 dark:text-neutral-400 hover:bg-neutral-100 hover:text-red-600 dark:hover:bg-neutral-800'
                        }`}
                        title="تشغيل فيديو الحلقة الحقيقي (يوتيوب)"
                        aria-label="تشغيل فيديو يوتيوب للحلقة"
                      >
                        <Video size={16} />
                      </button>
                    );
                  })()}
                  <DownloadButton episode={ep} podcast={podcast} compact />
                  {/* Expand button */}
                  <button
                    onClick={() => {
                      setExpandedEp(expandedEp === ep.id ? null : ep.id);
                      const epNote = notes.find((n) => n.episode_id === ep.id);
                      setNoteText(epNote?.content || '');
                    }}
                    aria-label={expandedEp === ep.id ? 'إخفاء التفاصيل' : 'عرض التفاصيل'}
                    className="flex h-9 w-9 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 transition-colors hover:bg-neutral-100 hover:text-primary-600 dark:hover:bg-neutral-800 sm:h-10 sm:w-10 sm:rounded-xl"
                  >
                    <ChevronDown size={17} className={`transition-transform ${expandedEp === ep.id ? 'rotate-180' : ''}`} />
                  </button>
                </div>
              </div>

              {/* Expanded section: bookmarks & notes */}
              {expandedEp === ep.id && (
                <div className="space-y-4 border-t border-neutral-100 px-3.5 pb-3.5 pt-4 animate-fade-in dark:border-neutral-800 sm:px-4 sm:pb-4">
                  {/* Bookmarks */}
                  <div>
                    <p className="text-xs font-bold text-neutral-500 dark:text-neutral-400 mb-2 flex items-center gap-1">
                      <Bookmark size={14} /> العلامات المرجعية
                    </p>
                    {bookmarks.filter((b) => b.episode_id === ep.id).length > 0 && (
                      <div className="space-y-1.5 mb-2">
                        {bookmarks.filter((b) => b.episode_id === ep.id).map((bm) => (
                          <div key={bm.id} className="flex items-center gap-2 p-2 rounded-lg bg-neutral-50 dark:bg-neutral-800/50">
                            <span className="text-xs font-bold text-primary-600 dark:text-primary-400 flex-shrink-0" dir="ltr">
                              {Math.floor(bm.timestamp_seconds / 60)}:{(bm.timestamp_seconds % 60).toString().padStart(2, '0')}
                            </span>
                            {bm.note && <span className="text-xs text-neutral-600 dark:text-neutral-400 flex-1 truncate">{bm.note}</span>}
                            <button onClick={() => deleteBookmark(bm.id)} aria-label="حذف العلامة" className="inline-flex min-h-9 min-w-9 items-center justify-center rounded-lg text-neutral-500 dark:text-neutral-400 hover:text-error-500 flex-shrink-0">
                              <Trash2 size={12} />
                            </button>
                          </div>
                        ))}
                      </div>
                    )}
                    <div className="flex gap-2">
                      <input
                        type="text"
                        value={bookmarkTime}
                        onChange={(e) => setBookmarkTime(e.target.value)}
                        placeholder="0:00"
                        dir="ltr"
                        className="w-16 px-2 py-1.5 rounded-lg border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-xs"
                      />
                      <input
                        type="text"
                        value={bookmarkNote}
                        onChange={(e) => setBookmarkNote(e.target.value)}
                        placeholder="ملاحظة (اختياري)"
                        className="flex-1 px-2 py-1.5 rounded-lg border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-xs"
                      />
                      <button
                        onClick={() => addBookmark(ep.id)}
                        className="px-3 py-1.5 rounded-lg bg-primary-600 text-white text-xs font-bold hover:bg-primary-700"
                      >
                        +
                      </button>
                    </div>
                  </div>

                  {/* Notes */}
                  <div>
                    <p className="text-xs font-bold text-neutral-500 dark:text-neutral-400 mb-2 flex items-center gap-1">
                      <StickyNote size={14} /> ملاحظاتي
                    </p>
                    <textarea
                      value={noteText}
                      onChange={(e) => setNoteText(e.target.value)}
                      rows={3}
                      placeholder="اكتب ملاحظاتك حول هذه الحلقة..."
                      className="w-full px-3 py-2 rounded-lg border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-xs resize-none focus:outline-none focus:ring-1 focus:ring-primary-400"
                    />
                    <div className="flex gap-2 mt-2">
                      <button
                        onClick={() => saveNote(ep.id)}
                        disabled={!noteText.trim()}
                        className="px-3 py-1.5 rounded-lg bg-primary-600 text-white text-xs font-bold hover:bg-primary-700 disabled:opacity-50"
                      >
                        حفظ
                      </button>
                      {notes.find((n) => n.episode_id === ep.id) && (
                        <button
                          onClick={() => deleteNote(notes.find((n) => n.episode_id === ep.id)!.id)}
                          className="px-3 py-1.5 rounded-lg text-error-600 dark:text-error-400 text-xs font-bold hover:bg-error-50 dark:hover:bg-error-900/20"
                        >
                          حذف
                        </button>
                      )}
                    </div>
                  </div>
                </div>
              )}
            </div>
            </Fragment>
          );
        })}
      </div>

      {(seasonFilteredEpisodes.length > visibleEpisodes || hasMoreServerEpisodes) && (
        <button
          onClick={async () => {
            const canRevealLocal = seasonFilteredEpisodes.length > visibleEpisodes;
            if (canRevealLocal) {
              setVisibleEpisodes((v) => v + EPISODES_PER_PAGE);
            }
            const nearEnd = (canRevealLocal ? (visibleEpisodes + EPISODES_PER_PAGE) : visibleEpisodes) >= episodes.length - 10;
            if (id && hasMoreServerEpisodes && nearEnd && !loadingMoreServerRef.current && !usesHostFeed) {
              loadingMoreServerRef.current = true;
              setLoadingMoreEpisodes(true);
              try {
                const offset = serverOffsetRef.current;
                const { data } = await supabase
                  .from('episodes')
                  .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url')
                  .eq('podcast_id', id)
                  .order('title', { ascending: true })
                  .range(offset, offset + 99);
                const batch = (data || []) as Episode[];
                if (batch.length > 0) {
                  serverOffsetRef.current = offset + batch.length;
                  setEpisodes((prev) => [...prev, ...batch]);
                  setHasMoreServerEpisodes(batch.length === 100);
                  // If there was nothing more to reveal locally, reveal the newly loaded batch.
                  if (!canRevealLocal) {
                    setVisibleEpisodes((v) => v + EPISODES_PER_PAGE);
                  }
                  // Refresh per-user state for the newly loaded batch.
                  if (user) {
                    const newIds = batch.map((e) => e.id);
                    const [epFavResult, histResult, bmResult, notesResult] = await Promise.all([
                      supabase.from('episode_favorites').select('episode_id').eq('user_id', user.id).in('episode_id', newIds),
                      supabase.from('listening_history').select('user_id,episode_id,progress_seconds,completed,updated_at').eq('user_id', user.id).in('episode_id', newIds),
                      supabase.from('episode_bookmarks').select('id,episode_id,user_id,timestamp_seconds,note,created_at').eq('user_id', user.id).in('episode_id', newIds),
                      supabase.from('episode_notes').select('id,episode_id,user_id,content,created_at,updated_at').eq('user_id', user.id).in('episode_id', newIds),
                    ]);
                    setFavoriteEpisodeIds((prev) => {
                      const next = new Set(prev);
                      ((epFavResult.data || []) as Array<{ episode_id: string }>).forEach((r) => next.add(r.episode_id));
                      return next;
                    });
                    setHistoryMap((prev) => {
                      const next = new Map(prev);
                      ((histResult.data || []) as Array<Pick<ListeningHistory, 'episode_id' | 'progress_seconds' | 'completed' | 'updated_at'>>).forEach((h) => {
                        next.set(h.episode_id, {
                          user_id: user.id,
                          episode_id: h.episode_id,
                          progress_seconds: h.progress_seconds ?? 0,
                          completed: !!h.completed,
                          updated_at: h.updated_at,
                        } as ListeningHistory);
                      });
                      return next;
                    });
                    setBookmarks((prev) => {
                      const seen = new Set(prev.map((b) => b.id));
                      const merged = [...prev];
                      ((bmResult.data || []) as EpisodeBookmark[]).forEach((b) => { if (!seen.has(b.id)) merged.push(b); });
                      return merged;
                    });
                    setNotes((prev) => {
                      const seen = new Set(prev.map((n) => n.id));
                      const merged = [...prev];
                      ((notesResult.data || []) as EpisodeNote[]).forEach((n) => { if (!seen.has(n.id)) merged.push(n); });
                      return merged;
                    });
                  }
                } else {
                  setHasMoreServerEpisodes(false);
                }
              } finally {
                loadingMoreServerRef.current = false;
                setLoadingMoreEpisodes(false);
              }
            }
          }}
          disabled={loadingMoreEpisodes}
          className="mt-4 flex w-full items-center justify-center gap-2 rounded-2xl border border-dashed border-primary-200 bg-primary-50/60 py-3 text-sm font-bold text-primary-700 transition-all hover:border-primary-400 hover:bg-primary-100 disabled:opacity-60 dark:border-primary-900 dark:bg-primary-950/20 dark:text-primary-300 dark:hover:bg-primary-900/30"
        >
          <ChevronDown size={16} className={loadingMoreEpisodes ? 'animate-pulse' : ''} />
          {loadingMoreEpisodes
            ? 'جارٍ تحميل المزيد...'
            : (seasonFilteredEpisodes.length > visibleEpisodes
              ? `عرض المزيد (${Math.max(0, seasonFilteredEpisodes.length - visibleEpisodes)} حلقة متبقية)`
              : 'تحميل المزيد من الحلقات')}
        </button>
      )}

      {seasonFilteredEpisodes.length === 0 && episodes.length > 0 && (
        <div className="rounded-2xl border border-dashed border-neutral-300 bg-white/70 px-4 py-10 text-center dark:border-neutral-700 dark:bg-neutral-900/50">
          <Search size={24} className="mx-auto mb-2 text-neutral-500 dark:text-neutral-400" />
          <p className="font-semibold text-neutral-600 dark:text-neutral-300">
            {episodeSearch ? 'لا توجد حلقات تطابق بحثك' : 'لا توجد حلقات في هذا القسم'}
          </p>
          <button
            type="button"
            onClick={() => {
              setEpisodeSearch('');
              setSeasonFilter('all');
            }}
            className="mt-3 text-sm font-bold text-primary-600 hover:underline dark:text-primary-400"
          >
            عرض كل الحلقات
          </button>
        </div>
      )}
      {episodes.length === 0 && (
        <div className="flex flex-col items-center justify-center py-16 text-center">
          <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-3">
            <Mic size={28} />
          </div>
          <p className="text-neutral-500 dark:text-neutral-400 font-semibold">لا توجد حلقات بعد</p>
        </div>
      )}
      </section>
    </Layout>
  );
}
