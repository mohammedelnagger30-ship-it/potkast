import { useEffect, useState, useCallback, useMemo } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import {
  ArrowRight,
  Play,
  Pause,
  BadgeCheck,
  Users,
  Mic,
  Headphones,
  Youtube,
  Twitter,
  Instagram,
  Globe,
  BookOpen,
  ExternalLink,
  Send,
  UserPlus,
  UserCheck,
} from 'lucide-react';
import { Layout } from '@/components/layout';
import { Button, Badge, Percent, ProgressBar } from '@/components/ui';
import { PodcastCard } from '@/components/PodcastCard';
import { DownloadButton } from '@/components/DownloadButton';
import { OptimizedImage } from '@/components/OptimizedImage';
import { hostCoverUrl, hostPhotoUrl } from '@/lib/hostPhotos';
import { canonicalHostSlug } from '@/lib/hostAliases';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import { baselSurahFallbackArtUrl, surahArtUrl } from '@/lib/quranArtwork';
import { byLatest, byPlays, bySeries } from '@/lib/episodeOrder';
import { hostVideosFor } from '@/lib/hostVideos';
import {
  hostSharedAudioFor,
  MASHOOR_ALDUBAYAN_FALLBACK_HOST,
  SAJA_ALJULAUD_FALLBACK_HOST,
} from '@/lib/hostSharedAudio';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { useVideoPlayer } from '@/context/VideoPlayerContext';
import { useOptionalProgress } from '@/context/ProgressContext';
import { supabase } from '@/lib/supabase';
import type { Host, Podcast, Episode } from '@/types/podcast';
import { formatCount, formatDuration, formatRelativeTime } from '@/types/podcast';
import { verifiedFollowersFor } from '@/lib/verifiedFollowers';

type FlatTab = 'latest' | 'top' | 'series';
type EpisodeWithPod = Episode & { podcast?: Podcast; courseTitle?: string };
type PodcastWithCount = Podcast & { episodes_count?: number };
type PresenterCourse = {
  key: string;
  title: string;
  description: string;
  coverUrl: string;
};
type VideoItem = {
  id: string;
  title: string;
  duration?: string;
  category?: string;
};

interface ListState {
  items: EpisodeWithPod[];
  hasMore: boolean;
  loading: boolean;
}

const PAGE_SIZE = 30;
const BULK_PAGE_SIZE = 500;

let AHMED_ARABI_SLUG = 'ahmed-arabi';
let BASEL_MOUNES_SLUG = 'basel-mounes';
let EBRAHIM_HEGAZY_SLUG = 'ibrahim-hegazy';
let HESHAM_ESMAT_SLUG = 'hesham-esmat';
let AHMED_ARABI_SOLO_TITLE = 'محاضرات أحمد العربي';
let BASEL_MOUNES_SOLO_TITLE = 'محاضرات باسل مونص';
let AHMED_ARABI_HOST: Host | null = null;
let BASEL_MOUNES_HOST: Host | null = null;
let EBRAHIM_HEGAZY_HOST: Host | null = null;
let HESHAM_ESMAT_HOST: Host | null = null;
let AHMED_ARABI_COURSES: PresenterCourse[] = [];
let BASEL_MOUNES_COURSES: PresenterCourse[] = [];
let EBRAHIM_HEGAZY_PROGRAMS: PresenterCourse[] = [];
let AHMED_ARABI_EPISODE_IDS: string[] = [];
let BASEL_MOUNES_EPISODES: EpisodeWithPod[] = [];
let EBRAHIM_HEGAZY_EPISODES: EpisodeWithPod[] = [];
let AHMED_QURAN_EPISODES: EpisodeWithPod[] = [];
let BASEL_MOUNES_QURAN_EPISODES: EpisodeWithPod[] = [];
let AHMED_QURAN_PODCAST: Podcast | undefined = undefined;
let BASEL_MOUNES_QURAN_PODCAST: Podcast | undefined = undefined;
let AHMED_QURAN_RECITATIONS: Array<{ id: string; surahNumber: number; imageUrl?: string }> = [];
let BASEL_MOUNES_QURAN_RECITATIONS: Array<{ id: string; surahNumber: number; imageUrl?: string }> = [];
let AHMED_QURAN_SOURCE_URL = '';
let AHMED_QURAN_EXTRA_SOURCE_URL = '';
let BASEL_MOUNES_QURAN_SOURCE_URL = '';
let EBRAHIM_HEGAZY_SOURCES: Array<{ url: string; label: string }> = [];
let EBRAHIM_HEGAZY_VIDEO_LINKS: Array<{ url: string; label: string; sourceUrl?: string }> = [];
let EBRAHIM_HEGAZY_VIDEOS: VideoItem[] = [];
let EBRAHIM_HEGAZY_YOUTUBE_CHANNEL = '';
let HESHAM_ESMAT_SOURCES: Array<{ url: string; label: string }> = [];
let HESHAM_ESMAT_VIDEOS: VideoItem[] = [];
let HESHAM_ESMAT_VIDEO_CATEGORIES: Array<{ key: string; label: string }> = [];
let HESHAM_ESMAT_YOUTUBE_CHANNEL = '';
let THE_IMMIGRANT_SLUG = '';
let THE_IMMIGRANT_HOST: Host | null = null;
let THE_IMMIGRANT_SOURCES: Array<{ url: string; label: string }> = [];
let THE_IMMIGRANT_VIDEOS: VideoItem[] = [];
let THE_IMMIGRANT_YOUTUBE_CHANNEL = '';
let ABDULHAMID_ALMUHAJIR_SLUG = '';
let ABDULHAMID_ALMUHAJIR_HOST: Host | null = null;
let ABDULHAMID_ALMUHAJIR_SOURCES: Array<{ url: string; label: string }> = [];
let ABDULHAMID_ALMUHAJIR_VIDEOS: VideoItem[] = [];
let ABDULHAMID_ALMUHAJIR_YOUTUBE_CHANNEL = '';
let ahmedCourseForEpisode = (episodeId: string): string => {
  void episodeId;
  return '';
};
let baselCourseForEpisode = (episodeId: string): string => {
  void episodeId;
  return '';
};
let hegazyProgramForEpisode = (episodeId: string): string => {
  void episodeId;
  return '';
};
const youtubeThumbnail = (videoId: string) => `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`;
// Large verified channels can carry 1,700+ uploads; render them in pages so the
// profile stays responsive instead of mounting thousands of cards at once.
const VIDEO_PAGE_SIZE = 48;

const socialIcons: Record<string, typeof Youtube> = {
  youtube: Youtube,
  twitter: Twitter,
  instagram: Instagram,
  website: Globe,
  telegram: Send,
  quran: BookOpen,
};

const socialLabels: Record<string, string> = {
  youtube: 'يوتيوب',
  twitter: 'تويتر',
  instagram: 'إنستغرام',
  website: 'الموقع',
  telegram: 'تليجرام',
  facebook: 'فيسبوك',
  tiktok: 'تيك توك',
  quran: 'التلاوات',
  linkedin: 'لينكدإن',
};

function stripHtml(value: string): string {
  return String(value || '')
    .replace(/<br\s*\/?>/gi, ' ')
    .replace(/<\/(p|div|li|h\d)>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/g, "'")
    .replace(/\s+/g, ' ')
    .trim();
}

async function loadCuratedHostData(slug: string) {
  if (slug === 'ahmed-arabi' || slug === 'ahmed-al-arabi') {
    const [profile, quran] = await Promise.all([
      import('@/lib/ahmedArabi'),
      import('@/lib/ahmedArabiQuran'),
    ]);
    AHMED_ARABI_SLUG = profile.AHMED_ARABI_SLUG;
    AHMED_ARABI_SOLO_TITLE = profile.AHMED_ARABI_SOLO_TITLE;
    AHMED_ARABI_HOST = profile.AHMED_ARABI_HOST;
    AHMED_ARABI_COURSES = profile.AHMED_ARABI_COURSES;
    AHMED_ARABI_EPISODE_IDS = profile.AHMED_ARABI_EPISODE_IDS;
    ahmedCourseForEpisode = profile.ahmedCourseForEpisode;
    AHMED_QURAN_EPISODES = quran.AHMED_QURAN_EPISODES;
    AHMED_QURAN_PODCAST = quran.AHMED_QURAN_PODCAST;
    AHMED_QURAN_RECITATIONS = quran.AHMED_QURAN_RECITATIONS;
    AHMED_QURAN_SOURCE_URL = quran.AHMED_QURAN_SOURCE_URL;
    AHMED_QURAN_EXTRA_SOURCE_URL = quran.AHMED_QURAN_EXTRA_SOURCE_URL;
  } else if (slug === 'basel-mounes') {
    const profile = await import('@/lib/baselMounes');
    BASEL_MOUNES_SLUG = profile.BASEL_MOUNES_SLUG;
    BASEL_MOUNES_SOLO_TITLE = profile.BASEL_MOUNES_SOLO_TITLE;
    BASEL_MOUNES_HOST = profile.BASEL_MOUNES_HOST;
    BASEL_MOUNES_COURSES = profile.BASEL_MOUNES_COURSES;
    BASEL_MOUNES_EPISODES = profile.BASEL_MOUNES_EPISODES;
    baselCourseForEpisode = profile.baselCourseForEpisode;
    BASEL_MOUNES_QURAN_EPISODES = profile.BASEL_MOUNES_QURAN_EPISODES;
    BASEL_MOUNES_QURAN_PODCAST = profile.BASEL_MOUNES_QURAN_PODCAST;
    BASEL_MOUNES_QURAN_RECITATIONS = profile.BASEL_MOUNES_QURAN_RECITATIONS;
    BASEL_MOUNES_QURAN_SOURCE_URL = profile.BASEL_MOUNES_QURAN_SOURCE_URL;
  } else if (slug === 'ibrahim-hegazy' || slug === 'ebrahim-hegazy') {
    const [profile, videos] = await Promise.all([
      import('@/lib/ebrahimHegazy'),
      import('@/lib/ebrahimHegazyVideos'),
    ]);
    EBRAHIM_HEGAZY_SLUG = profile.EBRAHIM_HEGAZY_SLUG;
    EBRAHIM_HEGAZY_HOST = profile.EBRAHIM_HEGAZY_HOST;
    EBRAHIM_HEGAZY_PROGRAMS = profile.EBRAHIM_HEGAZY_PROGRAMS;
    EBRAHIM_HEGAZY_EPISODES = profile.EBRAHIM_HEGAZY_EPISODES;
    EBRAHIM_HEGAZY_SOURCES = profile.EBRAHIM_HEGAZY_SOURCES;
    EBRAHIM_HEGAZY_VIDEO_LINKS = profile.EBRAHIM_HEGAZY_VIDEO_LINKS;
    hegazyProgramForEpisode = profile.hegazyProgramForEpisode;
    EBRAHIM_HEGAZY_VIDEOS = videos.EBRAHIM_HEGAZY_VIDEOS;
    EBRAHIM_HEGAZY_YOUTUBE_CHANNEL = videos.EBRAHIM_HEGAZY_YOUTUBE_CHANNEL;
  } else if (slug === 'hesham-esmat') {
    const [profile, videos] = await Promise.all([
      import('@/lib/heshamEsmat'),
      import('@/lib/heshamEsmatVideos'),
    ]);
    HESHAM_ESMAT_SLUG = profile.HESHAM_ESMAT_SLUG;
    HESHAM_ESMAT_HOST = profile.HESHAM_ESMAT_HOST;
    HESHAM_ESMAT_SOURCES = profile.HESHAM_ESMAT_SOURCES;
    HESHAM_ESMAT_VIDEOS = videos.HESHAM_ESMAT_VIDEOS;
    HESHAM_ESMAT_VIDEO_CATEGORIES = videos.HESHAM_ESMAT_VIDEO_CATEGORIES;
    HESHAM_ESMAT_YOUTUBE_CHANNEL = videos.HESHAM_ESMAT_YOUTUBE_CHANNEL;
  } else if (slug === 'the-immigrant') {
    const [profile, videos] = await Promise.all([
      import('@/lib/theImmigrant'),
      import('@/lib/theImmigrantVideos'),
    ]);
    THE_IMMIGRANT_SLUG = profile.THE_IMMIGRANT_SLUG;
    THE_IMMIGRANT_HOST = profile.THE_IMMIGRANT_HOST;
    THE_IMMIGRANT_SOURCES = profile.THE_IMMIGRANT_SOURCES;
    THE_IMMIGRANT_VIDEOS = videos.THE_IMMIGRANT_VIDEOS;
    THE_IMMIGRANT_YOUTUBE_CHANNEL = videos.THE_IMMIGRANT_YOUTUBE_CHANNEL;
  } else if (slug === 'abdulhamid-almuhajir') {
    const [profile, videos] = await Promise.all([
      import('@/lib/abdulhamidAlmuhajir'),
      import('@/lib/abdulhamidAlmuhajirVideos'),
    ]);
    ABDULHAMID_ALMUHAJIR_SLUG = profile.ABDULHAMID_ALMUHAJIR_SLUG;
    ABDULHAMID_ALMUHAJIR_HOST = profile.ABDULHAMID_ALMUHAJIR_HOST;
    ABDULHAMID_ALMUHAJIR_SOURCES = profile.ABDULHAMID_ALMUHAJIR_SOURCES;
    ABDULHAMID_ALMUHAJIR_VIDEOS = videos.ABDULHAMID_ALMUHAJIR_VIDEOS;
    ABDULHAMID_ALMUHAJIR_YOUTUBE_CHANNEL = videos.ABDULHAMID_ALMUHAJIR_YOUTUBE_CHANNEL;
  }
}

export default function HostProfilePage() {
  const { slug } = useParams<{ slug: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { currentEpisode, isPlaying, togglePlay, playEpisode } = useAudioPlayer();
  const optionalProgress = useOptionalProgress();
  const getHostProgress = optionalProgress?.getHostProgress;

  const [host, setHost] = useState<Host | null>(null);
  const [podcasts, setPodcasts] = useState<PodcastWithCount[]>([]);
  const [extraEpisodes, setExtraEpisodes] = useState<EpisodeWithPod[]>([]);
  const [totalEpisodes, setTotalEpisodes] = useState(0);
  const [isFollowing, setIsFollowing] = useState(false);
  const [followBusy, setFollowBusy] = useState(false);
  const [loading, setLoading] = useState(true);
  const [sort, setSort] = useState<FlatTab>('latest');
  const [loadingAll, setLoadingAll] = useState(false);
  const [, setCuratedRevision] = useState(0);

  const [flat, setFlat] = useState<Record<FlatTab, ListState>>({
    latest: { items: [], hasMore: true, loading: false },
    top: { items: [], hasMore: true, loading: false },
    series: { items: [], hasMore: true, loading: false },
  });

  useEffect(() => {
    const resolvedSlug = canonicalHostSlug(slug || '');
    let cancelled = false;
    void loadCuratedHostData(resolvedSlug).finally(() => {
      if (!cancelled) setCuratedRevision((revision) => revision + 1);
    });
    return () => { cancelled = true; };
  }, [slug]);

  const hostIsAhmed = host?.slug === AHMED_ARABI_SLUG;
  const hostIsBasel = host?.slug === BASEL_MOUNES_SLUG;
  const hostIsHegazy = host?.slug === EBRAHIM_HEGAZY_SLUG;
  const hostIsHesham = host?.slug === HESHAM_ESMAT_SLUG;
  const hostIsImmigrant = host?.slug === THE_IMMIGRANT_SLUG;
  const hostIsAbdulhamid = host?.slug === ABDULHAMID_ALMUHAJIR_SLUG;
  // Only Ahmed and Basel have verified Quran recitations in Sada.
  const hostIsQuran = hostIsAhmed || hostIsBasel;
  const hostIsVideoOnly = hostIsHesham || hostIsImmigrant || hostIsAbdulhamid;
  const hostIsCurated = hostIsQuran || hostIsHegazy || hostIsVideoOnly;
  const hostVideoCollection = hostVideosFor(host?.slug);
  const hostVideoCount = hostIsHesham
    ? HESHAM_ESMAT_VIDEOS.length
    : hostIsImmigrant
      ? THE_IMMIGRANT_VIDEOS.length
      : hostIsAbdulhamid
        ? ABDULHAMID_ALMUHAJIR_VIDEOS.length
        : hostIsHegazy
          ? EBRAHIM_HEGAZY_VIDEOS.length
          : hostVideoCollection?.videos.length ?? 0;
  const hostHasPlaylistVideos = hostIsHegazy || !!hostVideoCollection;
  const hostHasVideoSection =
    hostIsVideoOnly || hostIsHegazy || !!hostVideoCollection;
  const presenterCourses: PresenterCourse[] = hostIsHegazy
    ? EBRAHIM_HEGAZY_PROGRAMS
    : hostIsBasel
      ? BASEL_MOUNES_COURSES
      : hostIsVideoOnly
        ? []
        : AHMED_ARABI_COURSES;
  const presenterSoloTitle = hostIsHegazy || hostIsVideoOnly
    ? ''
    : hostIsBasel ? BASEL_MOUNES_SOLO_TITLE : AHMED_ARABI_SOLO_TITLE;
  const courseWords = hostIsHegazy || hostIsVideoOnly
    ? { one: 'برنامج', many: 'البرامج', empty: 'برامج' }
    : { one: 'دورة', many: 'الدورات', empty: 'دورات' };
  const quranEpisodes = hostIsBasel ? BASEL_MOUNES_QURAN_EPISODES : AHMED_QURAN_EPISODES;
  const quranPodcast = hostIsBasel ? BASEL_MOUNES_QURAN_PODCAST : AHMED_QURAN_PODCAST;
  const quranSourceUrl = hostIsBasel ? BASEL_MOUNES_QURAN_SOURCE_URL : AHMED_QURAN_SOURCE_URL;
  const quranSourceLabel = hostIsBasel ? 'Internet Archive' : 'الطريق إلى القرآن';
  const quranExtraSourceUrl = hostIsBasel ? undefined : AHMED_QURAN_EXTRA_SOURCE_URL;
  const quranExtraSourceLabel = hostIsBasel ? undefined : 'موجز تلاواته';
  const quranEditionLabel = hostIsBasel ? 'مصحف مرتل' : 'حفص عن عاصم';
  const quranRecitations = hostIsBasel
    ? BASEL_MOUNES_QURAN_RECITATIONS
    : AHMED_QURAN_RECITATIONS;
  const quranCompletion =
    quranRecitations.length === 114
      ? ' — المصحف كامل بصوتهم.'
      : '؛ لم يكتمل المصحف بصوتهم، ولا كُمل بفجوات من قارئ آخر.';
  const quranNote = hostIsBasel
    ? `التلاوات المتاحة بصوت م. باسل مؤنس — منفصلة عن دروسه، وغير داخل عدّاد الحلقات. ${quranRecitations.length} من ١١٤ سورة، منها مقاطع جزئية موثّقة بصوته${quranCompletion}`
    : `التلاوات المتاحة بصوت د. أحمد العربي — منفصلة عن حلقات فاهم وبدون ورق، وغير داخل عدّاد الحلقات. ${quranRecitations.length} من ١١٤ سورة، منها تسجيلات تراويح منشورة باسمه ومقاطع «ما تيسر» بآياتها في العناوين${quranCompletion}`;
  const reciterName = hostIsBasel ? 'م. باسل مؤنس' : 'د. أحمد العربي';
  const podMap = useMemo(() => new Map(podcasts.map((p) => [p.id, p])), [podcasts]);
  const podIds = useMemo(() => podcasts.map((p) => p.id), [podcasts]);

  useEffect(() => {
    if (!slug) return;
    let cancelled = false;

    const fetchData = async () => {
      setLoading(true);
      setHost(null);

      const resolvedSlug = slug;
      const canonicalSlug = canonicalHostSlug(resolvedSlug);
      if (canonicalSlug !== resolvedSlug) {
        navigate(`/hosts/${canonicalSlug}`, { replace: true });
        return;
      }

      const { data: hostData } = await supabase
        .from('hosts')
        .select('*, category:categories(*)')
        .eq('slug', resolvedSlug)
        .maybeSingle();

      // Curated presenters must stay usable before/without database rows:
      // Ahmed's series live inside other shows, Basel's audio is on public
      // archives, Hegazy's interviews are on third-party feeds, and Hesham's
      // verified catalogue is YouTube-only.
      const fallbackHost =
        resolvedSlug === AHMED_ARABI_SLUG
          ? AHMED_ARABI_HOST
          : resolvedSlug === BASEL_MOUNES_SLUG
            ? BASEL_MOUNES_HOST
            : resolvedSlug === EBRAHIM_HEGAZY_SLUG
              ? EBRAHIM_HEGAZY_HOST
              : resolvedSlug === HESHAM_ESMAT_SLUG
                ? HESHAM_ESMAT_HOST
                : resolvedSlug === 'the-immigrant'
                  ? THE_IMMIGRANT_HOST
                  : resolvedSlug === 'abdulhamid-almuhajir'
                    ? ABDULHAMID_ALMUHAJIR_HOST
                    : resolvedSlug === 'mashhoor-aldubayan'
                      ? MASHOOR_ALDUBAYAN_FALLBACK_HOST
                      : resolvedSlug === 'saja-aljulaud'
                        ? SAJA_ALJULAUD_FALLBACK_HOST
                        : null;
      const hostRow = (hostData as Host | null) || fallbackHost;
      const hasDatabaseHost = !!hostData;
      if (!hostRow) {
        if (!cancelled) setLoading(false);
        return;
      }
      const isAhmed = hostRow.slug === AHMED_ARABI_SLUG;
      const isBasel = hostRow.slug === BASEL_MOUNES_SLUG;
      const isHegazy = hostRow.slug === EBRAHIM_HEGAZY_SLUG;
      const isHesham = hostRow.slug === HESHAM_ESMAT_SLUG || hostRow.slug === 'hesham-esmat';
      const isImmigrant = hostRow.slug === 'the-immigrant';
      const isAbdulhamid = hostRow.slug === 'abdulhamid-almuhajir';
      const isCurated =
        isAhmed || isBasel || isHegazy || isHesham || isImmigrant || isAbdulhamid;
      // The curated list works before the SQL migration is applied. Once the
      // episode_credits table exists, it becomes the source of truth and can
      // include future verified appearances without another app release.
      let ahmedIds = AHMED_ARABI_EPISODE_IDS;

      let pods: PodcastWithCount[] = [];
      let total = 0;
      let map = new Map<string, PodcastWithCount>();
      let ids: string[] = [];
      let sharedExtraEps: EpisodeWithPod[] = [];

      if (isAhmed && hasDatabaseHost) {
        const { data: creditData } = await supabase
          .from('episode_credits')
          .select('episode_id')
          .eq('host_id', hostRow.id);
        const creditedIds = (creditData || [])
          .map((row) => row.episode_id)
          .filter((id): id is string => !!id);
        if (creditedIds.length > 0) {
          ahmedIds = [
            ...AHMED_ARABI_EPISODE_IDS.filter((id) => creditedIds.includes(id)),
            ...creditedIds.filter((id) => !AHMED_ARABI_EPISODE_IDS.includes(id)),
          ];
        }
      }

      if (!isCurated) {
        const shared = hostSharedAudioFor(hostRow.slug);
        const podFilter = shared?.sharedPodcastIds.length
          ? `host_id.eq.${hostRow.id},id.in.(${shared.sharedPodcastIds.join(',')})`
          : `host_id.eq.${hostRow.id}`;

        // Every podcast of this host (including shared co-hosted shows), each with its real episode count.
        const [podRes, extraRes] = await Promise.all([
          supabase
            .from('podcasts')
            .select('id,title,cover_url,type,audience_level,host_name,created_at,category_id,host_id,category:categories(name_ar),episodes(count)')
            .or(podFilter)
            .order('created_at', { ascending: false })
            .range(0, 999),
          shared?.extraEpisodeIds.length
            ? supabase
                .from('episodes')
                .select('*, podcasts(id,title,cover_url,category_id,host_name,host_id,category:categories(name_ar))')
                .in('id', shared.extraEpisodeIds)
            : Promise.resolve({ data: [] }),
        ]);

        pods = ((podRes.data || []) as unknown as (PodcastWithCount & { episodes?: { count: number }[] })[])
          .map(({ episodes: counted, ...rest }) => ({ ...rest, episodes_count: counted?.[0]?.count ?? 0 }))
          .filter((podcast) => podcast.episodes_count > 0);
        // Largest courses first makes both the summaries and the course grid
        // predictable instead of following import timestamps.
        pods.sort((a, b) => (b.episodes_count || 0) - (a.episodes_count || 0) || a.title.localeCompare(b.title, 'ar'));
        map = new Map(pods.map((p) => [p.id, p]));
        ids = pods.map((p) => p.id);

        sharedExtraEps = ((extraRes.data || []) as unknown as Array<Episode & { podcasts?: Podcast }>).map((ep) => ({
          ...ep,
          podcast: ep.podcasts,
        }));
        total = pods.reduce((sum, p) => sum + (p.episodes_count || 0), 0) + sharedExtraEps.length;

        const hasVideos = !!hostVideosFor(hostRow.slug);
        // A non-curated presenter with no imported audio and no videos is only a stale seed
        // row. Send old links back to the real catalogue instead of an empty profile.
        if (pods.length === 0 && sharedExtraEps.length === 0 && !hasVideos) {
          setLoading(false);
          navigate('/hosts', { replace: true });
          return;
        }
      } else {
        total = isAhmed
          ? ahmedIds.length
          : isBasel
            ? BASEL_MOUNES_EPISODES.length
            : isHegazy
              ? EBRAHIM_HEGAZY_EPISODES.length
              : 0; // هشام عصمت: فيديوهات يوتيوب فقط، بلا حلقات صوت مختلقة.
      }

      if (cancelled) return;

      // Show the host profile as soon as its own data is ready. The episode
      // feed and follow state are background work and must not block the page.
      setHost(hostRow);
      setPodcasts(pods);
      setExtraEpisodes(sharedExtraEps);
      setTotalEpisodes(total);
      // Start with the arranged view: every course grouped, and its episodes
      // numbered from ١. "الأحدث" stays available as an explicit alternative.
      setSort('series');
      setFlat({
        latest: { items: [], hasMore: true, loading: false },
        top: { items: [], hasMore: true, loading: false },
        series: { items: [], hasMore: true, loading: true },
      });
      setLoading(false);

      void (async () => {
        let firstItems: EpisodeWithPod[] = [];
        let seriesHasMore = false;
        if (isAhmed) {
          // Gather only the rows verified to name him; the source show stays
          // attached to each row so فاهم keeps its own presenter.
          const { data: epData } = await supabase
            .from('episodes')
            .select('*, podcasts(id,title,cover_url,category_id,host_name,host_id,category:categories(name_ar))')
            .in('id', ahmedIds);
          firstItems = ((epData || []) as unknown as Array<Episode & { podcasts?: Podcast }>).map((ep) => ({
            ...ep,
            podcast: ep.podcasts,
            courseTitle: ahmedCourseForEpisode(ep.id),
          }));
          firstItems.sort((a, b) => ahmedIds.indexOf(a.id) - ahmedIds.indexOf(b.id));
        } else if (isBasel) {
          // Every distinct, source-labelled talk; exact archive duplicates and
          // files about other presenters are left out of the curated module.
          firstItems = BASEL_MOUNES_EPISODES.map((ep) => ({
            ...ep,
            courseTitle: baselCourseForEpisode(ep.id),
          }));
        } else if (isHegazy) {
          // Real interviews where he is the named guest. Each row keeps the
          // original show so no other presenter's programme is relabelled.
          firstItems = EBRAHIM_HEGAZY_EPISODES.map((ep) => ({
            ...ep,
            courseTitle: hegazyProgramForEpisode(ep.id),
          }));
        } else if (isHesham) {
          // No stable unsigned audio exists for this catalogue. His verified
          // YouTube videos are shown separately and never become episodes.
          firstItems = [];
        } else {
          let fetched: EpisodeWithPod[] = [];
          if (ids.length > 0) {
            const { data: epData } = await supabase
              .from('episodes')
              .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url,source_podcast_id,source_podcast_title,source_podcast_cover')
              .in('podcast_id', ids)
              .order('title', { ascending: true })
              .range(0, PAGE_SIZE - 1);
            fetched = ((epData || []) as Episode[]).map((e) => ({ ...e, podcast: map.get(e.podcast_id) }));
          }
          seriesHasMore = fetched.length === PAGE_SIZE;
          firstItems = seriesHasMore ? fetched : [...fetched, ...sharedExtraEps];
        }
        if (cancelled) return;
        setFlat({
          latest: isCurated
            ? { items: [...firstItems].sort(byLatest), hasMore: false, loading: false }
            : { items: [], hasMore: true, loading: false },
          top: isCurated
            ? { items: [...firstItems].sort(byPlays), hasMore: false, loading: false }
            : { items: [], hasMore: true, loading: false },
          series: { items: firstItems, hasMore: !isCurated && seriesHasMore, loading: false },
        });

        if (user) {
          const { data: followData } = await supabase
            .from('host_follows')
            .select('host_id')
            .eq('user_id', user.id)
            .eq('host_id', hostRow.id)
            .maybeSingle();
          if (!cancelled) setIsFollowing(!!followData);
        }
      })();
    };

    fetchData();
    return () => {
      cancelled = true;
    };
  }, [slug, user, navigate]);

  const mergeExtra = useCallback(
    (baseItems: EpisodeWithPod[], includeExtra: boolean, key: FlatTab) => {
      if (!includeExtra || extraEpisodes.length === 0) {
        return key === 'series' ? [...baseItems].sort(bySeries) : baseItems;
      }
      const seen = new Set(baseItems.map((e) => e.id));
      const merged = [...baseItems, ...extraEpisodes.filter((e) => !seen.has(e.id))];
      if (key === 'series') return merged.sort(bySeries);
      if (key === 'top') return merged.sort(byPlays);
      return merged.sort(byLatest);
    },
    [extraEpisodes]
  );

  const loadFlat = useCallback(
    async (key: FlatTab) => {
      const state = flat[key];
      if (state.loading || !state.hasMore) return;
      if (podIds.length === 0) {
        setFlat((prev) => ({
          ...prev,
          [key]: { items: mergeExtra([], true, key), hasMore: false, loading: false },
        }));
        return;
      }
      setFlat((prev) => ({ ...prev, [key]: { ...prev[key], loading: true } }));

      const order = key === 'top' ? 'plays_count' : key === 'series' ? 'title' : 'published_at';
      const offset = state.items.filter((e) => podMap.has(e.podcast_id)).length;
      const { data } = await supabase
        .from('episodes')
        .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url,source_podcast_id,source_podcast_title,source_podcast_cover')
        .in('podcast_id', podIds)
        .order(order, { ascending: key === 'series' })
        .range(offset, offset + PAGE_SIZE - 1);

      const rows = ((data || []) as Episode[]).map((e) => ({ ...e, podcast: podMap.get(e.podcast_id) }));
      const hasMore = rows.length === PAGE_SIZE;
      setFlat((prev) => {
        const items = mergeExtra([...prev[key].items, ...rows], !hasMore, key);
        return {
          ...prev,
          [key]: {
            items,
            hasMore,
            loading: false,
          },
        };
      });
    },
    [flat, podIds, podMap, mergeExtra]
  );

  // Load absolutely every episode of this host, including 4-hour ones.
  // No duration or count filtering is applied here.
  const loadAllFor = useCallback(async (key: FlatTab = sort) => {
    if (loadingAll) return;
    const state = flat[key];
    if (state.loading || !state.hasMore) return;
    if (podIds.length === 0) {
      setFlat((prev) => ({
        ...prev,
        [key]: { items: mergeExtra([], true, key), hasMore: false, loading: false },
      }));
      return;
    }
    setLoadingAll(true);

    const order = key === 'top' ? 'plays_count' : key === 'series' ? 'title' : 'published_at';
    let items = state.items.filter((e) => podMap.has(e.podcast_id));
    let offset = items.length;

    try {
      while (true) {
        const { data, error } = await supabase
          .from('episodes')
          .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url,source_podcast_id,source_podcast_title,source_podcast_cover')
          .in('podcast_id', podIds)
          .order(order, { ascending: key === 'series' })
          .range(offset, offset + BULK_PAGE_SIZE - 1);

        if (error || !data || data.length === 0) break;
        items = items.concat(data.map((e) => ({ ...e, podcast: podMap.get(e.podcast_id) })));
        offset += data.length;
        if (data.length < BULK_PAGE_SIZE) break;
      }
      const merged = mergeExtra(items, true, key);
      setFlat((prev) => ({ ...prev, [key]: { items: merged, hasMore: false, loading: false } }));
    } finally {
      setLoadingAll(false);
    }
  }, [flat, sort, loadingAll, podIds, podMap, mergeExtra]);

  const loadAll = useCallback(() => loadAllFor(sort), [loadAllFor, sort]);

  const changeSort = (next: FlatTab) => {
    if (next === sort) return;
    setSort(next);
    if (flat[next].items.length === 0 && !flat[next].loading && flat[next].hasMore) {
      // Grouped view needs the whole catalogue to organise it by course.
      if (next === 'series') void loadAllFor('series');
      else loadFlat(next);
    }
  };

  const toggleFollow = useCallback(async () => {
    if (!user || !host || followBusy) return;
    setFollowBusy(true);
    const next = !isFollowing;
    setIsFollowing(next);

    if (next) {
      const { error } = await supabase.from('host_follows').insert({ host_id: host.id });
      if (error) setIsFollowing(!next);
    } else {
      await supabase.from('host_follows').delete().eq('user_id', user.id).eq('host_id', host.id);
    }
    setFollowBusy(false);
  }, [user, host, isFollowing, followBusy]);

  const verifiedFollowers = host ? verifiedFollowersFor(host) : null;
  const courses = hostIsCurated ? presenterCourses : [];
  const totalPlays = hostIsCurated
    ? flat.series.items.reduce((sum, ep) => sum + (ep.plays_count || 0), 0)
    : podcasts.reduce((sum, p) => sum + (p.plays_count || 0), 0);
  const currentList = flat[sort];
  const displayItems = useMemo(
    () => (sort === 'series' && !hostIsCurated ? [...currentList.items].sort(bySeries) : currentList.items),
    [sort, hostIsCurated, currentList.items]
  );
  const displayList = useMemo(
    () => ({ ...currentList, items: displayItems }),
    [currentList, displayItems]
  );

  const handlePlayAll = () => {
    const queue = displayItems;
    if (queue.length === 0) return;
    if (currentEpisode && queue.some((e) => e.id === currentEpisode.id)) {
      togglePlay();
    } else {
      playEpisode(queue[0], queue[0].podcast || podcasts[0], queue);
    }
  };

  const handlePlayEpisode = (ep: EpisodeWithPod, queue: EpisodeWithPod[]) => {
    if (currentEpisode?.id === ep.id) {
      togglePlay();
    } else {
      playEpisode(ep, ep.podcast || podcasts[0], queue);
    }
  };

  const handlePlayQuran = () => {
    if (quranEpisodes.some((episode) => episode.id === currentEpisode?.id)) {
      togglePlay();
    } else {
      playEpisode(quranEpisodes[0], quranPodcast, quranEpisodes);
    }
  };

  const handlePlayQuranEpisode = (episode: Episode) => {
    if (currentEpisode?.id === episode.id) {
      togglePlay();
    } else {
      playEpisode(episode, quranPodcast, quranEpisodes);
    }
  };

  if (loading) {
    return (
      <Layout title="المقدم">
        <div role="status" aria-live="polite" className="flex flex-col items-center justify-center gap-3 py-20">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
          <p className="text-sm font-semibold text-neutral-500 dark:text-neutral-400">جارٍ تحميل صفحة المقدم ومحتواه...</p>
        </div>
      </Layout>
    );
  }

  if (!host) {
    return (
      <Layout title="المقدم">
        <div className="flex flex-col items-center justify-center py-20 text-center">
          <p className="text-neutral-500 dark:text-neutral-400 font-semibold mb-4">لم يتم العثور على هذا المقدم</p>
          <Link to="/hosts">
            <Button variant="primary" size="md" rightIcon={<ArrowRight size={18} />}>
              العودة للمقدمين
            </Button>
          </Link>
        </div>
      </Layout>
    );
  }

  const name = host.name_ar;
  const title = host.title_ar ? `${host.title_ar} ${name}` : name;
  const photoUrl = hostPhotoUrl(host);
  const coverUrl = hostCoverUrl(host);
  const hostProgress = getHostProgress
    ? getHostProgress(host.id, totalEpisodes)
    : { percent: 0, completedEpisodes: 0, totalEpisodes, startedEpisodes: 0, listenPercent: 0 };

  return (
    <Layout title="المقدم">
      <button
        onClick={() => navigate('/hosts')}
        className="flex items-center gap-1 text-sm font-semibold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 dark:hover:text-primary-400 transition-all mb-4"
      >
        <ArrowRight size={18} />
        عودة للمقدمين
      </button>

      {/* Hero */}
      <div className="card-base overflow-hidden mb-6 animate-fade-in-up">
        <div className="relative h-36 lg:h-48">
          {coverUrl ? (
            <OptimizedImage src={coverUrl} alt="" width={1200} aspect="wide" priority className="w-full h-full object-cover" />
          ) : (
            <div className="w-full h-full bg-gradient-to-br from-primary-600 to-primary-800" />
          )}
          <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent" />
        </div>

        <div className="px-5 lg:px-6 pb-6">
          <div className="flex flex-col sm:flex-row sm:items-end gap-4 pt-3">
            <div className="relative flex-shrink-0 -mt-20 sm:-mt-24">
              <div className="w-24 h-24 lg:w-28 lg:h-28 rounded-full p-1 bg-white dark:bg-neutral-900">
                <div className="w-full h-full rounded-full overflow-hidden bg-neutral-200 dark:bg-neutral-800">
                  {photoUrl ? (
                    <OptimizedImage src={photoUrl} alt={name} width={224} priority className="w-full h-full object-cover" />
                  ) : (
                    <div className="w-full h-full flex items-center justify-center text-3xl font-extrabold text-primary-600">
                      {name.charAt(0)}
                    </div>
                  )}
                </div>
              </div>
              {host.is_verified && (
                <span className="absolute bottom-1 left-1 w-7 h-7 rounded-full bg-primary-600 text-white flex items-center justify-center border-2 border-white dark:border-neutral-900">
                  <BadgeCheck size={15} />
                </span>
              )}
            </div>

            <div className="flex-1 pb-1">
              <h2 className="text-xl lg:text-2xl font-extrabold text-neutral-900 dark:text-white flex items-center gap-2 flex-wrap">
                {title}
                {host.is_verified && <BadgeCheck size={20} className="text-primary-600 flex-shrink-0" />}
              </h2>
              <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5">
                {[host.specialty_ar, host.country].filter(Boolean).join(' • ')}
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-2 pb-1">
              <button
                onClick={toggleFollow}
                disabled={!user || followBusy}
                className={`flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-sm transition-all active:scale-95 disabled:opacity-60 ${
                  isFollowing
                    ? 'bg-primary-50 dark:bg-primary-900/30 text-primary-700 dark:text-primary-300 border border-primary-200 dark:border-primary-800'
                    : 'bg-primary-600 text-white hover:bg-primary-700'
                }`}
              >
                {isFollowing ? <UserCheck size={17} /> : <UserPlus size={17} />}
                {isFollowing ? 'متابَع' : 'متابعة'}
              </button>
              <button
                onClick={handlePlayAll}
                disabled={currentList.items.length === 0}
                className="flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-sm bg-accent-500 text-white hover:bg-accent-600 transition-all active:scale-95 disabled:opacity-60"
              >
                {currentEpisode && currentList.items.some((e) => e.id === currentEpisode.id) && isPlaying
                  ? <Pause size={17} fill="currentColor" />
                  : <Play size={17} fill="currentColor" />}
                تشغيل الكل
              </button>
              {hostHasVideoSection && (
                <a
                  href="#videos"
                  className="flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-sm bg-neutral-100 dark:bg-neutral-800 text-neutral-700 dark:text-neutral-200 hover:bg-red-50 hover:text-red-600 dark:hover:bg-red-900/20 dark:hover:text-red-400 transition-all active:scale-95"
                >
                  <Youtube size={17} />
                  الفيديوهات
                </a>
              )}
            </div>
          </div>

          {/* Stats row */}
          <div className={`grid gap-2 mt-5 ${
            hostIsHesham
              ? 'grid-cols-2 sm:grid-cols-4'
              : hostIsVideoOnly
                ? 'grid-cols-3'
                : hostIsQuran || hostHasPlaylistVideos
                ? 'grid-cols-2 sm:grid-cols-3 lg:grid-cols-5'
                : hostIsCurated
                  ? 'grid-cols-3'
                  : 'grid-cols-4'
          }`}>
            {[
              {
                icon: Users,
                value: verifiedFollowers ? formatCount(verifiedFollowers.count) : '—',
                label: verifiedFollowers ? 'متابع' : 'غير متاح',
              },
              ...(hostIsVideoOnly
                ? [
                    { icon: Youtube, value: formatCount(hostVideoCount), label: 'فيديو' },
                    ...(hostIsHesham
                      ? [{ icon: BookOpen, value: HESHAM_ESMAT_VIDEO_CATEGORIES.length.toString(), label: 'قسم' }]
                      : []),
                  ]
                : [
                    { icon: Mic, value: (hostIsCurated ? courses.length : podcasts.length).toString(), label: hostIsCurated ? courseWords.many : 'بودكاست' },
                    { icon: Headphones, value: totalEpisodes.toString(), label: 'حلقة' },
                    ...(hostHasPlaylistVideos
                      ? [{ icon: Youtube, value: formatCount(hostVideoCount), label: 'فيديو' }]
                      : []),
                  ]),
              ...(hostIsQuran
                ? [{ icon: BookOpen, value: formatCount(quranEpisodes.length), label: 'تلاوة' }]
                : []),
              { icon: Play, value: formatCount(totalPlays), label: 'تشغيل' },
            ].map((s, i) => (
              <div key={i} className="flex flex-col items-center py-2.5 rounded-xl bg-neutral-50 dark:bg-neutral-800/60">
                <s.icon size={16} className="text-primary-600 dark:text-primary-400 mb-1" />
                <span className="text-sm font-extrabold text-neutral-900 dark:text-white">{s.value}</span>
                <span className="text-[10px] text-neutral-500 dark:text-neutral-400">{s.label}</span>
              </div>
            ))}
          </div>

          {verifiedFollowers && (
            <a
              href={verifiedFollowers.sourceUrl}
              target="_blank"
              rel="noopener noreferrer"
              title={verifiedFollowers.note}
              className="mt-2 inline-flex items-center gap-1.5 text-[11px] font-semibold text-primary-600 hover:text-primary-700 dark:text-primary-400"
            >
              <BadgeCheck size={13} />
              عدد المتابعين موثّق من {verifiedFollowers.sourceLabel}
              <ExternalLink size={11} />
            </a>
          )}

          {/* Social links */}
          {host.social_links && Object.keys(host.social_links).length > 0 && (
            <div className="flex items-center gap-2 mt-4 flex-wrap">
              {Object.entries(host.social_links)
                .filter(([, url]) => !!url && !/\.example\.com/i.test(url as string))
                .map(([key, url]) => {
                  const Icon = socialIcons[key] || Globe;
                  return (
                    <a
                      key={key}
                      href={url as string}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
                    >
                      <Icon size={14} />
                      {socialLabels[key] || key}
                    </a>
                  );
                })}
            </div>
          )}
        </div>
      </div>

      <nav
        aria-label="التنقل في ملف المقدم"
        className="mb-6 flex gap-2 overflow-x-auto rounded-2xl border border-neutral-200 bg-white/80 p-2 shadow-sm no-scrollbar dark:border-neutral-800 dark:bg-neutral-900/80"
      >
        <a
          href="#summaries"
          className="flex-shrink-0 rounded-xl bg-primary-50 px-4 py-2 text-sm font-bold text-primary-700 transition hover:bg-primary-100 dark:bg-primary-900/30 dark:text-primary-300 dark:hover:bg-primary-900/50"
        >
          الموجزات
        </a>
        <a
          href="#full-content"
          className="flex-shrink-0 rounded-xl px-4 py-2 text-sm font-bold text-neutral-600 transition hover:bg-neutral-100 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-neutral-800 dark:hover:text-primary-300"
        >
          البرامج والحلقات
        </a>
        {hostHasVideoSection && (
          <a
            href="#videos"
            className="flex-shrink-0 rounded-xl px-4 py-2 text-sm font-bold text-neutral-600 transition hover:bg-neutral-100 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-neutral-800 dark:hover:text-primary-300"
          >
            الفيديوهات
          </a>
        )}
        {hostIsQuran && (
          <a
            href="#quran"
            className="flex-shrink-0 rounded-xl px-4 py-2 text-sm font-bold text-neutral-600 transition hover:bg-neutral-100 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-neutral-800 dark:hover:text-primary-300"
          >
            التلاوات
          </a>
        )}
      </nav>

      {/* About */}
      {host.bio_ar && (
        <div className="card-base p-5 mb-6 animate-fade-in-up">
          <h2 className="font-extrabold text-neutral-900 dark:text-white mb-2">نبذة عن {title}</h2>
          <p className="text-sm text-neutral-600 dark:text-neutral-400 leading-relaxed">{host.bio_ar}</p>
        </div>
      )}

      {/* Listening progress for this host */}
      <div className="card-base p-5 mb-6 animate-fade-in-up">
        <div className="flex flex-wrap items-end justify-between gap-3 mb-3">
          <div>
            <h2 className="font-extrabold text-neutral-900 dark:text-white">تقدّمك مع {name}</h2>
            <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-1">
              من حلقات هذا المقدم — بيتحدّث تلقائياً كل ما تسمع.
            </p>
          </div>
          <p className="text-2xl font-extrabold text-primary-700 dark:text-primary-300"><Percent value={hostProgress.percent} /></p>
        </div>
        <ProgressBar value={hostProgress.percent} size="md" variant="success" />
        <div className="flex flex-wrap gap-4 mt-3 text-xs text-neutral-500 dark:text-neutral-400">
          <span><bdi>{formatCount(hostProgress.completedEpisodes)}</bdi> حلقة مكتملة من <bdi>{formatCount(hostProgress.totalEpisodes)}</bdi></span>
          <span>{hostProgress.startedEpisodes} حلقة بدأتها</span>
          <span>تقدّم الاستماع: <Percent value={hostProgress.listenPercent} /></span>
        </div>
      </div>

      {hostIsHegazy && (
        <div className="card-base p-5 mb-6 animate-fade-in-up">
          <h2 className="font-extrabold text-neutral-900 dark:text-white mb-2">لقاءات بصوته في برامج أخرى</h2>
          <p className="text-sm text-neutral-600 dark:text-neutral-400 leading-relaxed">
            إبراهيم حجازي ضيف في هذه الحلقات، وليس مقدّمها. كل حلقة كاملة ومنسوبة لبرنامجها الأصلي؛ لا تلاوات قرآنية له في صدى.
            فيديوهاته على قناته ولقاءاته على يوتيوب روابط خارجية فقط: لا توجد ملفات صوت ثابتة لها، فهي غير قابلة للتشغيل هنا.
          </p>
          <div className="flex flex-wrap gap-2 mt-3">
            {EBRAHIM_HEGAZY_SOURCES.map((source) => (
              <a
                key={source.url}
                href={source.url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
              >
                <ExternalLink size={14} />
                {source.label}
              </a>
            ))}
          </div>
          <p className="text-xs font-bold text-neutral-500 dark:text-neutral-400 mt-4 mb-2">لقاءات فيديو أخرى (خارج صدى)</p>
          <div className="flex flex-wrap gap-2">
            {EBRAHIM_HEGAZY_VIDEO_LINKS.map((video) => (
              <a
                key={video.url}
                href={video.url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
              >
                <Youtube size={14} />
                {video.label}
              </a>
            ))}
          </div>
        </div>
      )}

      {hostIsHesham && (
        <div className="card-base p-5 mb-6 animate-fade-in-up">
          <h2 className="font-extrabold text-neutral-900 dark:text-white mb-2">مصادر موثّقة ومحتوى بصوته</h2>
          <p className="text-sm text-neutral-600 dark:text-neutral-400 leading-relaxed">
            د. هشام عصمت طبيب ومحاضر مصري يشرح العلوم الطبية الأساسية ويقدّم حلقات في السيرة النبوية.
            كل ما أضفناه هنا فيديوهات منشورة بصوته على يوتيوب، تُشغّل بمشغّل يوتيوب الرسمي داخل صدى.
            لم نجد ملفات MP3 ثابتة بترخيص عام باسمه، لذلك لا توجد حلقات صوت مختلقة ولا عدّاد استماع لهذه الفيديوهات.
          </p>
          <div className="flex flex-wrap gap-2 mt-3">
            {HESHAM_ESMAT_SOURCES.map((source) => (
              <a
                key={source.url}
                href={source.url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
              >
                <ExternalLink size={14} />
                {source.label}
              </a>
            ))}
          </div>
        </div>
      )}

      {(hostIsImmigrant || hostIsAbdulhamid) && (
        <div className="card-base p-5 mb-6 animate-fade-in-up">
          <h2 className="font-extrabold text-neutral-900 dark:text-white mb-2">مصادر موثّقة ومحتوى على يوتيوب</h2>
          <p className="text-sm text-neutral-600 dark:text-neutral-400 leading-relaxed">
            {hostIsImmigrant
              ? 'قناة The Immigrant / المهاجر يقدّمها مصري مقيم في كندا منذ أكثر من 17 سنة، يناقش فيها تحديات الحياة اليومية والهجرة والعمل وتطوير الذات من واقع تجربته.'
              : 'الشيخ عبدالحميد المهاجر خطيب حسيني من كربلاء المقدّسة، له محاضرات ودروس في الفقه واللغة والتفسير والآداب ومؤلفات في سيرة أهل البيت.'}
            {' '}كل ما أضفناه هنا فيديوهات منشورة علناً على قناته الرسمية وتُشغّل بمشغّل يوتيوب الرسمي داخل صدى.
            لم نجد ملفات صوت ثابتة منشورة باسمه، لذلك لا توجد حلقات صوت مختلقة ولا عدّاد استماع لهذه الفيديوهات.
          </p>
          <div className="flex flex-wrap gap-2 mt-3">
            {(hostIsImmigrant ? THE_IMMIGRANT_SOURCES : ABDULHAMID_ALMUHAJIR_SOURCES).map((source) => (
              <a
                key={source.url}
                href={source.url}
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
              >
                <ExternalLink size={14} />
                {source.label}
              </a>
            ))}
          </div>
        </div>
      )}

      {hostIsHegazy && (
        <YouTubeVideosSection
          channelUrl={EBRAHIM_HEGAZY_YOUTUBE_CHANNEL}
          channelName={host?.name_ar || 'إبراهيم حجازي'}
          channelSlug={host?.slug || EBRAHIM_HEGAZY_SLUG}
          videos={EBRAHIM_HEGAZY_VIDEOS}
          title="فيديوهات قناته على يوتيوب"
          description={`${EBRAHIM_HEGAZY_VIDEOS.length} فيديو من قناته الرسمية @Zigoo0 — شاهد الفيديو أو بدّل إلى «صوت فقط» من المشغل، وليست حلقات صوت.`}
        />
      )}

      {hostIsHesham && (
        <YouTubeVideosSection
          channelUrl={HESHAM_ESMAT_YOUTUBE_CHANNEL}
          channelName={host?.name_ar || 'هشام عصمت'}
          channelSlug={host?.slug || HESHAM_ESMAT_SLUG}
          videos={HESHAM_ESMAT_VIDEOS}
          title="محاضراته ولقاءاته على يوتيوب"
          description={`${HESHAM_ESMAT_VIDEOS.length} فيديو موثّق بصوته من قناته @DrHeshamEsmat — محاضرات وسلاسل ولقاءات. شاهد الفيديو أو بدّل إلى «صوت فقط» من المشغل، وليست حلقات صوت.`}
          categories={HESHAM_ESMAT_VIDEO_CATEGORIES}
        />
      )}

      {hostIsImmigrant && (
        <YouTubeVideosSection
          channelUrl={THE_IMMIGRANT_YOUTUBE_CHANNEL}
          channelName={host?.name_ar || 'المهاجر'}
          channelSlug={host?.slug || THE_IMMIGRANT_SLUG}
          videos={THE_IMMIGRANT_VIDEOS}
          title="حلقاته على يوتيوب"
          description={`${THE_IMMIGRANT_VIDEOS.length} فيديو منشور على قناته الرسمية @helfeki76 — شاهد الفيديو أو بدّل إلى «صوت فقط» من المشغل، وليست حلقات صوت.`}
        />
      )}

      {hostIsAbdulhamid && (
        <YouTubeVideosSection
          channelUrl={ABDULHAMID_ALMUHAJIR_YOUTUBE_CHANNEL}
          channelName={host?.name_ar || 'عبدالحميد المهاجر'}
          channelSlug={host?.slug || ABDULHAMID_ALMUHAJIR_SLUG}
          videos={ABDULHAMID_ALMUHAJIR_VIDEOS}
          title="محاضراته ومجالسه على يوتيوب"
          description={`${ABDULHAMID_ALMUHAJIR_VIDEOS.length} فيديو منشور على قناته الرسمية @Al-muhajir — محاضرات ودروس ومجالس. شاهد الفيديو أو بدّل إلى «صوت فقط» من المشغل، وليست حلقات صوت.`}
        />
      )}

      {hostVideoCollection && (
        <YouTubeVideosSection
          channelUrl={hostVideoCollection.channelUrl}
          channelName={hostVideoCollection.channelName}
          channelSlug={host?.slug || ''}
          videos={hostVideoCollection.videos}
          categories={hostVideoCollection.categories}
          title={hostVideoCollection.sectionTitle || 'فيديوهات على يوتيوب'}
          description={`${hostVideoCollection.videos.length} فيديو منشور على قناة ${hostVideoCollection.channelName} (@${hostVideoCollection.channelHandle}) — شاهد الفيديو أو بدّل إلى «صوت فقط» من المشغل، وليست حلقات صوت.`}
        />
      )}

      {hostIsQuran && (
        <QuranRecitationsSection
          episodes={quranEpisodes}
          recitations={quranRecitations}
          reciterName={reciterName}
          note={quranNote}
          sourceUrl={quranSourceUrl}
          sourceLabel={quranSourceLabel}
          extraSourceUrl={quranExtraSourceUrl}
          extraSourceLabel={quranExtraSourceLabel}
          editionLabel={quranEditionLabel}
          isBasel={hostIsBasel}
          currentEpisodeId={currentEpisode?.id}
          isPlaying={isPlaying}
          onPlayAll={handlePlayQuran}
          onPlay={handlePlayQuranEpisode}
        />
      )}

      {/* ---------- Part 1: summaries of every course ---------- */}
      <section id="summaries" className="mb-8 animate-fade-in-up">
        <div className="flex flex-wrap items-end justify-between gap-3 mb-4">
          <div>
            <h2 className="text-lg lg:text-xl font-extrabold text-neutral-900 dark:text-white">الموجزات</h2>
            <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">
              {hostIsVideoOnly
                ? `لا توجد حلقات صوت باسم ${name}؛ محاضراته ولقاءاته فيديوهات في القسم التالي.`
                : hostIsHegazy
                  ? `لمحة سريعة عن كل برنامج ظهر فيه ${name}، من الوصف الأصلي للبودكاست.`
                  : `لمحة سريعة عن كل دورة من دورات ${name}، من الوصف الأصلي للبودكاست.`}
            </p>
          </div>
          <Badge variant="neutral" size="sm">{(hostIsCurated ? courses : podcasts).length} ملخص</Badge>
        </div>

        {hostIsCurated ? (
          courses.length === 0 ? (
            <EmptyState text="لا توجد موجزات لهذا المقدم بعد" />
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {courses.map((course) => (
                <CuratedCourseCard
                  key={course.key}
                  course={course}
                  episodes={flat.series.items.filter((ep) => ep.courseTitle === course.title)}
                  onPlay={(episodes) => {
                    if (episodes.length > 0) playEpisode(episodes[0], episodes[0].podcast, episodes);
                  }}
                />
              ))}
            </div>
          )
        ) : podcasts.length === 0 ? (
          <EmptyState text="لا توجد موجزات لهذا المقدم بعد" />
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            {podcasts.map((p) => (
              <SummaryCard key={p.id} podcast={p} />
            ))}
          </div>
        )}
      </section>

      {/* ---------- Part 2: every course and every full episode ---------- */}
      <section id="full-content" className="mb-8 animate-fade-in-up">
        <div className="mb-4">
          <h2 className="text-lg lg:text-xl font-extrabold text-neutral-900 dark:text-white">المحتوى الكامل</h2>
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">
            كل {courseWords.many} وكل الحلقات كاملة — من غير حذف ولا اختصار، مهما كانت مدة الحلقة (حتى لو ٤ ساعات).
          </p>
        </div>

        <div className="flex items-center justify-between gap-3 mb-3">
          <h3 className="font-extrabold text-neutral-800 dark:text-neutral-200">
            كل {courseWords.many} ({(hostIsCurated ? courses : podcasts).length})
          </h3>
        </div>
        {hostIsCurated ? (
          courses.length === 0 ? (
            <EmptyState text={`لا توجد ${courseWords.empty} لهذا المقدم بعد`} />
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {courses.map((course) => (
                <CuratedCourseCard
                  key={course.key}
                  course={course}
                  episodes={flat.series.items.filter((ep) => ep.courseTitle === course.title)}
                  onPlay={(episodes) => {
                    if (episodes.length > 0) playEpisode(episodes[0], episodes[0].podcast, episodes);
                  }}
                />
              ))}
            </div>
          )
        ) : podcasts.length === 0 ? (
          <EmptyState text={`لا توجد ${courseWords.empty} لهذا المقدم بعد`} />
        ) : (
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-4">
            {podcasts.map((p) => (
              <PodcastCard key={p.id} podcast={p} />
            ))}
          </div>
        )}

        <div className="flex flex-wrap items-center justify-between gap-3 mt-8 mb-3">
          <h3 className="font-extrabold text-neutral-800 dark:text-neutral-200">
            كل الحلقات (<bdi>{formatCount(totalEpisodes)}</bdi>)
          </h3>
          <div className="flex gap-2">
            <button
              onClick={() => changeSort('latest')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
                sort === 'latest'
                  ? 'bg-primary-600 text-white'
                  : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 dark:hover:bg-primary-900/30'
              }`}
            >
              الأحدث
            </button>
            <button
              onClick={() => changeSort('top')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
                sort === 'top'
                  ? 'bg-primary-600 text-white'
                  : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 dark:hover:bg-primary-900/30'
              }`}
            >
              الأكثر استماعاً
            </button>
            <button
              onClick={() => changeSort('series')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
                sort === 'series'
                  ? 'bg-primary-600 text-white'
                  : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 dark:hover:bg-primary-900/30'
              }`}
              title="حسب الدورة — الحلقة ١ أولاً"
            >
              مرتب
            </button>
          </div>
        </div>

        <FlatEpisodeList
          state={displayList}
          onLoadMore={() => loadFlat(sort)}
          onLoadAll={loadAll}
          loadingAll={loadingAll}
          totalCount={totalEpisodes}
          onPlay={handlePlayEpisode}
          currentEpisodeId={currentEpisode?.id}
          isPlaying={isPlaying}
          showPlays={sort === 'top'}
          groupByPodcast={sort === 'series'}
          groupByCourse={hostIsCurated && sort === 'series'}
          courseOrder={presenterCourses.map((course) => course.title)}
          soloTitle={presenterSoloTitle}
        />
      </section>
    </Layout>
  );
}

function EmptyState({ text }: { text: string }) {
  return (
    <div className="flex flex-col items-center justify-center py-16 text-center">
      <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-400 mb-3">
        <Mic size={28} />
      </div>
      <p className="text-neutral-500 dark:text-neutral-400 font-semibold">{text}</p>
    </div>
  );
}

/**
 * Verified presenter videos. These are YouTube videos, never audio episodes:
 * playback uses YouTube's official embed player and nothing here enters the
 * episode counters or listening history. Choosing a card opens the global
 * player, where the same item can be watched or listened to with the video
 * hidden ("صوت فقط").
 */
function YouTubeVideosSection({
  channelUrl,
  channelName,
  channelSlug,
  videos,
  title,
  description,
  categories,
}: {
  channelUrl: string;
  channelName: string;
  channelSlug: string;
  videos: VideoItem[];
  title: string;
  description: string;
  categories?: { key: string; label: string }[];
}) {
  const [activeCategory, setActiveCategory] = useState('all');
  const [visibleCount, setVisibleCount] = useState(VIDEO_PAGE_SIZE);
  const { playVideo } = useVideoPlayer();
  const visibleVideos = useMemo(
    () =>
      !categories || activeCategory === 'all'
        ? videos
        : videos.filter((video) => 'category' in video && video.category === activeCategory),
    [videos, categories, activeCategory]
  );
  useEffect(() => {
    setVisibleCount(VIDEO_PAGE_SIZE);
  }, [visibleVideos, activeCategory]);
  const shownVideos = visibleVideos.slice(0, visibleCount);
  const hasMoreVideos = visibleVideos.length > shownVideos.length;

  const play = (video: VideoItem) => {
    const queue = visibleVideos.map((item) => ({
      id: item.id,
      title: item.title,
      channelName,
      channelSlug,
      channelUrl,
    }));
    const selected = queue.find((item) => item.id === video.id);
    if (selected) playVideo(selected, queue);
  };

  return (
    <section id="videos" className="mb-8 animate-fade-in-up">
      <div className="flex flex-wrap items-end justify-between gap-3 mb-4">
        <div>
          <h2 className="text-lg lg:text-xl font-extrabold text-neutral-900 dark:text-white">
            {title}
          </h2>
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">
            {description}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Badge variant="neutral" size="sm">{visibleVideos.length} فيديو</Badge>
          <a
            href={channelUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400 transition-all"
          >
            <Youtube size={14} />
            القناة
          </a>
        </div>
      </div>

      {categories && categories.length > 0 && (
        <div className="flex flex-wrap gap-2 mb-4">
          <button
            type="button"
            onClick={() => setActiveCategory('all')}
            className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
              activeCategory === 'all'
                ? 'bg-primary-600 text-white'
                : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400'
            }`}
          >
            الكل ({videos.length})
          </button>
          {categories.map((category) => (
            <button
              key={category.key}
              type="button"
              onClick={() => setActiveCategory(category.key)}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
                activeCategory === category.key
                  ? 'bg-primary-600 text-white'
                  : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 dark:hover:text-primary-400'
              }`}
            >
              {category.label}
            </button>
          ))}
        </div>
      )}

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
        {shownVideos.map((video) => {
          const categoryLabel = categories && 'category' in video
            ? categories.find((c) => c.key === video.category)?.label
            : undefined;
          return (
            <button
              key={video.id}
              type="button"
              onClick={() => play(video)}
              aria-label={`تشغيل ${video.title}`}
              className="card-base group overflow-hidden text-right hover:shadow-lg transition-all active:scale-[0.99] focus:outline-none focus:ring-2 focus:ring-primary-500"
            >
              <div className="relative aspect-video bg-neutral-200 dark:bg-neutral-800">
                <OptimizedImage
                  src={youtubeThumbnail(video.id)}
                  alt={video.title}
                  width={480}
                  aspect="wide"
                  className="w-full h-full object-cover"
                />
                <span className="absolute inset-0 flex items-center justify-center bg-black/20 transition-colors group-hover:bg-black/35">
                  <span className="w-11 h-11 rounded-full bg-black/70 text-white flex items-center justify-center transition-transform group-hover:scale-110">
                    <Play size={20} fill="currentColor" />
                  </span>
                </span>
                {'duration' in video && video.duration && (
                  <span className="absolute bottom-1.5 left-1.5 px-1.5 py-0.5 rounded bg-black/75 text-[10px] font-bold text-white">
                    {video.duration}
                  </span>
                )}
                <span className="absolute top-1.5 right-1.5 flex items-center gap-1 rounded-md bg-red-600/90 px-1.5 py-0.5 text-[10px] font-bold text-white">
                  <Youtube size={11} />
                  يوتيوب
                </span>
              </div>
              <div className="p-3">
                <h3 className="text-xs font-bold text-neutral-800 dark:text-neutral-200 leading-relaxed line-clamp-2">
                  {video.title}
                </h3>
                <div className="mt-1.5 flex items-center justify-between gap-2">
                  {categoryLabel ? (
                    <p className="text-[10px] text-neutral-500 dark:text-neutral-400">{categoryLabel}</p>
                  ) : (
                    <span />
                  )}
                  <span className="text-[10px] font-bold text-primary-600 dark:text-primary-400">
                    شاهد أو اسمع
                  </span>
                </div>
              </div>
            </button>
          );
        })}
      </div>

      {hasMoreVideos && (
        <div className="mt-4 flex justify-center">
          <Button
            variant="outline"
            onClick={() => setVisibleCount((count) => count + VIDEO_PAGE_SIZE)}
          >
            عرض المزيد ({formatCount(visibleVideos.length - shownVideos.length)} متبقٍ)
          </Button>
        </div>
      )}

      <p className="mt-4 text-[11px] leading-relaxed text-neutral-400 dark:text-neutral-500">
        اضغط أي فيديو لتشغيله داخل صدى. من المشغل يمكنك التبديل بين «فيديو» و«صوت فقط»،
        واستكمال الاستماع أثناء تصفّح التطبيق.
      </p>
    </section>
  );
}

function QuranRecitationsSection({
  episodes,
  recitations,
  reciterName,
  note,
  sourceUrl,
  sourceLabel,
  extraSourceUrl,
  extraSourceLabel,
  editionLabel,
  isBasel,
  currentEpisodeId,
  isPlaying,
  onPlayAll,
  onPlay,
}: {
  episodes: Episode[];
  recitations: Array<{ id: string; surahNumber: number; imageUrl?: string }>;
  reciterName: string;
  note: string;
  sourceUrl: string;
  sourceLabel: string;
  extraSourceUrl?: string;
  extraSourceLabel?: string;
  editionLabel: string;
  isBasel: boolean;
  currentEpisodeId?: string;
  isPlaying: boolean;
  onPlayAll: () => void;
  onPlay: (episode: Episode) => void;
}) {
  const surahMeta = useMemo(
    () => new Map(recitations.map((item) => [item.id, item])),
    [recitations]
  );
  const wholeQueuePlaying = episodes.some((episode) => episode.id === currentEpisodeId) && isPlaying;

  return (
    <section id="quran" className="mb-6 animate-fade-in-up">
      <div className="card-base p-5">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div className="flex items-start gap-3 min-w-0">
            <div className="w-11 h-11 rounded-xl bg-primary-50 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400 flex items-center justify-center flex-shrink-0">
              <BookOpen size={22} />
            </div>
            <div className="min-w-0">
              <h2 className="text-lg lg:text-xl font-extrabold text-neutral-900 dark:text-white">تلاوة القرآن</h2>
              <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">{note}</p>
            </div>
          </div>
          <div className="flex items-center gap-2">
            <Badge variant="neutral" size="sm">{editionLabel}</Badge>
            <button
              onClick={onPlayAll}
              className="flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-sm bg-accent-500 text-white hover:bg-accent-600 transition-all active:scale-95"
            >
              {wholeQueuePlaying ? <Pause size={16} fill="currentColor" /> : <Play size={16} fill="currentColor" />}
              تشغيل الكل
            </button>
          </div>
        </div>

        <div className="mt-4 flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-neutral-500 dark:text-neutral-400">
          <span><bdi>{formatCount(episodes.length)}</bdi> تلاوة متاحة من المصدر</span>
          <a
            href={sourceUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 text-primary-600 dark:text-primary-400 hover:underline"
          >
            المصدر: {sourceLabel} <ExternalLink size={12} />
          </a>
          {extraSourceUrl && extraSourceLabel && (
            <a
              href={extraSourceUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 text-primary-600 dark:text-primary-400 hover:underline"
            >
              ومصدر: {extraSourceLabel} <ExternalLink size={12} />
            </a>
          )}
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-2 gap-2 mt-4">
          {episodes.map((episode) => {
            const current = currentEpisodeId === episode.id;
            const meta = surahMeta.get(episode.id);
            const number = meta?.surahNumber;
            const art = meta?.imageUrl || episode.image_url;
            return (
              <div
                key={episode.id}
                className={`flex items-center gap-3 rounded-xl border p-3 transition-all ${
                  current
                    ? 'border-primary-400 bg-primary-50 dark:bg-primary-900/20'
                    : 'border-neutral-200 dark:border-neutral-700 bg-neutral-50/60 dark:bg-neutral-800/40'
                }`}
              >
                <span className="w-8 flex-shrink-0 text-center text-xs font-extrabold text-neutral-400">
                  {number !== undefined ? <bdi>{formatCount(number)}</bdi> : '—'}
                </span>
                {art && (
                  <button onClick={() => onPlay(episode)} className="flex-shrink-0" aria-label={`تشغيل ${episode.title}`}>
                    <OptimizedImage
                      src={art}
                      fallbackSrc={number !== undefined
                        ? isBasel ? baselSurahFallbackArtUrl(number) : surahArtUrl(number)
                        : undefined}
                      alt=""
                      width={96}
                      className="w-12 h-12 rounded-lg object-cover ring-1 ring-black/5 dark:ring-white/10"
                    />
                  </button>
                )}
                <button
                  onClick={() => onPlay(episode)}
                  className={`flex-shrink-0 w-9 h-9 rounded-full flex items-center justify-center transition-all active:scale-90 ${
                    current
                      ? 'bg-primary-600 text-white'
                      : 'bg-white dark:bg-neutral-800 text-primary-600 dark:text-primary-400 hover:bg-primary-600 hover:text-white'
                  }`}
                  aria-label={`تشغيل ${episode.title}`}
                >
                  {current && isPlaying
                    ? <Pause size={15} fill="currentColor" />
                    : <Play size={15} fill="currentColor" className="mr-0.5" />}
                </button>
                <div className="min-w-0 flex-1">
                  <h3 className="font-bold text-sm text-neutral-900 dark:text-neutral-100 truncate">{episode.title}</h3>
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400">تلاوة بصوت {reciterName}</p>
                </div>
                <Badge variant="neutral" size="sm" className="flex-shrink-0">صوت</Badge>
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}

function CuratedCourseCard({
  course,
  episodes,
  onPlay,
}: {
  course: PresenterCourse;
  episodes: EpisodeWithPod[];
  onPlay: (episodes: EpisodeWithPod[]) => void;
}) {
  const [expanded, setExpanded] = useState(false);
  const short = course.description.length > 240 ? `${course.description.slice(0, 239).trimEnd()}…` : course.description;

  return (
    <div className="card-base p-4 flex flex-col gap-3">
      <div className="flex items-start gap-3">
        <OptimizedImage src={course.coverUrl} alt="" width={96} className="w-12 h-12 rounded-xl object-cover flex-shrink-0" />
        <div className="min-w-0 flex-1">
          <h3 className="font-extrabold text-sm text-neutral-900 dark:text-white line-clamp-2">{course.title}</h3>
          <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">{episodes.length} حلقة</p>
        </div>
      </div>

      <p className="text-sm leading-relaxed text-neutral-600 dark:text-neutral-400">
        {expanded ? course.description : short}
      </p>

      <div className="mt-auto flex items-center justify-between gap-2 pt-1">
        {course.description.length > 240 ? (
          <button
            onClick={() => setExpanded((v) => !v)}
            className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline"
          >
            {expanded ? 'تصغير' : 'المزيد'}
          </button>
        ) : (
          <span />
        )}
        <button
          onClick={() => onPlay(episodes)}
          disabled={episodes.length === 0}
          className="inline-flex items-center gap-1 text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline disabled:opacity-50"
        >
          <Play size={13} fill="currentColor" />
          شغّل الدورة
        </button>
      </div>
    </div>
  );
}

function SummaryCard({ podcast }: { podcast: PodcastWithCount }) {
  const [expanded, setExpanded] = useState(false);
  const full = stripHtml(podcast.description || '');
  const short = full.length > 240 ? `${full.slice(0, 239).trimEnd()}…` : full;

  return (
    <div className="card-base p-4 flex flex-col gap-3">
      <div className="flex items-start gap-3">
        <OptimizedImage src={podcastCoverUrl(podcast)} alt="" width={96} className="w-12 h-12 rounded-xl object-cover flex-shrink-0" />
        <div className="min-w-0 flex-1">
          <Link
            to={`/podcasts/${podcast.id}`}
            className="block font-extrabold text-sm text-neutral-900 dark:text-white hover:text-primary-600 dark:hover:text-primary-400 line-clamp-2"
          >
            {podcast.title}
          </Link>
          <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">
            {podcast.episodes_count ?? 0} حلقة
          </p>
        </div>
      </div>

      <p className="text-sm leading-relaxed text-neutral-600 dark:text-neutral-400">
        {full ? (expanded ? full : short) : 'لا يوجد وصف متاح لهذه الدورة.'}
      </p>

      <div className="mt-auto flex items-center justify-between gap-2 pt-1">
        {full.length > 240 ? (
          <button
            onClick={() => setExpanded((v) => !v)}
            className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline"
          >
            {expanded ? 'تصغير' : 'المزيد'}
          </button>
        ) : (
          <span />
        )}
        <Link
          to={`/podcasts/${podcast.id}`}
          className="text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline flex items-center gap-1"
        >
          افتح الدورة <ArrowRight size={13} />
        </Link>
      </div>
    </div>
  );
}

function FlatEpisodeList({
  state,
  onLoadMore,
  onLoadAll,
  loadingAll = false,
  totalCount,
  onPlay,
  currentEpisodeId,
  isPlaying,
  showPlays = false,
  groupByPodcast = false,
  groupByCourse = false,
  courseOrder = [],
  soloTitle = AHMED_ARABI_SOLO_TITLE,
}: {
  state: ListState;
  onLoadMore: () => void;
  onLoadAll?: () => void;
  loadingAll?: boolean;
  totalCount?: number;
  onPlay: (ep: EpisodeWithPod, queue: EpisodeWithPod[]) => void;
  currentEpisodeId?: string;
  isPlaying: boolean;
  showPlays?: boolean;
  groupByPodcast?: boolean;
  groupByCourse?: boolean;
  courseOrder?: string[];
  soloTitle?: string;
}) {
  if (state.items.length === 0) {
    return state.loading ? (
      <div className="flex items-center justify-center py-16">
        <div className="w-9 h-9 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
      </div>
    ) : (
      <EmptyState text="لا توجد حلقات بعد" />
    );
  }

  const groups = new Map<string, { id: string; title: string; items: EpisodeWithPod[] }>();
  if (groupByCourse || groupByPodcast) {
    state.items.forEach((ep) => {
      const key = groupByCourse
        ? ep.courseTitle || soloTitle
        : ep.podcast_id || 'other';
      const group = groups.get(key) || {
        id: key,
        title: groupByCourse
          ? key
          : ep.podcast?.title || 'حلقات أخرى',
        items: [],
      };
      group.items.push(ep);
      groups.set(key, group);
    });
  }
  const courseIndex = (title: string) => {
    if (!groupByCourse) return -1;
    const index = courseOrder.indexOf(title);
    return index === -1 ? courseOrder.length : index;
  };
  const orderedGroups = [...groups.values()].sort(
    (a, b) =>
      courseIndex(a.title) - courseIndex(b.title) ||
      (groupByCourse ? 0 : b.items.length - a.items.length) ||
      a.title.localeCompare(b.title, 'ar')
  );

  return (
    <div>
      {groupByPodcast || groupByCourse ? (
        <div className="space-y-7">
          {orderedGroups.map((group) => (
            <section key={group.id}>
              <div className="mb-2 flex items-center justify-between gap-2 border-b border-neutral-200 pb-2 dark:border-neutral-700">
                <h4 className="min-w-0 truncate text-sm font-extrabold text-neutral-800 dark:text-neutral-100">
                  {group.title}
                </h4>
                <span className="whitespace-nowrap rounded-full bg-primary-50 px-2.5 py-1 text-[11px] font-bold text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
                  {group.items.length} حلقة
                </span>
              </div>
              <div className="space-y-2">
                {group.items.map((ep, index) => (
                  <EpisodeRow
                    key={ep.id}
                    ep={ep}
                    number={index + 1}
                    onPlay={() => onPlay(ep, group.items)}
                    isCurrent={currentEpisodeId === ep.id}
                    isPlaying={isPlaying}
                    showPlays={showPlays}
                  />
                ))}
              </div>
            </section>
          ))}
        </div>
      ) : (
        <div className="space-y-2">
          {state.items.map((ep, index) => (
            <EpisodeRow
              key={ep.id}
              ep={ep}
              number={index + 1}
              onPlay={() => onPlay(ep, state.items)}
              isCurrent={currentEpisodeId === ep.id}
              isPlaying={isPlaying}
              showPlays={showPlays}
            />
          ))}
        </div>
      )}
      {state.hasMore && (
        <div className="mt-3 flex flex-col sm:flex-row gap-2">
          <button
            onClick={onLoadMore}
            disabled={state.loading || loadingAll}
            className="flex-1 py-3 rounded-xl text-sm font-bold bg-neutral-100 dark:bg-neutral-800 text-primary-600 dark:text-primary-400 hover:bg-primary-50 dark:hover:bg-primary-900/30 disabled:opacity-60 transition-all"
          >
            {state.loading ? 'جارٍ التحميل…' : `عرض المزيد (${state.items.length} من ${totalCount ?? '…'})`}
          </button>
          {onLoadAll && (
            <button
              onClick={onLoadAll}
              disabled={state.loading || loadingAll}
              className="flex-1 py-3 rounded-xl text-sm font-bold bg-primary-600 text-white hover:bg-primary-700 disabled:opacity-60 transition-all"
            >
              {loadingAll ? 'جارٍ عرض كل الحلقات…' : `عرض كل الحلقات (${totalCount ?? ''})`}
            </button>
          )}
        </div>
      )}
      {!state.hasMore && state.items.length > 0 && (
        <p className="text-center text-xs text-neutral-400 mt-3">
          تم عرض كل الحلقات (<bdi>{formatCount(state.items.length)}</bdi>) — كاملة.
        </p>
      )}
    </div>
  );
}

function EpisodeRow({
  ep,
  onPlay,
  isCurrent,
  isPlaying,
  showPlays = false,
  number,
}: {
  ep: Episode & { podcast?: Podcast };
  onPlay: (ep: Episode & { podcast?: Podcast }) => void;
  isCurrent: boolean;
  isPlaying: boolean;
  showPlays?: boolean;
  number?: number;
}) {
  return (
    <div className={`card-base p-4 flex items-center gap-4 transition-all ${isCurrent ? 'ring-2 ring-primary-500' : ''}`}>
      {number !== undefined && (
        <span className="w-6 flex-shrink-0 text-center text-xs font-extrabold text-neutral-400">
          <bdi>{formatCount(number)}</bdi>
        </span>
      )}
      <button
        onClick={() => onPlay(ep)}
        disabled={!ep.audio_url}
        aria-label={isCurrent && isPlaying ? `إيقاف ${ep.title}` : `تشغيل ${ep.title}`}
        className={`flex-shrink-0 w-11 h-11 rounded-full flex items-center justify-center transition-all active:scale-90 disabled:opacity-40 disabled:cursor-not-allowed ${
          isCurrent
            ? 'bg-primary-600 text-white'
            : 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400 hover:bg-primary-600 hover:text-white'
        }`}
      >
        {isCurrent && isPlaying ? <Pause size={18} fill="currentColor" /> : <Play size={18} fill="currentColor" className="mr-0.5" />}
      </button>
      <div className="flex-1 min-w-0">
        <h3 className="font-bold text-sm text-neutral-900 dark:text-neutral-100 truncate">{ep.title}</h3>
        {ep.podcast && (ep.podcast.id.startsWith('curated:') || ep.podcast.id.startsWith('quran:') ? (
          <span className="truncate text-xs text-neutral-500 dark:text-neutral-400">{ep.podcast.title}</span>
        ) : (
          <Link to={`/podcasts/${ep.podcast.id}`} className="text-xs text-primary-600 dark:text-primary-400 hover:underline truncate">
            {ep.podcast.title}
          </Link>
        ))}
        <div className="flex items-center gap-3 mt-0.5">
          {ep.duration_seconds > 0 && (
            <span className="text-xs text-neutral-400">{formatDuration(ep.duration_seconds)}</span>
          )}
          <span className="text-xs text-neutral-400">{formatRelativeTime(ep.published_at)}</span>
          {showPlays && ep.plays_count > 0 && (
            <span className="flex items-center gap-1 text-xs text-neutral-400">
              <Headphones size={11} />
              {formatCount(ep.plays_count)}
            </span>
          )}
        </div>
      </div>
      <DownloadButton episode={ep} podcast={ep.podcast} compact />
      {ep.podcast?.category && (
        <Badge variant="neutral" size="sm" className="hidden sm:inline-flex flex-shrink-0">
          {ep.podcast.category.name_ar}
        </Badge>
      )}
    </div>
  );
}
