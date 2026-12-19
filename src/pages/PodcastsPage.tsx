import { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Search, Headphones, X, SlidersHorizontal, ChevronLeft, ChevronRight, Sparkles, Play } from 'lucide-react';
import { Layout } from '@/components/layout';
import { PodcastCard } from '@/components/PodcastCard';
import { CarouselSection } from '@/components/CarouselSection';
import { FeaturedHosts } from '@/components/FeaturedHosts';
import { OptimizedImage } from '@/components/OptimizedImage';
import { PersonalizedRecommendations } from '@/components/PersonalizedRecommendations';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { supabase } from '@/lib/supabase';
import { readCatalogCache, writeCatalogCache } from '@/lib/catalogCache';
import { loadFallbackEpisodeCounts } from '@/lib/podcastFeed';
import { matchesAnyArabicSearch } from '@/lib/arabicSearch';
import { hostPhotoUrl } from '@/lib/hostPhotos';
import type { Podcast, Category, Episode, ListeningHistory } from '@/types/podcast';
import { typeLabels, interestToCategoryMap } from '@/types/podcast';
import {
  PODCAST_LEVELS,
  normalizePodcastLevel,
  podcastLevelLabel,
  type PodcastLevel,
} from '@/lib/podcastLevels';

type FilterLevel = 'all' | PodcastLevel;
type CategoryWithCount = Category & { podcast_count?: number };
type SortBy = 'newest' | 'alpha';

interface TopicEpisode {
  id: string;
  title: string;
  podcast_id: string;
  audio_url?: string;
  duration_seconds?: number;
  image_url?: string | null;
  podcast?: {
    id: string;
    title: string;
    cover_url?: string | null;
    host_name?: string | null;
    host?: { slug?: string | null; photo_url?: string | null; cover_url?: string | null } | null;
  } | null;
}

const TOPICS = [
  { key: 'body-language', label: 'لغة الجسد', hint: 'حلقات مختارة من أكثر من بودكاست' },
  { key: 'communication-arts', label: 'فنون التواصل', hint: 'بودكاستات التواصل والإقناع' },
  { key: 'influence', label: 'الإقناع والتأثير', hint: 'حلقات عن فن التأثير' },
] as const;
type TopicKey = (typeof TOPICS)[number]['key'];
const isTopicKey = (value: string): value is TopicKey => TOPICS.some((topic) => topic.key === value);

const PAGE_SIZE = 24;
const SECTION_SIZE = 8;
const CATEGORY_SECTION_LIMIT = 4;

/** Communication shows are grouped by what the show actually is, not by a loose keyword. */
const isCommunicationPodcast = (podcast: Podcast): boolean =>
  podcast.type === 'communication' ||
  /فن العلاقات|The Art of Communication|من زكاها/.test(podcast.title);

function normalizePodcastTitle(value: string): string {
  return value.normalize('NFKC')
    .replace(/[ظ‹ظŒظچظژظڈظگظ‘ظ’ظ€]/g, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim()
    .toLocaleLowerCase('ar');
}

function podcastDedupScore(podcast: Podcast): number {
  return (podcast.episodes_count || 0) * 1000 + (podcast.host_name?.trim() ? 10 : 0) + (podcast.description?.trim() ? 1 : 0);
}

function pickBestDuplicate(group: Podcast[]): Podcast {
  return [...group].sort((a, b) => podcastDedupScore(b) - podcastDedupScore(a))[0];
}

/** Hide exact/cover duplicates so the catalog never shows repeated shows. */
function deduplicateIdenticalShows(podcasts: Podcast[]): Podcast[] {
  const byTitle = new Map<string, Podcast[]>();
  podcasts.forEach((podcast) => {
    const key = normalizePodcastTitle(podcast.title);
    const group = byTitle.get(key) || [];
    group.push(podcast);
    byTitle.set(key, group);
  });

  const titleDeduped = [...byTitle.values()].map(pickBestDuplicate);

  const byCover = new Map<string, Podcast[]>();
  const noCover: Podcast[] = [];
  titleDeduped.forEach((podcast) => {
    const cover = (podcast.cover_url || '').trim();
    if (!cover) {
      noCover.push(podcast);
      return;
    }
    const group = byCover.get(cover) || [];
    group.push(podcast);
    byCover.set(cover, group);
  });

  // Shared artwork alone is not proof of a duplicate: different shows from the
  // same presenter often reuse one cover. Drop only empty shells that share a
  // cover with a real show; keep every show that actually has episodes.
  return [...byCover.values()]
    .flatMap((group) => {
      if (group.length < 2) return group;
      const live = group.filter((podcast) => (podcast.episodes_count || 0) > 0);
      return live.length > 0 ? live : [pickBestDuplicate(group)];
    })
    .concat(noCover);
}


function TopicEpisodeCard({
  episode,
  compact,
  onPlay,
}: {
  episode: TopicEpisode;
  compact?: boolean;
  onPlay: () => void;
}) {
  const hostPhoto = hostPhotoUrl(episode.podcast?.host);
  const cover = episode.image_url || episode.podcast?.cover_url || hostPhoto;
  const fallbackCover = episode.podcast?.cover_url || hostPhoto;
  return (
    <button
      onClick={onPlay}
      className={`group text-right card-base p-3 card-hover ${compact ? 'w-72 flex-shrink-0' : 'w-full'}`}
    >
      <div className="relative w-full h-32 rounded-xl overflow-hidden mb-2 bg-neutral-200 dark:bg-neutral-800">
        <div className="absolute inset-0 bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white/90" aria-hidden="true">
          <Headphones size={30} />
        </div>
        {cover ? (
          <OptimizedImage
            src={cover}
            fallbackSrc={fallbackCover}
            alt={episode.title}
            width={480}
            sizes="(max-width: 640px) 80vw, 288px"
            className="relative z-10 w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
          />
        ) : (
          <div className="w-full h-full bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white/90 text-3xl font-extrabold">
            <Headphones size={30} />
          </div>
        )}
        <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent" />
        <div className="absolute bottom-2 left-2 w-9 h-9 rounded-full bg-primary-600 text-white flex items-center justify-center shadow-lg">
          <Play size={16} fill="currentColor" />
        </div>
      </div>
      <p className="text-sm font-bold text-neutral-900 dark:text-white line-clamp-2">{episode.title}</p>
      <p className="text-xs text-neutral-500 dark:text-neutral-400 truncate mt-0.5">
        {episode.podcast?.title || 'بودكاست'}
      </p>
    </button>
  );
}

export default function PodcastsPage() {
  const { user, profile } = useAuth();
  const { playEpisode } = useAudioPlayer();

  // Paint the last good catalog from localStorage immediately, then refresh it
  // in the background. The first visit is unchanged; every revisit is instant.
  const cachedCatalog = useRef(readCatalogCache()).current;
  const [allPodcasts, setAllPodcasts] = useState<Podcast[]>(
    deduplicateIdenticalShows(cachedCatalog?.podcasts || [])
  );
  const [categories, setCategories] = useState<CategoryWithCount[]>(
    (cachedCatalog?.categories || []) as CategoryWithCount[]
  );
  const [continueEpisodes, setContinueEpisodes] = useState<(Episode & { podcast?: Podcast })[]>([]);
  const [topicEpisodes, setTopicEpisodes] = useState<Record<TopicKey, TopicEpisode[]>>({
    'body-language': [],
    'communication-arts': [],
    influence: [],
  });
  const [topicError, setTopicError] = useState(false);

  const topicEpisodesLoadedRef = useRef(false);
  const [loading, setLoading] = useState(!cachedCatalog);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [favorites, setFavorites] = useState<Set<string>>(new Set());

  // The website header searches through ?q=, so a deep link arrives pre-filled.
  const [searchParams] = useSearchParams();
  const queryParam = searchParams.get('q') || '';
  const [searchQuery, setSearchQuery] = useState(queryParam);
  useEffect(() => { setSearchQuery(queryParam); }, [queryParam]);
  // `all`, a category name, or `topic:<key>` â€” one selection drives the strip.
  const [selection, setSelection] = useState<string>('all');
  const [filterType, setFilterType] = useState<string>('all');
  const [filterLevel, setFilterLevel] = useState<FilterLevel>('all');
  const [sortBy, setSortBy] = useState<SortBy>('newest');
  const [showFilters, setShowFilters] = useState(false);
  const [visibleCount, setVisibleCount] = useState(PAGE_SIZE);
  const [categorySectionLimit, setCategorySectionLimit] = useState(CATEGORY_SECTION_LIMIT);

  // Painting hundreds of covers at once starves the connection and makes
  // starting playback feel slow. Show a page at a time instead.
  useEffect(() => {
    setVisibleCount(PAGE_SIZE);
  }, [searchQuery, selection, filterType, filterLevel, sortBy]);

  useEffect(() => {
    setCategorySectionLimit(CATEGORY_SECTION_LIMIT);
  }, [searchQuery, selection]);

  // A horizontal chip row in an RTL page does not respond to a normal mouse
  // wheel. Translate vertical wheel movement into horizontal scrolling, while
  // still letting the page scroll once either end is reached.
  const categoryStripRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const strip = categoryStripRef.current;
    if (!strip) return;
    const onWheel = (event: WheelEvent) => {
      if (Math.abs(event.deltaX) > Math.abs(event.deltaY)) return;
      const maxScroll = strip.scrollWidth - strip.clientWidth;
      if (maxScroll <= 1) return;
      const delta = event.deltaMode === 1 ? event.deltaY * 16 : event.deltaY;
      const atStart = strip.scrollLeft >= -1 && delta < 0;
      const atEnd = strip.scrollLeft <= -maxScroll + 1 && delta > 0;
      if (atStart || atEnd) return;
      event.preventDefault();
      strip.scrollLeft -= delta;
    };
    strip.addEventListener('wheel', onWheel, { passive: false });
    return () => strip.removeEventListener('wheel', onWheel);
  }, []);

  const scrollChips = (direction: 'next' | 'prev') => {
    const strip = categoryStripRef.current;
    if (!strip) return;
    // RTL: scrolling towards later chips means a negative scrollLeft.
    strip.scrollBy({ left: direction === 'next' ? -320 : 320, behavior: 'smooth' });
  };

  const fetchPodcasts = useCallback(async () => {
    setLoadError(null);
    try {
      const [podcastsResult, categoriesResult, favoritesResult] = await Promise.all([
        // Keep the first catalog read limited to data required to render cards.
        supabase
          .from('podcasts')
          .select('id,title,cover_url,type,audience_level,host_name,created_at,category_id,host_id,episodes_count,category:categories(name_ar),host:hosts(id,name_ar,slug,is_verified,photo_url)')
          .order('created_at', { ascending: false })
          .limit(300),
        supabase.from('categories').select('*, podcasts(count)').order('name_ar'),
        user ? supabase.from('favorites').select('podcast_id').eq('user_id', user.id) : Promise.resolve({ data: null, error: null }),
      ]);

      if (podcastsResult.error) throw podcastsResult.error;
      if (categoriesResult.error) throw categoriesResult.error;
      if (favoritesResult.error) {
        console.error('Loading podcast favorites failed:', favoritesResult.error);
      }

      const favSet = new Set<string>();
      (favoritesResult.data || []).forEach((favorite: { podcast_id: string }) => favSet.add(favorite.podcast_id));
      setFavorites(favSet);

      const mappedCategories = ((categoriesResult.data || []) as unknown as (CategoryWithCount & { podcasts?: { count: number }[] })[])
        .map(({ podcasts, ...category }) => ({
          ...category,
          podcast_count: podcasts?.[0]?.count ?? 0,
        }));

      const enriched = ((podcastsResult.data || []) as Record<string, unknown>[])
        .map((podcast) => {
          const id = String(podcast.id);
          return {
            ...podcast,
            episodes_count: Number(podcast.episodes_count) || 0,
            uses_host_feed: false,
            is_favorited: favSet.has(id),
          } as Podcast;
        });
      const deduplicated = deduplicateIdenticalShows(enriched);
      setAllPodcasts(deduplicated);
      setCategories(mappedCategories);

      // Do not cache account-specific favorite state.
      writeCatalogCache(
        deduplicated.map((podcast) => {
          const cachedPodcast = { ...podcast };
          delete cachedPodcast.is_favorited;
          return cachedPodcast;
        }),
        mappedCategories,
      );

      // Episode feeds can be large; resolve fallback counts only after the
      // catalog is already visible.
      setLoading(false);
      void loadFallbackEpisodeCounts().then((fallbackCounts) => {
        setAllPodcasts((current) =>
          deduplicateIdenticalShows(current.map((podcast) => {
            const direct = Number(podcast.episodes_count) || 0;
            const fallback = fallbackCounts[podcast.id] || 0;
            return {
              ...podcast,
              episodes_count: direct || fallback,
              uses_host_feed: direct === 0 && fallback > 0,
            };
          }))
        );
      });
    } catch (error) {
      console.error('Loading podcast catalog failed:', error);
      setLoadError(error instanceof Error ? error.message : 'تعذّر تحميل الكتالوج');
      setLoading(false);
    }
  }, [user]);

  // Topic rails are built from real episode titles. A podcast is never
  // relabelled as "body language" just because it has one such episode.
  const fetchTopicEpisodes = useCallback(async () => {
    if (topicEpisodesLoadedRef.current) return;
    topicEpisodesLoadedRef.current = true;
    // Keep these Deferred topics off the catalog/Quick Play path entirely:
    // ILIKE across the full episodes table can hit the Supabase statement
    // timeout on first load. Without ORDER BY the database can stop after the
    // LIMIT instead of sorting every match.
    const select = 'id,title,podcast_id,audio_url,duration_seconds,image_url,published_at,podcast:podcasts(id,title,cover_url,host_name,host:hosts(id,name_ar,slug,photo_url,cover_url,is_verified))';
    const [body, bodyAlt, influence] = await Promise.all([
      supabase.from('episodes').select(select).ilike('title', '%لغة الجسد%').limit(30),
      supabase.from('episodes').select(select).ilike('title', '%لغة جسدك%').limit(20),
      supabase.from('episodes').select(select).ilike('title', '%الإقناع%').limit(30),
    ]);
    const failed = [body, bodyAlt, influence].some((result) => result.error);
    setTopicError(failed);
    if (failed) {
      [body, bodyAlt, influence].forEach((result) => {
        if (result.error) console.warn('Loading curated podcast episodes failed:', result.error.message);
      });
    }
    const merge = (...groups: (typeof body.data | null)[]) => {
      const seen = new Set<string>();
      const merged: TopicEpisode[] = [];
      groups.forEach((group) => (group || []).forEach((row) => {
        const episode = row as unknown as TopicEpisode;
        if (!episode.id || seen.has(episode.id)) return;
        seen.add(episode.id);
        merged.push(episode);
      }));
      return merged;
    };
    setTopicEpisodes({
      'body-language': merge(body.data, bodyAlt.data),
      'communication-arts': [],
      influence: merge(influence.data),
    });
  }, []);

  const fetchContinueListening = useCallback(async () => {
    if (!user) return;
    const { data: historyData } = await supabase
      .from('listening_history')
      .select('*, episode:episodes(*, podcast:podcasts(*, host:hosts(*)))')
      .eq('user_id', user.id)
      .eq('completed', false)
      .gt('progress_seconds', 5)
      .order('updated_at', { ascending: false })
      .limit(10);

    if (historyData && historyData.length > 0) {
      const episodes = historyData
        .map((h: ListeningHistory & { episode?: Episode & { podcast?: Podcast } }) => {
          if (!h.episode) return null;
          // Carry the saved position so "continue listening" can seek after the
          // stream starts. Other play buttons stay on the instant-start path.
          return { ...h.episode, podcast: h.episode.podcast, resumeAt: h.progress_seconds };
        })
        .filter(Boolean) as (Episode & { podcast?: Podcast; resumeAt?: number })[];
      setContinueEpisodes(episodes);
    }
  }, [user]);

  useEffect(() => {
    fetchPodcasts();
    fetchContinueListening();
  }, [fetchPodcasts, fetchContinueListening]);

  const toggleFavorite = useCallback(async (podcastId: string) => {
    if (!user) return;
    const isFav = favorites.has(podcastId);
    setFavorites((prev) => {
      const next = new Set(prev);
      if (isFav) next.delete(podcastId);
      else next.add(podcastId);
      return next;
    });
    setAllPodcasts((prev) =>
      prev.map((p) => (p.id === podcastId ? { ...p, is_favorited: !isFav } : p))
    );

    if (isFav) {
      await supabase.from('favorites').delete().eq('user_id', user.id).eq('podcast_id', podcastId);
    } else {
      await supabase.from('favorites').insert({ user_id: user.id, podcast_id: podcastId });
    }
  }, [user, favorites]);

  // The DB holds several rows per category name. Merge the duplicates, then
  // show the richest categories first â€” a useful order that stays correct as
  // the catalog grows instead of an arbitrary alphabetical list.
  const categoryOptions = useMemo(() => {
    const merged = new Map<string, CategoryWithCount>();
    categories.forEach((category) => {
      if (!category.name_ar) return;
      const existing = merged.get(category.name_ar);
      if (existing) {
        existing.podcast_count = (existing.podcast_count || 0) + (category.podcast_count || 0);
      } else {
        merged.set(category.name_ar, { ...category });
      }
    });
    return [...merged.values()].sort(
      (a, b) => (b.podcast_count || 0) - (a.podcast_count || 0) || a.name_ar.localeCompare(b.name_ar, 'ar')
    );
  }, [categories]);

  const activeTopic = selection.startsWith('topic:') && isTopicKey(selection.slice(6))
    ? selection.slice(6) as TopicKey
    : null;
  const selectedCategory = activeTopic ? 'all' : selection;

  const communicationPodcasts = useMemo(
    () => allPodcasts.filter(isCommunicationPodcast).sort((a, b) => a.title.localeCompare(b.title, 'ar')),
    [allPodcasts]
  );

  // Category sections: every podcast appears exactly once, under its own
  // category, ordered alphabetically so a category reads like a catalogue.
  const categoryGroups = useMemo(
    () => categoryOptions.map((category) => ({
      name: category.name_ar,
      podcasts: allPodcasts
        .filter((p) => p.category?.name_ar === category.name_ar)
        .sort((a, b) => a.title.localeCompare(b.title, 'ar')),
    })).filter((group) => group.podcasts.length > 0),
    [categoryOptions, allPodcasts]
  );

  // Everything except the level filter. The level chips are built from this
  // set, so they only offer levels that actually exist for the current search,
  // category and type â€” with the number of podcasts each one will show.
  const podcastsBeforeLevelFilter = useMemo(
    () =>
      allPodcasts.filter((p) => {
        if (
          searchQuery &&
          !matchesAnyArabicSearch(
            searchQuery,
            p.title,
            p.host_name,
            p.host?.name_ar,
            p.description,
            p.category?.name_ar,
          )
        ) return false;
        // The categories table contains several rows with the same Arabic name,
        // so filter by the joined name, not by one specific duplicate id.
        if (selectedCategory !== 'all' && p.category?.name_ar !== selectedCategory) return false;
        if (activeTopic === 'communication-arts' && !isCommunicationPodcast(p)) return false;
        if (filterType !== 'all' && p.type !== filterType) return false;
        return true;
      }),
    [allPodcasts, searchQuery, selectedCategory, activeTopic, filterType]
  );

  const typeOptions = useMemo(() => {
    const counts = new Map<string, number>();
    allPodcasts.forEach((p) => {
      if (p.type) counts.set(p.type, (counts.get(p.type) || 0) + 1);
    });
    return [...counts.entries()]
      .map(([value, count]) => ({ value, count, label: typeLabels[value] || value }))
      .sort((a, b) => b.count - a.count || a.label.localeCompare(b.label, 'ar'));
  }, [allPodcasts]);

  const levelOptions = useMemo(() => {
    const counts = new Map<PodcastLevel, number>();
    podcastsBeforeLevelFilter.forEach((p) => {
      const level = normalizePodcastLevel(p.audience_level);
      if (level) counts.set(level, (counts.get(level) || 0) + 1);
    });
    return [
      { value: 'all' as FilterLevel, label: 'الكل', count: podcastsBeforeLevelFilter.length },
      ...PODCAST_LEVELS.filter((level) => counts.has(level)).map((level) => ({
        value: level as FilterLevel,
        label: podcastLevelLabel(level),
        count: counts.get(level) || 0,
      })),
    ];
  }, [podcastsBeforeLevelFilter]);

  // If a new search/category leaves no podcasts at the chosen level, fall back
  // to "all" instead of leaving the user staring at an impossible filter.
  useEffect(() => {
    if (filterLevel !== 'all' && !levelOptions.some((option) => option.value === filterLevel)) {
      setFilterLevel('all');
    }
  }, [filterLevel, levelOptions]);

  const filteredPodcasts = useMemo(() => {
    const list = podcastsBeforeLevelFilter.filter(
      (p) => filterLevel === 'all' || normalizePodcastLevel(p.audience_level) === filterLevel
    );
    const sorted = [...list].sort((a, b) => sortBy === 'alpha'
      ? a.title.localeCompare(b.title, 'ar')
      : new Date(b.created_at).getTime() - new Date(a.created_at).getTime());
    return sorted;
  }, [podcastsBeforeLevelFilter, filterLevel, sortBy]);

  const filteredTopicEpisodes = useMemo(() => {
    if (!activeTopic || activeTopic === 'communication-arts') return [];
    const list = topicEpisodes[activeTopic];
    if (!searchQuery) return list;
    return list.filter((ep) => matchesAnyArabicSearch(searchQuery, ep.title, ep.podcast?.title));
  }, [activeTopic, topicEpisodes, searchQuery]);

  // Recommended: match user interests to category names
  const recommended = useMemo(() => {
    if (!profile?.interests || profile.interests.length === 0) return [];
    const matched = allPodcasts.filter((p) => {
      const catName = p.category?.name_ar;
      return profile.interests.some((interest) => interestToCategoryMap[interest] === catName);
    });
    return matched.slice(0, 12);
  }, [profile?.interests, allPodcasts]);

  const hasActiveFilters = Boolean(searchQuery) || selection !== 'all' || filterType !== 'all' || filterLevel !== 'all';

  const selectFilter = (value: string) => {
    setSelection(value);
    setFilterType('all');
    setFilterLevel('all');
    if (value.startsWith('topic:')) {
      setTopicError(false);
      if (value !== 'topic:communication-arts') void fetchTopicEpisodes();
    }
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const clearFilters = () => {
    setSearchQuery('');
    setSelection('all');
    setFilterType('all');
    setFilterLevel('all');
    setSortBy('newest');
    setTopicError(false);
  };

  const playTopicEpisode = (episode: TopicEpisode) => {
    const ep = episode as unknown as Episode;
    const podcast = episode.podcast as unknown as Podcast | undefined;
    playEpisode(ep, podcast, [ep]);
  };

  const handlePlayEpisodeFromHistory = (ep: Episode & { podcast?: Podcast; resumeAt?: number }) => {
    if (ep.podcast) {
      playEpisode(ep, ep.podcast, continueEpisodes as Episode[], ep.resumeAt || 0);
    }
  };

  const chipClassName = (active: boolean) =>
    `flex-shrink-0 inline-flex min-h-10 items-center justify-center gap-1.5 rounded-xl border px-4 py-2 text-sm font-bold whitespace-nowrap transition-all duration-200 focus-visible:ring-2 focus-visible:ring-primary-500 ${
      active
        ? 'border-primary-600 bg-primary-600 text-white shadow-sm shadow-primary-600/20'
        : 'border-neutral-200 bg-white text-neutral-700 hover:border-primary-300 hover:bg-primary-50 hover:text-primary-700 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-300 dark:hover:border-primary-700 dark:hover:bg-primary-950/40 dark:hover:text-primary-300'
    }`;

  return (
    <Layout title="البودكاست">
      {/* Hero banner */}
      <div className="mb-7 animate-fade-in">
        <div className="relative isolate overflow-hidden rounded-3xl border border-primary-700/20 bg-gradient-to-br from-primary-800 via-primary-700 to-primary-900 px-5 py-6 shadow-xl shadow-primary-950/10 sm:px-7 sm:py-8">
          <div className="pointer-events-none absolute -left-10 -top-14 h-44 w-44 rounded-full bg-accent-400/15 blur-3xl" />
          <div className="pointer-events-none absolute -bottom-20 right-1/3 h-48 w-48 rounded-full bg-white/10 blur-3xl" />
          <div className="relative flex items-center justify-between gap-4">
            <div className="flex min-w-0 items-center gap-4">
              <div className="flex h-14 w-14 flex-shrink-0 items-center justify-center rounded-2xl border border-white/15 bg-white/10 text-white shadow-inner sm:h-16 sm:w-16">
                <Headphones size={28} />
              </div>
              <div className="min-w-0">
                <p className="mb-1 text-xs font-bold tracking-wide text-primary-100/80">استمع، اكتشف، وتعلّم</p>
                <h2 className="text-xl font-extrabold text-white sm:text-2xl">بودكاست Sada</h2>
                <p className="mt-1 text-sm text-primary-100/90">{allPodcasts.length} بودكاست في تطوير الذات</p>
              </div>
            </div>
            <div className="hidden flex-shrink-0 items-center gap-2 rounded-2xl border border-white/15 bg-white/10 px-4 py-3 text-white sm:flex">
              <Sparkles size={17} className="text-accent-300" />
              <span className="text-sm font-bold">محتوى يلهم يومك</span>
            </div>
          </div>
        </div>
      </div>

      {/* Featured Hosts */}
      {!hasActiveFilters && <FeaturedHosts />}

      {/* Search bar */}
      <div className="relative mb-5">
        <Search size={19} className="absolute right-4 top-1/2 -translate-y-1/2 text-neutral-400" />
        <label htmlFor="podcast-search" className="sr-only">ابحث عن بودكاست أو مقدم</label>
        <input
          id="podcast-search"
          type="text"
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          placeholder="ابحث عن بودكاست أو مقدم..."
          className="w-full rounded-2xl border border-neutral-200 bg-white py-3.5 pl-11 pr-12 text-neutral-900 shadow-sm shadow-neutral-900/5 transition-all placeholder:text-neutral-400 hover:border-neutral-300 focus:border-primary-500 focus:outline-none focus:ring-4 focus:ring-primary-500/10 dark:border-neutral-800 dark:bg-neutral-900 dark:text-white dark:hover:border-neutral-700"
        />
        {searchQuery && (
          <button
            onClick={() => setSearchQuery('')}
            aria-label="مسح البحث"
            className="absolute left-3 top-1/2 -translate-y-1/2 rounded-lg p-1 text-neutral-400 transition-colors hover:bg-neutral-100 hover:text-neutral-700 dark:hover:bg-neutral-800 dark:hover:text-neutral-200"
          >
            <X size={18} />
          </button>
        )}
      </div>

      {/* Category + topic strip, then the filter button */}
      <div className="mb-6 flex items-center gap-2 rounded-2xl border border-neutral-200/80 bg-neutral-100/70 p-2 dark:border-neutral-800 dark:bg-neutral-900/60">
        <button
          onClick={() => scrollChips('prev')}
          className="hidden h-9 w-9 flex-shrink-0 items-center justify-center rounded-xl border border-neutral-200 bg-white text-neutral-500 shadow-sm transition-all hover:border-primary-300 hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400 dark:hover:border-primary-700 dark:hover:text-primary-400 sm:flex"
          aria-label="الفئات السابقة"
        >
          <ChevronRight size={17} />
        </button>
        <div
          ref={categoryStripRef}
          role="group"
          aria-label="تصفية حسب الفئة أو الموضوع"
          className="flex min-w-0 flex-1 gap-2 overflow-x-auto overscroll-x-contain scroll-smooth no-scrollbar"
        >
          <button
            onClick={() => selectFilter('all')}
            aria-pressed={selection === 'all'}
            className={chipClassName(selection === 'all')}
          >
            الكل <span className="opacity-70">({allPodcasts.length})</span>
          </button>
          {categoryOptions.map((cat) => (
            <button
              key={cat.id}
              onClick={() => selectFilter(cat.name_ar)}
              aria-pressed={selectedCategory === cat.name_ar}
              className={chipClassName(selectedCategory === cat.name_ar)}
            >
              {cat.name_ar} <span className="opacity-60">({cat.podcast_count || 0})</span>
            </button>
          ))}
          <span className="w-px flex-shrink-0 bg-neutral-200 dark:bg-neutral-700 my-1" aria-hidden="true" />
          {TOPICS.map((topic) => (
            <button
              key={topic.key}
              onClick={() => selectFilter(`topic:${topic.key}`)}
              title={topic.hint}
              aria-pressed={activeTopic === topic.key}
              className={chipClassName(activeTopic === topic.key)}
            >
              <Sparkles size={14} className="flex-shrink-0 opacity-70" />
              {topic.label}
            </button>
          ))}
        </div>
        <button
          onClick={() => scrollChips('next')}
          className="hidden h-9 w-9 flex-shrink-0 items-center justify-center rounded-xl border border-neutral-200 bg-white text-neutral-500 shadow-sm transition-all hover:border-primary-300 hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-400 dark:hover:border-primary-700 dark:hover:text-primary-400 sm:flex"
          aria-label="الفئات التالية"
        >
          <ChevronLeft size={17} />
        </button>
        <button
          onClick={() => setShowFilters(!showFilters)}
          aria-expanded={showFilters}
          className={`flex-shrink-0 inline-flex min-h-10 items-center justify-center gap-1.5 rounded-xl border px-3 py-2 text-sm font-bold transition-all duration-200 ${
            showFilters || filterType !== 'all' || filterLevel !== 'all'
              ? 'border-primary-600 bg-primary-600 text-white shadow-sm shadow-primary-600/20'
              : 'border-neutral-200 bg-white text-neutral-700 hover:border-primary-300 hover:bg-primary-50 hover:text-primary-700 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-300 dark:hover:border-primary-700 dark:hover:bg-primary-950/40 dark:hover:text-primary-300'
          }`}
        >
          <SlidersHorizontal size={16} />
          فلترة
        </button>
      </div>

      {/* Expandable filters */}
      {showFilters && (
        <div className="mb-6 p-4 rounded-2xl bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 animate-fade-in-up">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
            <div>
              <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300 mb-2">النوع</p>
              <div className="flex flex-wrap gap-2">
                <button
                  onClick={() => setFilterType('all')}
                  className={`px-3 py-1.5 rounded-lg text-sm font-semibold transition-all ${
                    filterType === 'all' ? 'bg-primary-600 text-white' : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400'
                  }`}
                >
                  الكل ({allPodcasts.length})
                </button>
                {typeOptions.map((option) => (
                  <button
                    key={option.value}
                    onClick={() => setFilterType(option.value)}
                    className={`px-3 py-1.5 rounded-lg text-sm font-semibold transition-all ${
                      filterType === option.value
                        ? 'bg-primary-600 text-white'
                        : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-200 dark:hover:bg-neutral-700'
                    }`}
                  >
                    {option.label} ({option.count})
                  </button>
                ))}
              </div>
            </div>
            <div>
              <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300 mb-2">
                المستوى <span className="text-xs font-normal text-neutral-400">(حسب البودكاستات المتاحة)</span>
              </p>
              <div className="flex flex-wrap gap-2">
                {levelOptions.map((option) => (
                  <button
                    key={option.value}
                    onClick={() => setFilterLevel(option.value)}
                    className={`px-3 py-1.5 rounded-lg text-sm font-semibold transition-all ${
                      filterLevel === option.value
                        ? 'bg-primary-600 text-white'
                        : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-200 dark:hover:bg-neutral-700'
                    }`}
                  >
                    {option.label} ({option.count})
                  </button>
                ))}
              </div>
            </div>
            <div>
              <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300 mb-2">الترتيب</p>
              <div className="flex flex-wrap gap-2">
                {([['newest', 'الأحدث'], ['alpha', 'أبجدياً']] as [SortBy, string][]).map(([value, label]) => (
                  <button
                    key={value}
                    onClick={() => setSortBy(value)}
                    className={`px-3 py-1.5 rounded-lg text-sm font-semibold transition-all ${
                      sortBy === value
                        ? 'bg-primary-600 text-white'
                        : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-200 dark:hover:bg-neutral-700'
                    }`}
                  >
                    {label}
                  </button>
                ))}
              </div>
            </div>
          </div>
          {hasActiveFilters && (
            <button
              onClick={clearFilters}
              className="mt-3 text-sm font-semibold text-primary-600 dark:text-primary-400 hover:underline"
            >
              مسح كل الفلاتر
            </button>
          )}
        </div>
      )}

      {loadError && allPodcasts.length > 0 && (
        <div role="alert" className="mb-5 flex flex-wrap items-center gap-3 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-800 dark:border-amber-900/50 dark:bg-amber-900/20 dark:text-amber-200">
          <span className="flex-1">تعذّر تحديث الكتالوج. المعروض آخر محتوى متاح.</span>
          <button type="button" onClick={() => { void fetchPodcasts(); }} className="font-bold underline">
            إعادة المحاولة
          </button>
        </div>
      )}
      {loading ? (
        <div className="flex items-center justify-center py-20">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
        </div>
      ) : loadError && allPodcasts.length === 0 ? (
        <div role="alert" className="flex flex-col items-center gap-3 rounded-2xl border border-error-200 bg-error-50 px-5 py-8 text-center text-error-700 dark:border-error-900/50 dark:bg-error-900/20 dark:text-error-300">
          <p>تعذّر تحميل كتالوج البودكاست. تحقق من اتصالك وحاول مرة أخرى.</p>
          <button type="button" onClick={() => { setLoading(true); void fetchPodcasts(); }} className="font-bold underline">
            إعادة المحاولة
          </button>
        </div>
      ) : hasActiveFilters ? (
        // Focused grid view when searching, filtering or browsing a topic
        <div>
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mb-4">
            {activeTopic && activeTopic !== 'communication-arts'
              ? `${filteredTopicEpisodes.length} حلقة`
              : `${filteredPodcasts.length} بودكاست`}
            {filterLevel !== 'all' && (
              <span className="font-bold text-primary-600 dark:text-primary-400">
                {' · '}المستوى: {podcastLevelLabel(filterLevel)}
              </span>
            )}
          </p>

          {activeTopic && activeTopic !== 'communication-arts' ? (
            filteredTopicEpisodes.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-20 text-center">
                <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-400 mb-3">
                  <Search size={28} />
                </div>
                <p className="text-neutral-500 dark:text-neutral-400 font-semibold">
                  {topicError ? 'تعذّر تحميل الحلقات. حاول مرة أخرى.' : 'لا توجد حلقات مطابقة'}
                </p>
                {topicError && (
                  <button
                    type="button"
                    onClick={() => {
                      topicEpisodesLoadedRef.current = false;
                      setTopicError(false);
                      void fetchTopicEpisodes();
                    }}
                    className="mt-3 rounded-xl bg-primary-600 px-4 py-2 text-sm font-bold text-white"
                  >
                    إعادة المحاولة
                  </button>
                )}
              </div>
            ) : (
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
                {filteredTopicEpisodes.slice(0, visibleCount).map((ep) => (
                  <TopicEpisodeCard key={ep.id} episode={ep} onPlay={() => playTopicEpisode(ep)} />
                ))}
              </div>
            )
          ) : filteredPodcasts.length === 0 ? (
            <div className="flex flex-col items-center justify-center py-20 text-center">
              <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-400 mb-3">
                <Search size={28} />
              </div>
              <p className="text-neutral-500 dark:text-neutral-400 font-semibold">
                {filterLevel !== 'all'
                  ? `لا توجد بودكاستات بمستوى ${podcastLevelLabel(filterLevel)} مع الفلاتر الحالية`
                  : 'لا توجد نتائج مطابقة'}
              </p>
              {filterLevel !== 'all' && (
                <button
                  onClick={() => setFilterLevel('all')}
                  className="mt-2 text-sm font-bold text-primary-600 dark:text-primary-400 hover:underline"
                >
                  عرض كل المستويات
                </button>
              )}
            </div>
          ) : (
            <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-4">
              {filteredPodcasts.slice(0, visibleCount).map((p, index) => (
                <PodcastCard key={p.id} podcast={p} onToggleFavorite={toggleFavorite} priority={index < 4} />
              ))}
            </div>
          )}

          {((activeTopic && activeTopic !== 'communication-arts' && filteredTopicEpisodes.length > visibleCount) ||
            (!activeTopic && filteredPodcasts.length > visibleCount)) && (
            <button
              onClick={() => setVisibleCount((count) => count + PAGE_SIZE)}
              className="mt-5 flex w-full items-center justify-center gap-2 rounded-2xl border border-dashed border-primary-200 bg-primary-50/60 py-3 text-sm font-bold text-primary-700 transition-all hover:border-primary-400 hover:bg-primary-100 dark:border-primary-900 dark:bg-primary-950/20 dark:text-primary-300 dark:hover:bg-primary-900/30"
            >
              عرض المزيد (
              {(activeTopic ? filteredTopicEpisodes : filteredPodcasts).length - visibleCount}
              {' متبقٍ'}
            </button>
          )}
        </div>
      ) : (
        // Default view: everything grouped under its own category
        <div>
          {/* Continue listening */}
          {continueEpisodes.length > 0 && (
            <CarouselSection title="أكمل الاستماع" subtitle="عُد إلى حيث توقفت">
              {continueEpisodes.map((ep) => (
                <div key={ep.id} className="flex-shrink-0 w-72 group">
                  <button
                    onClick={() => handlePlayEpisodeFromHistory(ep)}
                    className="card-base p-3 w-full text-right card-hover block"
                  >
                    <div className="relative w-full h-32 rounded-xl overflow-hidden mb-2 bg-neutral-200 dark:bg-neutral-800">
                      <div className="absolute inset-0 bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white/90" aria-hidden="true">
                        <Headphones size={30} />
                      </div>
                      {ep.podcast?.cover_url && (
                        <OptimizedImage
                          src={ep.podcast.cover_url}
                          fallbackSrc={hostPhotoUrl(ep.podcast.host)}
                          alt={ep.podcast.title}
                          width={480}
                          sizes="(max-width: 640px) 80vw, 288px"
                          className="relative z-10 w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                        />
                      )}
                      <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent" />
                      <div className="absolute bottom-2 left-2 w-9 h-9 rounded-full bg-primary-600 text-white flex items-center justify-center shadow-lg">
                        <Headphones size={16} />
                      </div>
                    </div>
                    <p className="text-sm font-bold text-neutral-900 dark:text-white truncate">{ep.title}</p>
                    <p className="text-xs text-neutral-500 dark:text-neutral-400 truncate">{ep.podcast?.title}</p>
                  </button>
                </div>
              ))}
            </CarouselSection>
          )}

          {/* Personalized episodes & hosts (with explainable reasons and time filter) */}
          {user ? (
            <PersonalizedRecommendations mode="full" />
          ) : recommended.length > 0 ? (
            <CarouselSection
              title="موصى لك"
              subtitle="بناءً على اهتماماتك"
            >
              {recommended.map((p, index) => (
                <PodcastCard key={p.id} podcast={p} onToggleFavorite={toggleFavorite} compact priority={index < 4} />
              ))}
            </CarouselSection>
          ) : null}

          {/* Curated topic rails â€” real episodes, never a relabelled podcast */}
          {topicEpisodes['body-language'].length > 0 && (
            <CarouselSection
              title="لغة الجسد"
              subtitle={`${topicEpisodes['body-language'].length} حلقة من بودكاستات مختلفة`}
              action={
                <button
                  onClick={() => selectFilter('topic:body-language')}
                  className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline whitespace-nowrap"
                >
                  عرض الكل
                </button>
              }
            >
              {topicEpisodes['body-language'].slice(0, 10).map((ep) => (
                <TopicEpisodeCard key={ep.id} episode={ep} compact onPlay={() => playTopicEpisode(ep)} />
              ))}
            </CarouselSection>
          )}

          {communicationPodcasts.length > 0 && (
            <CarouselSection
              title="فنون التواصل"
              subtitle={`${communicationPodcasts.length} بودكاست في التواصل والإقناع`}
              action={
                <button
                  onClick={() => selectFilter('topic:communication-arts')}
                  className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline whitespace-nowrap"
                >
                  عرض الكل
                </button>
              }
            >
              {communicationPodcasts.slice(0, 12).map((p, index) => (
                <PodcastCard key={p.id} podcast={p} onToggleFavorite={toggleFavorite} compact priority={index < 3} />
              ))}
            </CarouselSection>
          )}

          {/* The full catalogue, filed under one category each */}
          {categoryGroups.slice(0, categorySectionLimit).map((group) => (
            <CarouselSection
              key={group.name}
              title={group.name}
              subtitle={`${group.podcasts.length} بودكاست`}
              action={
                <button
                  onClick={() => selectFilter(group.name)}
                  className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline whitespace-nowrap"
                >
                  عرض الكل ({group.podcasts.length})
                </button>
              }
            >
              {group.podcasts.slice(0, SECTION_SIZE).map((p, index) => (
                <PodcastCard key={p.id} podcast={p} onToggleFavorite={toggleFavorite} compact priority={index < 3} />
              ))}
            </CarouselSection>
          ))}
          {categoryGroups.length > categorySectionLimit && (
            <button
              type="button"
              onClick={() => setCategorySectionLimit((limit) => limit + CATEGORY_SECTION_LIMIT)}
              className="mb-8 flex w-full items-center justify-center rounded-2xl border border-dashed border-primary-200 bg-primary-50/60 py-3 text-sm font-bold text-primary-700 transition-all hover:border-primary-400 hover:bg-primary-100 dark:border-primary-900 dark:bg-primary-950/20 dark:text-primary-300"
            >
              تحميل المزيد من الأقسام (
              {categoryGroups.length - categorySectionLimit}
              {' متبقٍ'}
              )
            </button>
          )}
        </div>
      )}
    </Layout>
  );
}

