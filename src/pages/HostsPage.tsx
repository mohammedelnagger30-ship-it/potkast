import { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { Search, X, ArrowUpDown, RotateCcw } from 'lucide-react';
import { Layout } from '@/components/layout';
import { HostCard } from '@/components/HostCard';
import { PersonalizedRecommendations } from '@/components/PersonalizedRecommendations';
import { loadHostCatalog, type HostCatalogRow } from '@/lib/hostCatalog';
import { matchesAnyArabicSearch } from '@/lib/arabicSearch';
import { isRemovedHostSlug } from '@/lib/hostAliases';
import {
  AHMED_ARABI_COURSES,
  AHMED_ARABI_EPISODE_IDS,
  AHMED_ARABI_HOST,
} from '@/lib/ahmedArabi';
import {
  BASEL_MOUNES_COURSES,
  BASEL_MOUNES_EPISODES,
  BASEL_MOUNES_HOST,
} from '@/lib/baselMounes';
import {
  EBRAHIM_HEGAZY_EPISODES,
  EBRAHIM_HEGAZY_HOST,
  EBRAHIM_HEGAZY_PROGRAMS,
} from '@/lib/ebrahimHegazy';
import { HESHAM_ESMAT_HOST } from '@/lib/heshamEsmat';
import { THE_IMMIGRANT_HOST } from '@/lib/theImmigrant';
import {
  MASHOOR_ALDUBAYAN_FALLBACK_HOST,
  SAJA_ALJULAUD_FALLBACK_HOST,
} from '@/lib/hostSharedAudio';
import {
  HOST_FACETS,
  HOST_TOPICS,
  classifyHost,
  facetLabel,
  type HostFacetId,
  type HostTopicId,
} from '@/lib/hostTaxonomy';
import { verifiedFollowersFor } from '@/lib/verifiedFollowers';
import { formatCount, type Host } from '@/types/podcast';

type SortOption = 'relevance' | 'followers' | 'popular' | 'episodes' | 'newest' | 'az';

type HostStats = HostCatalogRow & {
  /** Evidence-based topics used by the filters. */
  topics: HostTopicId[];
  /** One primary topic so the default view can be grouped without duplicates. */
  primary: HostTopicId;
};

const sortOptions: { value: SortOption; label: string; hint: string }[] = [
  {
    value: 'relevance',
    label: 'الأنسب',
    hint: 'ترتيب داخل كل فئة حسب التوثيق والمحتوى المتاح فعلياً',
  },
  {
    value: 'followers',
    label: 'الأكثر متابعة',
    hint: 'أرقام موثقة من صفحات رسمية فقط؛ ومن لا مصدر له يظهر في النهاية',
  },
  { value: 'popular', label: 'الأكثر استماعاً', hint: 'حسب عدد مرات الاستماع الفعلية' },
  { value: 'episodes', label: 'الأكثر محتوى', hint: 'حسب عدد الحلقات المتاحة' },
  { value: 'newest', label: 'الأحدث', hint: 'حسب تاريخ إضافة المقدم' },
  { value: 'az', label: 'أ - ي', hint: 'حسب الاسم بالترتيب الأبجدي' },
];

const safeNumber = (value: unknown): number => {
  const n = Number(value);
  return Number.isFinite(n) && n > 0 ? n : 0;
};

export default function HostsPage() {
  const [hosts, setHosts] = useState<HostStats[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedFacet, setSelectedFacet] = useState<HostFacetId>('all');
  const [sortBy, setSortBy] = useState<SortOption>('relevance');

  // RTL chip rows ignore a normal vertical mouse wheel. Turn it into horizontal
  // scrolling until either end is reached, then let the page scroll normally.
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

  const fetchHosts = useCallback(async () => {
    let rows: HostCatalogRow[] = [];
    try {
      rows = await loadHostCatalog();
    } catch {
      setLoading(false);
      return;
    }

    const mapped: HostStats[] = rows.filter((host) => !isRemovedHostSlug(host.slug)).map((host): HostStats => {
      // A presenter belongs to a topic when their profile says so OR, more
      // reliably, when one of their actual podcasts is filed under it.
      const categories = [...new Set([
        ...host.categories,
        host.category?.name_ar || '',
      ].filter(Boolean))];
      const taxonomy = classifyHost({ ...host, categories });
      return {
        ...host,
        categories,
        topics: taxonomy.topics,
        primary: taxonomy.primary,
      };
    });

    // Curated presenters have verified public audio, but their episodes are not
    // all stored as podcast rows. Merge their real counts into the display only;
    // the original shows (فاهم / بدون ورق) keep their own hosts unchanged.
    const upsertCurated = (fallback: Host, stats: Partial<HostStats>) => {
      const index = mapped.findIndex((h) => h.slug === fallback.slug);
      const current = index >= 0 ? mapped[index] : fallback;
      const currentCategories: string[] = index >= 0 ? mapped[index].categories : [];
      const categories = [...new Set([
        ...currentCategories,
        ...(stats.categories || []),
        current.category?.name_ar || '',
      ].filter(Boolean))];
      const merged: HostStats = {
        ...current,
        podcasts_count: 0,
        episodes_count: 0,
        total_plays: 0,
        avg_rating: 0,
        topics: [],
        primary: 'culture',
        ...stats,
        categories,
      };
      const taxonomy = classifyHost({ ...merged, categories });
      merged.topics = taxonomy.topics;
      merged.primary = taxonomy.primary;
      if (index >= 0) mapped[index] = merged;
      else mapped.push(merged);
    };

    upsertCurated(AHMED_ARABI_HOST, {
      podcasts_count: AHMED_ARABI_COURSES.length,
      episodes_count: AHMED_ARABI_EPISODE_IDS.length,
      categories: [AHMED_ARABI_HOST.category?.name_ar || 'روحاني / ديني'],
    });
    upsertCurated(BASEL_MOUNES_HOST, {
      podcasts_count: BASEL_MOUNES_COURSES.length,
      episodes_count: BASEL_MOUNES_EPISODES.length,
      categories: [BASEL_MOUNES_HOST.category?.name_ar || 'روحاني / ديني'],
    });
    upsertCurated(EBRAHIM_HEGAZY_HOST, {
      podcasts_count: EBRAHIM_HEGAZY_PROGRAMS.length,
      episodes_count: EBRAHIM_HEGAZY_EPISODES.length,
      categories: [EBRAHIM_HEGAZY_HOST.category?.name_ar || 'التقنية'],
    });
    // His verified catalogue lives on YouTube with no stable MP3 enclosure, so
    // audio counts stay at zero instead of inventing episodes.
    upsertCurated(HESHAM_ESMAT_HOST, {
      podcasts_count: 0,
      episodes_count: 0,
      categories: [HESHAM_ESMAT_HOST.category?.name_ar || 'العلوم'],
    });
    // Both channels publish on YouTube only; no audio episodes are counted.
    upsertCurated(THE_IMMIGRANT_HOST, {
      podcasts_count: 0,
      episodes_count: 0,
      categories: [THE_IMMIGRANT_HOST.category?.name_ar || 'الشخصية القوية'],
    });
    upsertCurated(MASHOOR_ALDUBAYAN_FALLBACK_HOST, {
      podcasts_count: 1,
      episodes_count: 183,
      categories: [MASHOOR_ALDUBAYAN_FALLBACK_HOST.category?.name_ar || 'المال والاستثمار'],
    });
    upsertCurated(SAJA_ALJULAUD_FALLBACK_HOST, {
      podcasts_count: 1,
      episodes_count: 18,
      categories: [SAJA_ALJULAUD_FALLBACK_HOST.category?.name_ar || 'التقنية'],
    });

    setHosts(mapped);
    setLoading(false);
  }, []);

  useEffect(() => {
    fetchHosts();
  }, [fetchHosts]);

  // Only topics that really have presenters here. Counts make the useful
  // filters visible immediately, and names stay tied to stored, real topics.
  const facetOptions = useMemo(() => HOST_TOPICS
    .map((topic) => ({
      ...topic,
      count: hosts.filter((host) => host.topics.includes(topic.id)).length,
    }))
    .filter((topic) => topic.count > 0), [hosts]);

  const filtered = useMemo(() => {
    const byName = (a: HostStats, b: HostStats) =>
      a.name_ar.localeCompare(b.name_ar, 'ar') || a.id.localeCompare(b.id);
    const log = (n: number) => Math.log10(1 + safeNumber(n));
    // Never rank by the raw column: it used to contain invented seed numbers
    // and sums of several platforms for the same person.
    const verifiedCount = (h: HostStats) => verifiedFollowersFor(h)?.count ?? 0;
    const maxFollowers = Math.max(1, ...hosts.map(verifiedCount));
    const maxEpisodes = Math.max(1, ...hosts.map((h) => safeNumber(h.episodes_count)));
    const maxShows = Math.max(1, ...hosts.map((h) => safeNumber(h.podcasts_count)));
    const norm = (value: number, max: number) => log(value) / log(max);
    const playsPerEpisode = (h: HostStats) =>
      safeNumber(h.total_plays) / Math.max(1, safeNumber(h.episodes_count));

    // Relevance means evidence, not hype: verified profile, available content,
    // then a sourced audience. Log scaling stops one huge account flattening
    // everyone, and unsourced numbers contribute nothing.
    const relevanceScore = (h: HostStats) =>
      (h.is_verified ? 0.35 : 0) +
      0.30 * norm(h.episodes_count, maxEpisodes) +
      0.20 * norm(h.podcasts_count, maxShows) +
      0.15 * norm(verifiedCount(h), maxFollowers);

    return hosts
      .filter((h) => {
        if (searchQuery && !matchesAnyArabicSearch(
          searchQuery,
          h.name_ar,
          h.specialty_ar,
          h.title_ar,
          h.bio_ar,
          h.country,
          ...h.categories,
          ...h.topics.map(facetLabel),
        )) return false;
        if (selectedFacet !== 'all' && !h.topics.includes(selectedFacet)) return false;
        return true;
      })
      .sort((a, b) => {
        switch (sortBy) {
          case 'relevance':
            return relevanceScore(b) - relevanceScore(a)
              || safeNumber(b.episodes_count) - safeNumber(a.episodes_count)
              || byName(a, b);
          case 'followers':
            // Sourced counts first; everybody else keeps the default evidence
            // order instead of being pushed up by a fabricated number.
            return verifiedCount(b) - verifiedCount(a)
              || relevanceScore(b) - relevanceScore(a)
              || byName(a, b);
          case 'popular':
            return safeNumber(b.total_plays) - safeNumber(a.total_plays)
              || playsPerEpisode(b) - playsPerEpisode(a)
              || verifiedCount(b) - verifiedCount(a)
              || byName(a, b);
          case 'episodes':
            return safeNumber(b.episodes_count) - safeNumber(a.episodes_count)
              || safeNumber(b.podcasts_count) - safeNumber(a.podcasts_count)
              || byName(a, b);
          case 'newest':
            return new Date(b.created_at).getTime() - new Date(a.created_at).getTime() || byName(a, b);
          case 'az':
            return byName(a, b);
        }
      });
  }, [hosts, searchQuery, selectedFacet, sortBy]);

  // The default view groups by one primary topic, so no presenter is repeated.
  // An explicit sort (or a chosen filter) becomes one global list — otherwise
  // "الأكثر متابعة" would only sort inside every category, not overall.
  const grouped = useMemo(() => {
    if (selectedFacet !== 'all' || sortBy !== 'relevance') {
      const chosen = sortOptions.find((opt) => opt.value === sortBy);
      const label = selectedFacet !== 'all'
        ? facetLabel(selectedFacet)
        : chosen?.label || 'الكل';
      return [{
        topic: {
          ...HOST_FACETS[0],
          id: 'all' as const,
          label,
          description: selectedFacet !== 'all' ? '' : chosen?.hint || '',
        },
        items: filtered,
      }];
    }
    return HOST_TOPICS
      .map((topic) => ({ topic, items: filtered.filter((h) => h.primary === topic.id) }))
      .filter((group) => group.items.length > 0);
  }, [filtered, selectedFacet, sortBy]);

  const hasFilters = !!searchQuery || selectedFacet !== 'all';
  const resetFilters = () => {
    setSearchQuery('');
    setSelectedFacet('all');
  };

  return (
    <Layout title="المقدمون">
      {/* Search */}
      <div className="mb-4 relative">
        <Search size={18} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
        <input
          type="text"
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          placeholder="ابحث عن مقدم أو تخصص..."
          aria-label="ابحث عن مقدم أو تخصص"
          className="w-full pr-11 pl-11 py-3 rounded-xl bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20 transition-all"
        />
        {searchQuery && (
          <button
            onClick={() => setSearchQuery('')}
            aria-label="مسح البحث"
            className="absolute left-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400 hover:text-neutral-600"
          >
            <X size={18} />
          </button>
        )}
      </div>

      {/* Topic chips */}
      <div ref={categoryStripRef} className="flex gap-2 overflow-x-auto no-scrollbar scroll-smooth mb-4">
        <button
          onClick={() => setSelectedFacet('all')}
          title={HOST_FACETS[0].description}
          aria-pressed={selectedFacet === 'all'}
          className={`flex-shrink-0 inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl font-semibold text-sm whitespace-nowrap transition-all ${
            selectedFacet === 'all'
              ? 'bg-primary-600 text-white'
              : 'bg-white dark:bg-neutral-900 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-100 dark:hover:bg-neutral-800'
          }`}
        >
          الكل
        </button>
        {facetOptions.map((topic) => (
          <button
            key={topic.id}
            onClick={() => setSelectedFacet(topic.id)}
            title={topic.description}
            aria-pressed={selectedFacet === topic.id}
            className={`flex-shrink-0 inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl font-semibold text-sm whitespace-nowrap transition-all ${
              selectedFacet === topic.id
                ? 'bg-primary-600 text-white'
                : 'bg-white dark:bg-neutral-900 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-100 dark:hover:bg-neutral-800'
            }`}
          >
            {topic.label}
          </button>
        ))}
      </div>

      {/* Sort */}
      <div className="flex items-center gap-2 mb-5">
        <ArrowUpDown size={16} className="text-neutral-500 dark:text-neutral-400" />
        <span className="text-xs font-bold text-neutral-500 dark:text-neutral-400 whitespace-nowrap">ترتيب</span>
        <div className="flex gap-2 overflow-x-auto no-scrollbar">
          {sortOptions.map((opt) => (
            <button
              key={opt.value}
              onClick={() => setSortBy(opt.value)}
              title={opt.hint}
              aria-pressed={sortBy === opt.value}
              className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-bold whitespace-nowrap transition-all ${
                sortBy === opt.value
                  ? 'bg-primary-100 text-primary-700 dark:bg-primary-900/40 dark:text-primary-300'
                  : 'text-neutral-500 dark:text-neutral-400 hover:bg-neutral-100 dark:hover:bg-neutral-800'
              }`}
            >
              {opt.label}
            </button>
          ))}
        </div>
      </div>

      {!loading && !hasFilters && <PersonalizedRecommendations mode="hosts-only" />}

      {loading ? (
        <div aria-label="جارٍ تحميل المقدمين" aria-busy="true">
          <div className="mb-5 h-5 w-32 animate-pulse rounded-md bg-neutral-200 dark:bg-neutral-800" />
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6">
            {Array.from({ length: 12 }, (_, index) => (
              <div key={index} className="rounded-2xl border border-neutral-200 bg-white p-5 text-center dark:border-neutral-800 dark:bg-neutral-900">
                <div className="mx-auto aspect-square w-20 max-w-full animate-pulse rounded-full bg-neutral-200 dark:bg-neutral-800" />
                <div className="mx-auto mt-3 h-4 w-3/4 animate-pulse rounded bg-neutral-200 dark:bg-neutral-800" />
                <div className="mx-auto mt-2 h-3 w-2/3 animate-pulse rounded bg-neutral-100 dark:bg-neutral-800/70" />
              </div>
            ))}
          </div>
        </div>
      ) : filtered.length === 0 ? (
        <div className="flex flex-col items-center justify-center py-20 text-center">
          <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-3">
            <Search size={28} />
          </div>
          <p className="text-neutral-500 dark:text-neutral-400 font-semibold">لا توجد نتائج مطابقة</p>
          {hasFilters && (
            <button
              onClick={resetFilters}
              className="mt-4 inline-flex min-h-11 items-center gap-2 rounded-xl bg-primary-600 px-4 py-2 text-sm font-bold text-white"
            >
              <RotateCcw size={15} />
              عرض كل المقدمين
            </button>
          )}
        </div>
      ) : (
        <>
          {hasFilters && (
            <p className="text-sm text-neutral-500 dark:text-neutral-400 mb-4">
              {filtered.length} نتيجة في «{selectedFacet === 'all' ? 'الكل' : facetLabel(selectedFacet)}»
            </p>
          )}
          <div className="space-y-8">
            {grouped.map(({ topic, items }) => (
              <section
                key={topic.id}
                aria-labelledby={`hosts-${topic.id}`}
                className="rounded-2xl border border-neutral-200/80 dark:border-neutral-800 bg-white/60 dark:bg-neutral-900/30 p-4 sm:p-5 shadow-sm"
              >
                <div className="flex flex-wrap items-start justify-between gap-3 mb-4 pb-3 border-b border-neutral-100 dark:border-neutral-800">
                  <div className="flex items-start gap-3 min-w-0">
                    <span className={`mt-1.5 h-3 w-3 flex-shrink-0 rounded-full shadow-sm ${topic.tone}`} />
                    <div className="min-w-0">
                      <div className="flex flex-wrap items-center gap-2">
                        <h3
                          id={`hosts-${topic.id}`}
                          className="text-lg sm:text-xl font-extrabold text-neutral-900 dark:text-white tracking-tight"
                        >
                          {topic.label}
                        </h3>
                        <span className="inline-flex items-center rounded-full bg-primary-50 dark:bg-primary-900/20 px-2.5 py-1 text-[11px] font-bold text-primary-700 dark:text-primary-300 border border-primary-100 dark:border-primary-900/40">
                          {items.length} مقدم
                        </span>
                      </div>
                      {topic.description && (
                        <p className="mt-1 text-xs sm:text-sm text-neutral-500 dark:text-neutral-400 leading-relaxed max-w-3xl">
                          {topic.description}
                        </p>
                      )}
                    </div>
                  </div>
                </div>
                <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4 lg:grid-cols-4 2xl:grid-cols-5">
                  {items.map((host, index) => {
                    const followers = verifiedFollowersFor(host);
                    return (
                      <HostCard
                        key={host.id}
                        host={host}
                        priority={index < 5}
                        badge={facetLabel(host.primary)}
                        followerLabel={followers ? formatCount(followers.count) : undefined}
                        followerSource={followers?.sourceLabel}
                      />
                    );
                  })}
                </div>
              </section>
            ))}
          </div>
        </>
      )}
    </Layout>
  );
}
