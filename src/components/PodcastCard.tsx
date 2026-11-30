import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Play, Pause, Heart, BadgeCheck, Loader2 } from 'lucide-react';
import type { Podcast, Episode } from '@/types/podcast';
import { loadQuickPlayIndex, quickEpisodeFor, rememberEpisodes } from '@/lib/quickPlay';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { Badge } from '@/components/ui';
import { OptimizedImage } from '@/components/OptimizedImage';
import { podcastCoverUrl } from '@/lib/podcastArtwork';
import { podcastLevelLabel } from '@/lib/podcastLevels';
import { loadFirstEpisodeBatch } from '@/lib/podcastFeed';
import { canonicalHostSlug } from '@/lib/hostAliases';
import { typeLabels } from '@/types/podcast';

interface PodcastCardProps {
  podcast: Podcast;
  onToggleFavorite?: (podcastId: string) => void;
  compact?: boolean;
  /** Cover of the earliest episode that has its own image. */
  episodeCover?: string | null;
}

// One lightweight lookup per podcast, reused on hover and on the actual click.
// This removes the Supabase round-trip from the click path on desktop.
const episodesCache = new Map<string, Promise<Episode[]>>();
const resolvedEpisodes = new Map<string, Episode[]>();

function episodesFor(podcastId: string): Promise<Episode[]> {
  let request = episodesCache.get(podcastId);
  if (!request) {
    request = loadFirstEpisodeBatch(podcastId, 20).then(({ episodes }) => {
      const list = episodes.filter((ep) => !!ep.audio_url);
      resolvedEpisodes.set(podcastId, list);
      rememberEpisodes(podcastId, list);
      return list;
    });
    episodesCache.set(podcastId, request);
  }
  return request;
}

/** Synchronous fast path: no click should ever wait for the episode lookup. */
function firstPlayable(podcastId: string): Episode | undefined {
  const list = resolvedEpisodes.get(podcastId);
  return list?.find((ep) => ep.audio_url);
}

export function PodcastCard({ podcast, onToggleFavorite, compact = false, episodeCover }: PodcastCardProps) {
  const navigate = useNavigate();
  const { currentEpisode, isPlaying, togglePlay, currentPodcast, playEpisode, setCurrentQueue } = useAudioPlayer();
  const [starting, setStarting] = useState(false);

  const isCurrentPodcast = currentPodcast?.id === podcast.id;

  const handlePlay = async (e: React.MouseEvent) => {
    e.preventDefault();
    e.stopPropagation();

    if (isCurrentPodcast && currentEpisode) {
      togglePlay();
      return;
    }
    if (starting) return;

    // Use the warmed episode list when available. Awaiting Supabase inside the
    // click handler used to delay `audio.play()` by hundreds of milliseconds
    // (and could lose the browser's user activation on touch devices).
    const known = resolvedEpisodes.get(podcast.id);
    const knownFirst = firstPlayable(podcast.id) || quickEpisodeFor(podcast.id);
    if (!knownFirst) void loadQuickPlayIndex();
    if (knownFirst) {
      // The index is local and synchronous, so play() runs in this gesture —
      // no Supabase round trip can eat the browser's user activation.
      playEpisode(knownFirst, podcast, known || [knownFirst]);
      if (!known) {
        void episodesFor(podcast.id).then((list) => setCurrentQueue(list));
      }
      return;
    }

    setStarting(true);
    try {
      const list = await episodesFor(podcast.id);
      const first = list.find((ep) => ep.audio_url);
      if (first) playEpisode(first, podcast, list);
    } finally {
      setStarting(false);
    }
  };

  const handleFavorite = (e: React.MouseEvent) => {
    e.preventDefault();
    e.stopPropagation();
    onToggleFavorite?.(podcast.id);
  };

  const hostLink = podcast.host?.slug ? `/hosts/${canonicalHostSlug(podcast.host.slug)}` : null;
  const hostName = podcast.host?.name_ar || podcast.host_name;
  const coverUrl = podcastCoverUrl(podcast, episodeCover);

  // The whole card is already a <Link>; nesting another <a> inside it is
  // invalid HTML, so navigate in JS from a span that looks like a link.
  const openHost = (e: React.MouseEvent | React.KeyboardEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (hostLink) navigate(hostLink);
  };

  if (compact) {
    return (
      <Link
        to={`/podcasts/${podcast.id}`}
        className="flex-shrink-0 w-40 lg:w-48 group"
      >
        <div className="relative w-full aspect-square rounded-2xl overflow-hidden mb-2 bg-neutral-200 dark:bg-neutral-800">
          {coverUrl ? (
            <OptimizedImage
              src={coverUrl}
              alt={podcast.title}
              width={320}
              className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
            />
          ) : (
            <div className="w-full h-full bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white/90 text-3xl font-extrabold">
              {podcast.title.charAt(0)}
            </div>
          )}
          <button
            onClick={handlePlay}
            onMouseEnter={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
            onFocus={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
            onTouchStart={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
            disabled={starting}
            aria-label={isCurrentPodcast && isPlaying ? 'إيقاف مؤقت' : 'تشغيل البودكاست'}
            className="absolute bottom-2 left-2 flex h-10 w-10 items-center justify-center rounded-full bg-primary-600 text-white opacity-100 shadow-lg transition-all duration-200 active:scale-90 disabled:opacity-70 sm:opacity-0 sm:group-hover:opacity-100"
          >
            {starting ? (
              <Loader2 size={18} className="animate-spin" />
            ) : isCurrentPodcast && isPlaying ? (
              <Pause size={18} fill="currentColor" />
            ) : (
              <Play size={18} fill="currentColor" className="mr-0.5" />
            )}
          </button>
        </div>
        <h3 className="text-sm font-bold text-neutral-900 dark:text-white truncate">{podcast.title}</h3>
        {hostLink ? (
          <span
            role="link"
            tabIndex={0}
            onClick={openHost}
            onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openHost(e); } }}
            className="flex w-full min-w-0 items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400 hover:text-primary-600 dark:hover:text-primary-400 transition-colors cursor-pointer"
          >
            <span className="truncate">{hostName}</span>
            {podcast.host?.is_verified && <BadgeCheck size={11} className="text-primary-600 flex-shrink-0" />}
          </span>
        ) : (
          <p className="text-xs text-neutral-500 dark:text-neutral-400 truncate">{hostName}</p>
        )}
      </Link>
    );
  }

  return (
    <Link
      to={`/podcasts/${podcast.id}`}
      className="card-base p-4 card-hover group block"
    >
      <div className="relative w-full aspect-square rounded-xl overflow-hidden mb-3 bg-neutral-200 dark:bg-neutral-800">
        {coverUrl ? (
          <OptimizedImage
            src={coverUrl}
            alt={podcast.title}
            width={400}
            className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
          />
        ) : (
          <div className="w-full h-full bg-gradient-to-br from-primary-700 to-primary-900 flex items-center justify-center text-white/90 text-4xl font-extrabold">
            {podcast.title.charAt(0)}
          </div>
        )}
        <button
          onClick={handlePlay}
          onMouseEnter={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
          onFocus={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
          onTouchStart={() => { void episodesFor(podcast.id); void loadQuickPlayIndex(); }}
          disabled={starting}
          aria-label={isCurrentPodcast && isPlaying ? 'إيقاف مؤقت' : 'تشغيل البودكاست'}
          className="absolute bottom-2 left-2 flex h-11 w-11 items-center justify-center rounded-full bg-primary-600 text-white opacity-100 shadow-lg transition-all duration-200 active:scale-90 disabled:opacity-70 sm:opacity-0 sm:group-hover:opacity-100"
        >
          {starting ? (
            <Loader2 size={20} className="animate-spin" />
          ) : isCurrentPodcast && isPlaying ? (
            <Pause size={20} fill="currentColor" />
          ) : (
            <Play size={20} fill="currentColor" className="mr-0.5" />
          )}
        </button>
        {onToggleFavorite && (
          <button
            onClick={handleFavorite}
            aria-label={podcast.is_favorited ? `إزالة ${podcast.title} من المفضلة` : `إضافة ${podcast.title} إلى المفضلة`}
            aria-pressed={podcast.is_favorited}
            className={`absolute top-2 left-2 w-9 h-9 rounded-full backdrop-blur-md flex items-center justify-center transition-all ${
              podcast.is_favorited
                ? 'bg-error-500/90 text-white'
                : 'bg-black/30 text-white opacity-0 group-hover:opacity-100'
            }`}
          >
            <Heart size={16} fill={podcast.is_favorited ? 'currentColor' : 'none'} />
          </button>
        )}
      </div>
      <div className="flex items-center gap-1.5 mb-1.5 flex-wrap">
        <Badge variant="primary" size="sm">{typeLabels[podcast.type] || podcast.type}</Badge>
        <Badge variant="neutral" size="sm">{podcastLevelLabel(podcast.audience_level)}</Badge>
        {podcast.uses_host_feed && (
          <Badge variant="accent" size="sm">مكتبة المقدم</Badge>
        )}
      </div>
      <h3 className="font-bold text-neutral-900 dark:text-white truncate">{podcast.title}</h3>
      {hostLink ? (
        <span
          role="link"
          tabIndex={0}
          onClick={openHost}
          onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openHost(e); } }}
          className="flex w-full min-w-0 items-center gap-1 text-sm text-neutral-500 dark:text-neutral-400 hover:text-primary-600 dark:hover:text-primary-400 transition-colors cursor-pointer"
        >
          <span className="truncate">{hostName}</span>
          {podcast.host?.is_verified && <BadgeCheck size={13} className="text-primary-600 flex-shrink-0" />}
        </span>
      ) : (
        <p className="text-sm text-neutral-500 dark:text-neutral-400 truncate">{hostName}</p>
      )}
    </Link>
  );
}
