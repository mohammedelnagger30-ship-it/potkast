import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowLeft,
  BadgeCheck,
  Clock,
  Headphones,
  Pause,
  Play,
  Sparkles,
  UserCheck,
  X,
} from 'lucide-react';
import { OptimizedImage } from '@/components/OptimizedImage';
import { Card } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { levelFromXp } from '@/lib/gamification';
import { loadHostCatalog, type HostCatalogRow } from '@/lib/hostCatalog';
import { hostPhotoUrl } from '@/lib/hostPhotos';
import { normalizeLearningStage } from '@/lib/learningStages';
import {
  buildPersonalizedRecommendations,
  normalizeHostKey,
  type ListeningTimeFilter,
  type RecEpisodeInput,
  type RecHostInput,
  type RecLearningPathInput,
  type RecUserSignals,
} from '@/lib/personalizedRecommendations';
import { supabase } from '@/lib/supabase';
import type { LearningPath, LearningPathStep, UserPathEnrollment } from '@/types/features';
import type { Episode, Podcast } from '@/types/podcast';

interface PersonalizedRecommendationsProps {
  mode?: 'full' | 'compact' | 'hosts-only';
}

type EpisodeRow = Episode & {
  podcast?: (Podcast & {
    category?: { id?: string; name_ar?: string } | { id?: string; name_ar?: string }[] | null;
    host?: { id?: string; name_ar?: string; slug?: string; photo_url?: string } | { id?: string; name_ar?: string; slug?: string; photo_url?: string }[] | null;
  }) | null;
};

type HistoryRow = {
  episode_id: string;
  progress_seconds: number;
  completed: boolean;
  episode?: {
    id?: string;
    duration_seconds?: number;
    podcast?: {
      host_id?: string | null;
      host_name?: string | null;
      category?: { name_ar?: string } | { name_ar?: string }[] | null;
    } | null;
  } | null;
};

type FavoritePodcastRow = {
  podcast_id: string;
  podcast?: {
    host_id?: string | null;
    host_name?: string | null;
    category?: { name_ar?: string } | { name_ar?: string }[] | null;
  } | null;
};

type FavoriteEpisodeRow = {
  episode?: {
    podcast?: {
      host_id?: string | null;
      host_name?: string | null;
      category?: { name_ar?: string } | { name_ar?: string }[] | null;
    } | null;
  } | null;
};

const TIME_FILTERS: Array<{ value: ListeningTimeFilter; label: string }> = [
  { value: 'all', label: 'كل المدد' },
  { value: 10, label: '10 د' },
  { value: 15, label: '15 د' },
  { value: 30, label: '30 د' },
  { value: 45, label: '45 د' },
];

const TIME_STORAGE_KEY = 'sada:rec-listen-time:v1';
const REC_CACHE_TTL_MS = 3 * 60 * 1000;

interface RecSnapshot {
  userId: string;
  at: number;
  episodesPool: RecEpisodeInput[];
  hostsPool: RecHostInput[];
  rawSignals: Omit<RecUserSignals, 'availableMinutes' | 'userLevel' | 'interests'>;
}

let recMemoryCache: RecSnapshot | null = null;
let recInFlight: Promise<RecSnapshot> | null = null;

function firstRel<T>(val: T | T[] | null | undefined): T | null {
  if (Array.isArray(val)) return val[0] ?? null;
  return val ?? null;
}

function readStoredTimeFilter(): ListeningTimeFilter {
  try {
    const raw = localStorage.getItem(TIME_STORAGE_KEY);
    if (raw === '10') return 10;
    if (raw === '15') return 15;
    if (raw === '30') return 30;
    if (raw === '45') return 45;
  } catch {
    // Storage is optional.
  }
  return 'all';
}

function mapEpisodeRow(row: EpisodeRow): RecEpisodeInput | null {
  if (!row.audio_url) return null;
  const pod = firstRel(row.podcast);
  const cat = firstRel(pod?.category);
  const host = firstRel(pod?.host);
  return {
    id: row.id,
    podcastId: row.podcast_id,
    title: row.title,
    audioUrl: row.audio_url,
    durationSeconds: row.duration_seconds || 0,
    publishedAt: row.published_at,
    playsCount: row.plays_count || 0,
    imageUrl: row.image_url,
    podcastTitle: pod?.title || 'بودكاست',
    podcastCoverUrl: pod?.cover_url || null,
    categoryId: pod?.category_id ?? null,
    categoryName: cat?.name_ar ?? null,
    podcastType: pod?.type ?? null,
    audienceLevel: pod?.audience_level ?? null,
    hostId: pod?.host_id ?? host?.id ?? null,
    hostName: host?.name_ar ?? pod?.host_name ?? null,
    hostSlug: host?.slug ?? null,
    hostPhotoUrl: host ? hostPhotoUrl(host) : null,
    rawEpisode: row,
    rawPodcast: pod ?? undefined,
  };
}

function mapHostRow(row: HostCatalogRow): RecHostInput {
  return {
    id: row.id,
    nameAr: row.name_ar,
    slug: row.slug,
    titleAr: row.title_ar,
    specialtyAr: row.specialty_ar,
    photoUrl: hostPhotoUrl(row),
    isVerified: row.is_verified,
    categoryId: row.category_id,
    categoryName: row.category?.name_ar ?? null,
    podcastCategories: row.categories || [],
    episodesCount: row.episodes_count || 0,
    totalPlays: row.total_plays || 0,
  };
}

export function PersonalizedRecommendations({ mode = 'full' }: PersonalizedRecommendationsProps) {
  const { user, profile } = useAuth();
  const { currentEpisode, isPlaying, playEpisode, togglePlay } = useAudioPlayer();
  const userId = user?.id;

  const [availableMinutes, setAvailableMinutes] = useState<ListeningTimeFilter>(readStoredTimeFilter);
  const cachedForUser = recMemoryCache && recMemoryCache.userId === userId && Date.now() - recMemoryCache.at < REC_CACHE_TTL_MS
    ? recMemoryCache
    : null;
  const [loading, setLoading] = useState(!cachedForUser);
  const [episodesPool, setEpisodesPool] = useState<RecEpisodeInput[]>(cachedForUser?.episodesPool ?? []);
  const [hostsPool, setHostsPool] = useState<RecHostInput[]>(cachedForUser?.hostsPool ?? []);
  const [rawSignals, setRawSignals] = useState<Omit<RecUserSignals, 'availableMinutes' | 'userLevel' | 'interests'> | null>(
    cachedForUser?.rawSignals ?? null
  );

  const loadRecommendations = useCallback(async () => {
    if (!userId) {
      setLoading(false);
      return;
    }
    if (recMemoryCache && recMemoryCache.userId === userId && Date.now() - recMemoryCache.at < REC_CACHE_TTL_MS) {
      setEpisodesPool(recMemoryCache.episodesPool);
      setHostsPool(recMemoryCache.hostsPool);
      setRawSignals(recMemoryCache.rawSignals);
      setLoading(false);
      return;
    }
    setLoading(true);
    try {
      if (!recInFlight) {
        recInFlight = (async (): Promise<RecSnapshot> => {
      const [
        historyRes,
        favPodsRes,
        favEpsRes,
        followsRes,
        bookmarksRes,
        reviewAttemptsRes,
        feedbackRes,
        pathsRes,
        stepsRes,
        enrollRes,
        stepProgRes,
        catRes,
        popularEpsRes,
        recentEpsRes,
        hostRows,
      ] = await Promise.all([
        supabase
          .from('listening_history')
          .select('episode_id,progress_seconds,completed,episode:episodes(id,duration_seconds,podcast:podcasts(host_id,host_name,category:categories(name_ar)))')
          .eq('user_id', userId)
          .limit(300),
        supabase
          .from('favorites')
          .select('podcast_id,podcast:podcasts(host_id,host_name,category:categories(name_ar))')
          .eq('user_id', userId),
        supabase
          .from('episode_favorites')
          .select('episode:episodes(podcast:podcasts(host_id,host_name,category:categories(name_ar)))')
          .eq('user_id', userId)
          .limit(100),
        supabase
          .from('host_follows')
          .select('host_id')
          .eq('user_id', userId),
        supabase
          .from('episode_bookmarks')
          .select('episode_id,episode:episodes(podcast:podcasts(category:categories(name_ar)))')
          .eq('user_id', userId)
          .limit(300),
        supabase
          .from('episode_review_attempts')
          .select('episode_id,score')
          .eq('user_id', userId)
          .lt('score', 2)
          .order('created_at', { ascending: false })
          .limit(200),
        supabase
          .from('recommendation_feedback')
          .select('item_type,item_id')
          .eq('user_id', userId)
          .limit(500),
        supabase.from('learning_paths').select('id,title,category_id'),
        supabase.from('learning_path_steps').select('id,path_id,step_order,stage,step_type,linked_episode_id').order('step_order', { ascending: true }),
        supabase.from('user_path_enrollments').select('path_id').eq('user_id', userId),
        supabase.from('user_path_step_progress').select('step_id').eq('user_id', userId),
        supabase.from('categories').select('id,name_ar'),
        supabase
          .from('episodes')
          .select('*,podcast:podcasts(*,category:categories(id,name_ar),host:hosts(id,name_ar,slug,photo_url))')
          .order('plays_count', { ascending: false })
          .limit(60),
        supabase
          .from('episodes')
          .select('*,podcast:podcasts(*,category:categories(id,name_ar),host:hosts(id,name_ar,slug,photo_url))')
          .order('published_at', { ascending: false })
          .limit(60),
        loadHostCatalog().catch(() => [] as HostCatalogRow[]),
      ]);

      const categoryNameById = new Map<string, string>(
        ((catRes.data || []) as Array<{ id: string; name_ar: string }>).map((c) => [c.id, c.name_ar]),
      );

      const completedEpisodeIds = new Set<string>();
      const inProgressEpisodeIds = new Set<string>();
      const completedCategoryCounts = new Map<string, number>();
      const completedHostKeys = new Map<string, number>();

      for (const row of (historyRes.data || []) as unknown as HistoryRow[]) {
        const ep = firstRel(row.episode);
        const dur = ep?.duration_seconds || 0;
        const isDone = Boolean(row.completed || (dur > 0 && row.progress_seconds >= dur * 0.9));
        if (isDone) {
          completedEpisodeIds.add(row.episode_id);
          const pod = firstRel(ep?.podcast);
          const catName = firstRel(pod?.category)?.name_ar;
          if (catName) {
            completedCategoryCounts.set(catName, (completedCategoryCounts.get(catName) || 0) + 1);
          }
          if (pod?.host_id) {
            completedHostKeys.set(pod.host_id, (completedHostKeys.get(pod.host_id) || 0) + 1);
          }
          if (pod?.host_name) {
            const hk = normalizeHostKey(pod.host_name);
            completedHostKeys.set(hk, (completedHostKeys.get(hk) || 0) + 1);
          }
        } else if (row.progress_seconds > 5) {
          inProgressEpisodeIds.add(row.episode_id);
        }
      }

      const favoritePodcastIds = new Set<string>();
      const favoriteCategoryNames = new Set<string>();
      const favoriteHostKeys = new Set<string>();

      for (const fav of (favPodsRes.data || []) as unknown as FavoritePodcastRow[]) {
        favoritePodcastIds.add(fav.podcast_id);
        const pod = firstRel(fav.podcast);
        const catName = firstRel(pod?.category)?.name_ar;
        if (catName) favoriteCategoryNames.add(catName);
        if (pod?.host_id) favoriteHostKeys.add(pod.host_id);
        if (pod?.host_name) favoriteHostKeys.add(normalizeHostKey(pod.host_name));
      }

      for (const favEp of (favEpsRes.data || []) as unknown as FavoriteEpisodeRow[]) {
        const pod = firstRel(firstRel(favEp.episode)?.podcast);
        const catName = firstRel(pod?.category)?.name_ar;
        if (catName) favoriteCategoryNames.add(catName);
        if (pod?.host_id) favoriteHostKeys.add(pod.host_id);
        if (pod?.host_name) favoriteHostKeys.add(normalizeHostKey(pod.host_name));
      }

      const followedHostIds = new Set<string>(
        ((followsRes.data || []) as Array<{ host_id: string }>).map((r) => r.host_id),
      );
      const bookmarkedEpisodeIds = new Set<string>();
      const bookmarkedCategoryNames = new Set<string>();
      for (const row of (bookmarksRes.data || []) as unknown as Array<{
        episode_id: string;
        episode?: { podcast?: { category?: { name_ar?: string } | Array<{ name_ar?: string }> | null } | null } | null;
      }>) {
        bookmarkedEpisodeIds.add(row.episode_id);
        const ep = firstRel(row.episode);
        const pod = firstRel(ep?.podcast);
        const catName = firstRel(pod?.category)?.name_ar;
        if (catName) bookmarkedCategoryNames.add(catName);
      }
      const lowReviewEpisodeIds = new Set<string>(
        ((reviewAttemptsRes.data || []) as Array<{ episode_id: string }>).map((row) => row.episode_id),
      );
      const dismissedEpisodeIds = new Set<string>();
      const dismissedHostIds = new Set<string>();
      for (const row of (feedbackRes.data || []) as Array<{ item_type: 'episode' | 'host'; item_id: string }>) {
        if (row.item_type === 'episode') dismissedEpisodeIds.add(row.item_id);
        if (row.item_type === 'host') dismissedHostIds.add(row.item_id);
      }

      // Build active learning paths context
      const enrolledIds = new Set(((enrollRes.data || []) as UserPathEnrollment[]).map((e) => e.path_id));
      const completedStepIds = new Set(((stepProgRes.data || []) as Array<{ step_id: string }>).map((r) => r.step_id));
      const allSteps = (stepsRes.data || []) as LearningPathStep[];
      const activePaths: RecLearningPathInput[] = [];
      const pathEpisodeIds: string[] = [];

      for (const path of (pathsRes.data || []) as LearningPath[]) {
        if (!enrolledIds.has(path.id)) continue;
        const pSteps = allSteps
          .filter((s) => s.path_id === path.id)
          .sort((a, b) => a.step_order - b.step_order);
        const nextIncomplete = pSteps.find((s) => !completedStepIds.has(s.id));
        if (!nextIncomplete) continue;
        const nextEpIds = new Set<string>(
          pSteps
            .filter((s) => !completedStepIds.has(s.id) && s.step_type === 'podcast' && Boolean(s.linked_episode_id))
            .map((s) => s.linked_episode_id as string),
        );
        nextEpIds.forEach((id) => pathEpisodeIds.push(id));
        activePaths.push({
          pathId: path.id,
          pathTitle: path.title,
          categoryName: path.category_id ? categoryNameById.get(path.category_id) ?? null : null,
          stageNumber: normalizeLearningStage(nextIncomplete.stage),
          nextEpisodeIds: nextEpIds,
        });
      }

      // Merge episode candidates & ensure path episodes are included
      const episodeMap = new Map<string, RecEpisodeInput>();
      for (const row of [...(popularEpsRes.data || []), ...(recentEpsRes.data || [])] as EpisodeRow[]) {
        const mapped = mapEpisodeRow(row);
        if (mapped && !episodeMap.has(mapped.id)) {
          episodeMap.set(mapped.id, mapped);
        }
      }

      const missingPathEpIds = pathEpisodeIds.filter((id) => !episodeMap.has(id));
      if (missingPathEpIds.length > 0) {
        const { data: extraPathEps } = await supabase
          .from('episodes')
          .select('*,podcast:podcasts(*,category:categories(id,name_ar),host:hosts(id,name_ar,slug,photo_url))')
          .in('id', missingPathEpIds.slice(0, 30));
        for (const row of (extraPathEps || []) as EpisodeRow[]) {
          const mapped = mapEpisodeRow(row);
          if (mapped) episodeMap.set(mapped.id, mapped);
        }
      }

      const snapshot: RecSnapshot = {
        userId,
        at: Date.now(),
        episodesPool: Array.from(episodeMap.values()),
        hostsPool: hostRows.map(mapHostRow),
        rawSignals: {
          completedEpisodeIds,
          inProgressEpisodeIds,
          bookmarkedEpisodeIds,
          bookmarkedCategoryNames,
          lowReviewEpisodeIds,
          dismissedEpisodeIds,
          dismissedHostIds,
          completedCategoryCounts,
          completedHostKeys,
          favoritePodcastIds,
          favoriteCategoryNames,
          followedHostIds,
          favoriteHostKeys,
          activePaths,
        },
      };
      recMemoryCache = snapshot;
      return snapshot;
        })();
      }
      const snapshot = await recInFlight;
      if (snapshot.userId === userId) {
        setEpisodesPool(snapshot.episodesPool);
        setHostsPool(snapshot.hostsPool);
        setRawSignals(snapshot.rawSignals);
      }
    } catch (err) {
      console.error('Failed to load personalized recommendations', err);
    } finally {
      recInFlight = null;
      setLoading(false);
    }
  }, [userId]);

  useEffect(() => {
    void loadRecommendations();
  }, [loadRecommendations]);

  const handleSelectTime = (val: ListeningTimeFilter) => {
    setAvailableMinutes(val);
    try {
      localStorage.setItem(TIME_STORAGE_KEY, String(val));
    } catch {
      // Storage is optional.
    }
  };

  const dismissRecommendation = async (
    itemType: 'episode' | 'host',
    itemId: string,
  ) => {
    if (!userId) return;
    const { error } = await supabase
      .from('recommendation_feedback')
      .upsert({
        user_id: userId,
        item_type: itemType,
        item_id: itemId,
        reason: 'not_interested',
      }, { onConflict: 'user_id,item_type,item_id' });
    if (error) {
      console.error('Saving recommendation feedback failed:', error);
      return;
    }
    setRawSignals((current) => {
      if (!current) return current;
      const updated = itemType === 'episode'
        ? { ...current, dismissedEpisodeIds: new Set([...current.dismissedEpisodeIds, itemId]) }
        : { ...current, dismissedHostIds: new Set([...current.dismissedHostIds, itemId]) };
      if (recMemoryCache && recMemoryCache.userId === userId) {
        recMemoryCache = { ...recMemoryCache, rawSignals: updated };
      }
      return updated;
    });
  };

  const result = useMemo(() => {
    if (!rawSignals) return { episodes: [], hosts: [] };
    const signals: RecUserSignals = {
      ...rawSignals,
      userLevel: levelFromXp(profile?.xp || 0),
      interests: profile?.interests || [],
      availableMinutes,
    };
    return buildPersonalizedRecommendations(episodesPool, hostsPool, signals, {
      episodeLimit: mode === 'compact' ? 4 : 8,
      hostLimit: mode === 'compact' ? 4 : 6,
    });
  }, [rawSignals, profile?.xp, profile?.interests, availableMinutes, episodesPool, hostsPool, mode]);

  if (!userId) return null;

  const hasAnySignal = Boolean(
    (profile?.interests?.length || 0) > 0
    || (rawSignals?.completedEpisodeIds.size || 0) > 0
    || (rawSignals?.favoritePodcastIds.size || 0) > 0
    || (rawSignals?.followedHostIds.size || 0) > 0
    || (rawSignals?.activePaths.length || 0) > 0,
  );

  if (!loading && !hasAnySignal && result.episodes.length === 0 && result.hosts.length === 0) {
    return null;
  }

  const handlePlayEp = (ep: RecEpisodeInput) => {
    if (!ep.rawEpisode) return;
    if (currentEpisode?.id === ep.id) {
      togglePlay();
    } else {
      playEpisode(ep.rawEpisode, ep.rawPodcast);
    }
  };

  if (mode === 'hosts-only') {
    if (loading || result.hosts.length === 0) return null;
    return (
      <section className="mb-8 animate-fade-in-up" aria-label="مقدمون مقترحون لك">
        <div className="mb-3 flex flex-col gap-1 sm:flex-row sm:items-end sm:justify-between">
          <div className="flex items-center gap-2">
            <Sparkles size={18} className="text-accent-500" />
            <h2 className="text-base font-extrabold text-neutral-900 dark:text-white sm:text-lg">
              مقدمون مقترحون لك
            </h2>
          </div>
          <p className="text-xs text-neutral-500 dark:text-neutral-400">
            حسب اهتماماتك ومساراتك واستماعك
          </p>
        </div>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 sm:gap-4 lg:grid-cols-3">
          {result.hosts.map(({ host, reasonText }) => (
            <Link key={host.id} to={`/hosts/${host.slug}`} className="group block">
              <Card hover className="h-full !p-3.5 sm:!p-4">
                <div className="flex items-center gap-3">
                  <div className="relative h-12 w-12 flex-shrink-0 overflow-hidden rounded-full bg-primary-100 ring-1 ring-neutral-200/80 dark:bg-primary-900/30 dark:ring-neutral-700/80">
                    <div className="flex h-full w-full items-center justify-center text-lg font-extrabold text-primary-700 dark:text-primary-200">
                      {host.nameAr.charAt(0)}
                    </div>
                    {host.photoUrl && (
                      <OptimizedImage
                        src={host.photoUrl}
                        alt={host.nameAr}
                        width={96}
                        className="absolute inset-0 h-full w-full object-cover"
                      />
                    )}
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-1.5">
                      <p className="truncate text-sm font-bold text-neutral-900 transition-colors group-hover:text-primary-600 dark:text-white">
                        {host.titleAr ? `${host.titleAr} ${host.nameAr}` : host.nameAr}
                      </p>
                      {host.isVerified && <BadgeCheck size={14} className="shrink-0 text-primary-600" />}
                    </div>
                    <p className="mt-0.5 truncate text-xs text-neutral-500 dark:text-neutral-400">
                      {host.specialtyAr || host.categoryName || 'مقدّم بودكاست'}
                    </p>
                  </div>
                </div>
                <p className="mt-3 line-clamp-2 rounded-xl bg-primary-50/80 px-2.5 py-2 text-[11px] font-medium leading-5 text-primary-800 dark:bg-primary-950/30 dark:text-primary-200">
                  {reasonText}
                </p>
              </Card>
            </Link>
          ))}
        </div>
      </section>
    );
  }

  return (
    <section className="mb-8 animate-fade-in-up" aria-label="اقتراحات مخصصة لك">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between mb-4">
        <div>
          <div className="flex items-center gap-2">
            <Sparkles size={18} className="text-accent-500" />
            <h2 className="text-lg font-extrabold text-neutral-900 dark:text-white">
              اقتراحات مخصصة لك
            </h2>
          </div>
          <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">
            حلقات ومقدّمون مختارون بناءً على اهتماماتك، مساراتك، المفضلة، وما أكملته سابقاً
          </p>
        </div>

        <div className="flex items-center gap-2 flex-wrap">
          <span className="inline-flex items-center gap-1 text-xs font-semibold text-neutral-500 dark:text-neutral-400">
            <Clock size={13} />
            الوقت المتاح:
          </span>
          <div className="inline-flex rounded-xl bg-neutral-100 dark:bg-neutral-800 p-1">
            {(mode === 'compact' ? TIME_FILTERS.filter((f) => f.value === 'all' || f.value === 15 || f.value === 30) : TIME_FILTERS).map((option) => (
              <button
                key={String(option.value)}
                type="button"
                onClick={() => handleSelectTime(option.value)}
                className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-bold transition ${
                  availableMinutes === option.value
                    ? 'bg-white dark:bg-neutral-900 text-primary-600 dark:text-primary-400 shadow-sm'
                    : 'text-neutral-500 dark:text-neutral-400 hover:text-neutral-800 dark:hover:text-neutral-200'
                }`}
              >
                {option.label}
              </button>
            ))}
          </div>
          {mode === 'compact' && (
            <Link
              to="/podcasts"
              className="inline-flex min-h-9 items-center gap-1 text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline mr-1"
            >
              عرض الكل
              <ArrowLeft size={13} />
            </Link>
          )}
        </div>
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
          {[1, 2, 3, 4].map((i) => (
            <div key={i} className="h-40 rounded-2xl bg-neutral-100 dark:bg-neutral-800/60 animate-pulse" />
          ))}
        </div>
      ) : result.episodes.length === 0 ? (
        <Card className="text-center py-6">
          <p className="text-sm text-neutral-600 dark:text-neutral-400">
            {availableMinutes !== 'all'
              ? `لا توجد حلقات مقترحة بمدة أقل من ${availableMinutes} دقيقة حالياً.`
              : 'استمع لبعض الحلقات أو حدّد اهتماماتك لتظهر لك اقتراحات أدق.'}
          </p>
          {availableMinutes !== 'all' && (
            <button
              type="button"
              onClick={() => handleSelectTime('all')}
              className="mt-2 inline-flex min-h-9 items-center text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline"
            >
              عرض كل المدد
            </button>
          )}
        </Card>
      ) : (
        <div className={mode === 'compact' ? 'grid grid-cols-1 sm:grid-cols-2 2xl:grid-cols-4 gap-3 sm:gap-4' : 'grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-3 sm:gap-4'}>
          {result.episodes.map(({ episode, durationMinutes, reasonText }) => {
            const isPlayingThis = currentEpisode?.id === episode.id && isPlaying;
            const cover = episode.imageUrl || episode.podcastCoverUrl || episode.hostPhotoUrl || '';
            return (
              <Card key={episode.id} hover className="!p-3 sm:!p-4 flex h-full flex-col">
                <div className="flex items-start gap-3">
                  <button
                    type="button"
                    onClick={() => handlePlayEp(episode)}
                    aria-label={isPlayingThis ? `إيقاف ${episode.title}` : `تشغيل ${episode.title}`}
                    className="group relative h-14 w-14 flex-shrink-0 overflow-hidden rounded-xl bg-primary-100 dark:bg-primary-900/30 sm:h-16 sm:w-16"
                  >
                    <div className="flex h-full w-full items-center justify-center text-primary-600">
                      <Headphones size={20} />
                    </div>
                    {cover && (
                      <OptimizedImage
                        src={cover}
                        alt={episode.title}
                        width={120}
                        className="absolute inset-0 h-full w-full object-cover"
                      />
                    )}
                    <div className="absolute inset-0 flex items-center justify-center bg-black/35 text-white transition group-hover:bg-black/50">
                      {isPlayingThis ? <Pause size={18} fill="currentColor" /> : <Play size={18} fill="currentColor" className="ms-0.5" />}
                    </div>
                  </button>

                  <div className="min-w-0 flex-1">
                    <Link
                      to={`/podcasts/${episode.podcastId}`}
                      className="line-clamp-2 text-sm font-bold leading-6 text-neutral-900 transition-colors hover:text-primary-600 dark:text-white"
                    >
                      {episode.title}
                    </Link>
                    <p className="mt-0.5 truncate text-xs text-neutral-500 dark:text-neutral-400">
                      {episode.podcastTitle}
                      {episode.hostName ? ` • ${episode.hostName}` : ''}
                    </p>
                    <div className="mt-1.5 flex flex-wrap items-center gap-x-2 gap-y-1">
                      {durationMinutes > 0 && (
                        <span className="inline-flex items-center gap-1 text-[11px] font-semibold text-neutral-500 dark:text-neutral-400">
                          <Clock size={11} />
                          {durationMinutes} دقيقة
                        </span>
                      )}
                      {episode.categoryName && (
                        <span className="inline-flex items-center rounded-full bg-neutral-100 px-2 py-0.5 text-[10px] font-bold text-neutral-600 dark:bg-neutral-800 dark:text-neutral-300">
                          {episode.categoryName}
                        </span>
                      )}
                    </div>
                  </div>
                </div>

                <p className="mt-3 line-clamp-2 rounded-xl bg-primary-50/80 px-2.5 py-2 text-[11px] font-medium leading-5 text-primary-800 dark:bg-primary-950/30 dark:text-primary-200 sm:text-xs sm:leading-relaxed">
                  {reasonText}
                </p>

                <div className="mt-3 flex flex-wrap items-center gap-1.5 border-t border-neutral-100 pt-2.5 dark:border-neutral-800">
                  <button
                    type="button"
                    onClick={() => handlePlayEp(episode)}
                    className="inline-flex min-h-9 items-center gap-1.5 rounded-lg px-2 text-xs font-bold text-primary-600 transition-colors hover:bg-primary-50 dark:text-primary-400 dark:hover:bg-primary-900/20"
                  >
                    {isPlayingThis ? <Pause size={13} /> : <Play size={13} />}
                    {isPlayingThis ? 'إيقاف مؤقت' : 'استمع الآن'}
                  </button>
                  <button
                    type="button"
                    onClick={() => void dismissRecommendation('episode', episode.id)}
                    aria-label={`إخفاء اقتراح ${episode.title}`}
                    title="مش مهتم"
                    className="inline-flex min-h-9 items-center gap-1.5 rounded-lg px-2 text-[11px] font-bold text-neutral-500 transition-colors hover:bg-neutral-100 hover:text-neutral-700 dark:text-neutral-400 dark:hover:bg-neutral-800 dark:hover:text-neutral-200 sm:ms-auto"
                  >
                    <X size={12} />
                    <span>مش مهتم</span>
                  </button>
                </div>
              </Card>
            );
          })}
        </div>
      )}

      {/* Recommended Hosts strip inside full/compact views */}
      {result.hosts.length > 0 && (
        <div className="mt-6 border-t border-neutral-200/80 pt-5 dark:border-neutral-800/80">
          <div className="mb-3 flex items-center justify-between gap-2">
            <h3 className="flex items-center gap-1.5 text-sm font-extrabold text-neutral-800 dark:text-neutral-200">
              <UserCheck size={15} className="text-primary-600" />
              مقدّمون مقترحون لك
            </h3>
            <Link to="/hosts" className="inline-flex min-h-9 items-center text-xs font-bold text-primary-600 hover:underline dark:text-primary-400">
              كل المقدّمين
            </Link>
          </div>
          <div className={mode === 'compact' ? 'grid grid-cols-1 gap-3 sm:grid-cols-2 sm:gap-4 2xl:grid-cols-4' : 'grid grid-cols-1 gap-3 sm:grid-cols-2 sm:gap-4 lg:grid-cols-3'}>
            {result.hosts.map(({ host, reasonText }) => (
              <Link key={host.id} to={`/hosts/${host.slug}`} className="group block">
                <Card hover className="h-full !p-3.5">
                  <div className="flex items-center gap-3">
                    <div className="relative h-11 w-11 flex-shrink-0 overflow-hidden rounded-full bg-primary-100 ring-1 ring-neutral-200/80 dark:bg-primary-900/30 dark:ring-neutral-700/80">
                      <div className="flex h-full w-full items-center justify-center text-base font-extrabold text-primary-700 dark:text-primary-200">
                        {host.nameAr.charAt(0)}
                      </div>
                      {host.photoUrl && (
                        <OptimizedImage
                          src={host.photoUrl}
                          alt={host.nameAr}
                          width={96}
                          className="absolute inset-0 h-full w-full object-cover"
                        />
                      )}
                    </div>
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-1.5">
                        <p className="truncate text-sm font-bold text-neutral-900 transition-colors group-hover:text-primary-600 dark:text-white">
                          {host.titleAr ? `${host.titleAr} ${host.nameAr}` : host.nameAr}
                        </p>
                        {host.isVerified && <BadgeCheck size={14} className="shrink-0 text-primary-600" />}
                      </div>
                      <p className="mt-0.5 truncate text-xs text-neutral-500 dark:text-neutral-400">
                        {host.specialtyAr || host.categoryName || 'مقدّم بودكاست'}
                      </p>
                    </div>
                  </div>
                  <p className="mt-2.5 line-clamp-2 rounded-xl bg-primary-50/80 px-2.5 py-2 text-[11px] font-medium leading-5 text-primary-800 dark:bg-primary-950/30 dark:text-primary-200">
                    {reasonText}
                  </p>
                </Card>
              </Link>
            ))}
          </div>
        </div>
      )}
    </section>
  );
}
