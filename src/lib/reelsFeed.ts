import type { PlayableVideo } from '@/context/VideoPlayerContext';

/**
 * Builds the vertical "ريلز صدى" feed from video catalogues that were already
 * verified for their presenters. Nothing here is invented: every id/title comes
 * from one of the catalogue modules in this folder, and every item links back
 * to the presenter page that owns it.
 *
 * The modules are imported dynamically and the interleaved result is cached in
 * memory so re-entering `/reels` starts immediately.
 */

interface FeedSource {
  slug: string;
  name: string;
  url: string;
  videos: { id: string; title: string }[];
}

export type ReelTopicId = 'faith' | 'self' | 'culture' | 'science' | 'business';

export const REEL_TOPICS: readonly { id: ReelTopicId; label: string }[] = [
  { id: 'faith', label: 'إيمانيات وتدبر' },
  { id: 'self', label: 'بناء الذات' },
  { id: 'culture', label: 'حوارات وثقافة' },
  { id: 'science', label: 'علوم وتقنية' },
  { id: 'business', label: 'أعمال وريادة' },
] as const;

const SLUG_TOPIC: Record<string, ReelTopicId> = {
  // إيمانيات وتدبر
  'ahmed-arabi': 'faith',
  'basel-mounes': 'faith',
  'ahmed-abdelmoneim': 'faith',
  'hazem-shouman': 'faith',
  'alaa-hamed': 'faith',
  'abdulhamid-almuhajir': 'faith',
  'osama-gad': 'faith',
  'ilm-yunfa': 'faith',
  mujtama: 'faith',
  'abdelrahman-hegazy': 'faith',
  'mohammed-qais': 'faith',
  // بناء الذات
  'yasser-hizimi': 'self',
  'ahmed-al-shugairi': 'self',
  'khaled-almuneef': 'self',
  'anas-bukhash': 'self',
  'ahmed-rashad': 'self',
  'samir-mustafa': 'self',
  'hesham-esmat': 'self',
  'the-immigrant': 'self',
  'faisal-al-aql': 'self',
  // علوم وتقنية
  'saja-aljulaud': 'science',
  'ibrahim-hegazy': 'science',
  'el-daheeh': 'science',
  papersamwich: 'science',
  // أعمال وريادة
  'mashhoor-aldubayan': 'business',
  tpp: 'business',
  arabcast: 'business',
  // حوارات وثقافة
  'bader-saleh': 'culture',
  thmanyah: 'culture',
  sowt: 'culture',
  mics: 'culture',
  kerning: 'culture',
  atheer: 'culture',
  mukhtalif: 'culture',
  alkhizana: 'culture',
  'abu-talal-alhamrani': 'culture',
};

// News bulletins and daily recaps age badly in a "for you" feed; everything
// else in hostVideos.ts is an evergreen talk/lesson.
const SKIP_COLLECTIONS = new Set(['ajyal', 'sky-news-arabia']);
const BROKEN_PROFILE_SLUGS = new Set(['tareq-alsuwaidan']);

const FEATURED_LIMIT = 30;
const COLLECTION_LIMIT = 5;

let cachedFeed: PlayableVideo[] | null = null;
let inFlightFeed: {
  generation: number;
  promise: Promise<PlayableVideo[] | null>;
} | null = null;
let feedGeneration = 0;

function shuffleItems<T>(items: T[], random: () => number = Math.random): T[] {
  const shuffled = [...items];
  for (let index = shuffled.length - 1; index > 0; index -= 1) {
    const swapIndex = Math.floor(random() * (index + 1));
    [shuffled[index], shuffled[swapIndex]] = [shuffled[swapIndex], shuffled[index]];
  }
  return shuffled;
}

export function buildRandomReelsFeed(
  lanes: PlayableVideo[][],
  random: () => number = Math.random,
): PlayableVideo[] {
  if (lanes.length === 0) return [];

  const mixedLanes = shuffleItems(lanes, random).map((lane) =>
    shuffleItems(lane, random),
  );
  const seen = new Set<string>();
  const interleaved: PlayableVideo[] = [];
  const longest = mixedLanes.reduce((maximum, lane) => Math.max(maximum, lane.length), 0);

  // Interleave shuffled sources, then rotate the lane order each pass so a
  // presenter or topic never dominates the beginning of the feed.
  for (let index = 0; index < longest; index += 1) {
    const pass = shuffleItems(mixedLanes, random);
    for (const lane of pass) {
      const video = lane[index];
      if (!video || seen.has(video.id)) continue;
      seen.add(video.id);
      interleaved.push(video);
    }
  }

  // Final pass: avoid putting the same topic back-to-back where possible.
  const result: PlayableVideo[] = [];
  const remaining = [...interleaved];
  while (remaining.length > 0) {
    const previousTopic = result[result.length - 1]?.topic;
    const candidates = previousTopic
      ? remaining.filter((item) => item.topic !== previousTopic)
      : remaining;
    const pool = candidates.length > 0 ? candidates : remaining;
    const selectedIndex = Math.floor(random() * pool.length);
    const selected = pool[selectedIndex];
    result.push(selected);
    const remainingIndex = remaining.findIndex((item) => item.id === selected.id);
    if (remainingIndex >= 0) remaining.splice(remainingIndex, 1);
  }

  return result;
}

function sourceVideos(source: FeedSource, limit: number): PlayableVideo[] {
  const topic = SLUG_TOPIC[source.slug] ?? 'culture';
  return source.videos.slice(0, limit).map((video) => ({
    id: video.id,
    title: video.title,
    channelName: source.name,
    channelSlug: source.slug,
    channelUrl: source.url,
    topic,
  }));
}

export async function loadReelsFeed(refresh = false): Promise<PlayableVideo[] | null> {
  if (!refresh && cachedFeed) return cachedFeed;
  if (refresh) feedGeneration += 1;
  const requestGeneration = feedGeneration;

  if (inFlightFeed?.generation === requestGeneration) return inFlightFeed.promise;
  if (!refresh && inFlightFeed) return inFlightFeed.promise;

  const promise = (async () => {
    const [hesham, immigrant, hegazy, muhajir, hostVideosMod, featuredVideosMod] = await Promise.all([
      import('@/lib/heshamEsmatVideos'),
      import('@/lib/theImmigrantVideos'),
      import('@/lib/ebrahimHegazyVideos'),
      import('@/lib/abdulhamidAlmuhajirVideos'),
      import('@/lib/hostVideos'),
      import('@/lib/featuredHostVideos'),
    ]);

    const featured: FeedSource[] = [
      {
        slug: 'hesham-esmat',
        name: 'هشام عصمت',
        url: hesham.HESHAM_ESMAT_YOUTUBE_CHANNEL,
        videos: hesham.HESHAM_ESMAT_VIDEOS,
      },
      {
        slug: 'the-immigrant',
        name: 'المهاجر',
        url: immigrant.THE_IMMIGRANT_YOUTUBE_CHANNEL,
        videos: immigrant.THE_IMMIGRANT_VIDEOS,
      },
      {
        slug: 'ibrahim-hegazy',
        name: 'إبراهيم حجازي',
        url: hegazy.EBRAHIM_HEGAZY_YOUTUBE_CHANNEL,
        videos: hegazy.EBRAHIM_HEGAZY_VIDEOS,
      },
      {
        slug: 'abdulhamid-almuhajir',
        name: 'عبدالحميد المهاجر',
        url: muhajir.ABDULHAMID_ALMUHAJIR_YOUTUBE_CHANNEL,
        videos: muhajir.ABDULHAMID_ALMUHAJIR_VIDEOS,
      },
    ];

    const featuredPresenters: FeedSource[] = Object.entries(featuredVideosMod.FEATURED_HOST_VIDEO_COLLECTIONS)
      .map(([slug, collection]) => ({
        slug,
        name: collection.channelName,
        url: collection.channelUrl,
        videos: collection.videos,
      }));

    const collections: FeedSource[] = Object.entries(hostVideosMod.HOST_VIDEO_COLLECTIONS)
      .filter(([slug]) => !SKIP_COLLECTIONS.has(slug) && !BROKEN_PROFILE_SLUGS.has(slug))
      .map(([slug, collection]) => ({
        slug,
        name: collection.channelName,
        url: collection.channelUrl,
        videos: collection.videos,
      }));

    const lanes: PlayableVideo[][] = [
      ...featured.map((source) => sourceVideos(source, FEATURED_LIMIT)),
      ...featuredPresenters.map((source) => sourceVideos(source, COLLECTION_LIMIT)),
      ...collections.map((source) => sourceVideos(source, COLLECTION_LIMIT)),
    ].filter((lane) => lane.length > 0);

    const feed = buildRandomReelsFeed(lanes);

    if (requestGeneration !== feedGeneration) return null;
    cachedFeed = feed;
    return feed;
  })();
  inFlightFeed = { generation: requestGeneration, promise };

  try {
    return await promise;
  } finally {
    if (inFlightFeed?.promise === promise) inFlightFeed = null;
  }
}
