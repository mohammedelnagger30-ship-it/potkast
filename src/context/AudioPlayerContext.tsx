import { createContext, useContext, useEffect, useMemo, useRef, useState, useCallback, type ReactNode } from 'react';
import { useAuth } from '@/context/AuthContext';
import { recordListeningProgress } from '@/lib/statsHelper';
import { supabase } from '@/lib/supabase';
import { bySeries } from '@/lib/episodeOrder';
import { loadFallbackEpisodes } from '@/lib/podcastFeed';
import { optimizedImageUrl } from '@/lib/imageUrls';
import { normalizeAudioUrl } from '@/lib/audioUrl';
import { localUrlFor, OFFLINE_AUDIO_PREFIX } from '@/lib/downloads';
import { isQuranRecitationId } from '@/lib/ahmedArabiQuran';
import { parsePathPlaybackSpeeds, playbackRateForPath } from '@/lib/pathPlaybackSpeed';
import { announceAudioStarted, VIDEO_STARTED_EVENT } from '@/lib/mediaEvents';
import {
  isMediaNotificationSupported,
  listenMediaNotificationActions,
  startMediaNotification,
  stopMediaNotification,
  syncMediaNotification,
  type MediaTrack,
} from '@/lib/mediaNotification';
import {
  notifyListeningCredited,
  notifyProgressChanged,
  PROGRESS_CHANGED_EVENT,
} from '@/lib/progress';
import {
  isStalledPlayback,
  nextPlaybackAttempt,
  PLAYBACK_WAIT_TIMEOUT_MS,
  takePendingListenSeconds,
} from '@/lib/audioRecovery';
import type { Episode, Podcast } from '@/types/podcast';

export type RepeatMode = 'none' | 'one' | 'all';

interface PlayerState {
  currentEpisode: Episode | null;
  currentPodcast: Podcast | null;
  queue: Episode[];
  queueIndex: number;
  isPlaying: boolean;
  isBuffering: boolean;
  playbackError: string | null;
  volume: number;
  playbackRate: number;
  repeatMode: RepeatMode;
}

export interface AudioProgressState {
  currentTime: number;
  duration: number;
  sleepTimerRemainingSeconds: number;
}

interface AudioPlayerContextValue extends PlayerState {
  playEpisode: (episode: Episode, podcast?: Podcast, queue?: Episode[], resumeSeconds?: number, queueLabel?: string) => void;
  setCurrentQueue: (episodes: Episode[], label?: string) => void;
  queueLabel: string | null;
  currentLearningPath: { id: string; title: string } | null;
  togglePlay: () => void;
  seek: (time: number) => void;
  skip: (seconds: number) => void;
  setVolume: (vol: number) => void;
  setPlaybackRate: (rate: number) => void;
  cycleRepeatMode: () => void;
  playNext: () => void;
  playPrev: () => void;
  stop: () => void;
  sleepTimerEndAt: number | null;
  setSleepTimer: (minutes: number) => void;
  cancelSleepTimer: () => void;
}

const AudioPlayerContext = createContext<AudioPlayerContextValue | undefined>(undefined);
const AudioProgressContext = createContext<AudioProgressState | undefined>(undefined);

// Try to save once per second. `onTimeUpdate` measures how far the audio
// actually advanced, so a stalled stream, a seek or a phone notification
// cannot manufacture listening time. The fractional remainder is carried in
// `pendingListenRef` until a whole second has really elapsed.
const SAVE_INTERVAL_MS = 1000;
// One RPC carries at most 15 seconds. Anything beyond that (for example after
// a throttled hidden tab) stays pending and is credited by the next save.
const MAX_LISTEN_CREDIT_PER_CALL = 15;
const newEventKey = () =>
  (globalThis.crypto?.randomUUID?.() || `listen-${Date.now()}-${Math.random().toString(36).slice(2)}`);
const PROGRESS_CACHE_KEY = 'sada:progress-cache';
const LEGACY_PROGRESS_CACHE_KEY = 'nammy:progress-cache';
const PLAYER_STATE_KEY = 'sada:audio-player:v1';
const PATH_PLAYBACK_SPEEDS_KEY = 'sada:path-playback-speeds:v1:';
const DEFAULT_PLAYBACK_RATE_KEY = 'sada:audio-playback-rate:v1';
const SLEEP_TIMER_KEY = 'sada:sleep-timer-end-at';
const MAX_SAVED_QUEUE_ITEMS = 100;
// An episode counts as listened once 90% of it has been reached. The counter
// must not wait for the native `ended` event (some streams never fire it).
const COMPLETION_RATIO = 0.9;
const PENDING_LISTEN_STATE_KEY = 'sada:pending-listening:v1';
// Legacy copy of uncredited listening seconds — must never be lost in migration.
const LEGACY_PENDING_LISTEN_STATE_KEY = 'nammy:pending-listening:v1';

interface PersistedPendingListenState {
  pending: Array<[string, number]>;
  eventKeys: Array<[string, string]>;
}

function readPendingListenState(): {
  pending: Map<string, number>;
  eventKeys: Map<string, string>;
} {
  try {
    // Adopt an old pending-credit snapshot once so saved listening seconds
    // survive the key rename; the new key takes precedence thereafter.
    const current = localStorage.getItem(PENDING_LISTEN_STATE_KEY);
    const raw = current ?? localStorage.getItem(LEGACY_PENDING_LISTEN_STATE_KEY);
    if (raw !== null && current === null) localStorage.setItem(PENDING_LISTEN_STATE_KEY, raw);
    if (!raw) return { pending: new Map(), eventKeys: new Map() };
    const state = JSON.parse(raw) as Partial<PersistedPendingListenState>;
    const pending = new Map<string, number>();
    const eventKeys = new Map<string, string>();
    if (Array.isArray(state.pending)) {
      for (const item of state.pending) {
        if (
          Array.isArray(item)
          && typeof item[0] === 'string'
          && typeof item[1] === 'number'
          && Number.isFinite(item[1])
          && item[1] > 0
        ) pending.set(item[0], item[1]);
      }
    }

    if (Array.isArray(state.eventKeys)) {
      for (const item of state.eventKeys) {
        if (Array.isArray(item) && typeof item[0] === 'string' && typeof item[1] === 'string') {
          eventKeys.set(item[0], item[1]);
        }
      }
    }
    return { pending, eventKeys };
  } catch {
    return { pending: new Map(), eventKeys: new Map() };
  }
}

function persistPendingListenState(
  pending: Map<string, number>,
  eventKeys: Map<string, string>,
) {
  try {
    const state: PersistedPendingListenState = {
      pending: [...pending.entries()].filter(([, seconds]) => seconds > 0),
      eventKeys: [...eventKeys.entries()],
    };
    localStorage.setItem(PENDING_LISTEN_STATE_KEY, JSON.stringify(state));
  } catch (error) {
    console.error('Unable to save pending listening credit', error);
  }
}

// Parsing the whole progress snapshot used to happen on every single play tap.
// Keep it in memory and invalidate it only when ProgressContext says it changed.
interface CachedHistoryRow {
  episode_id: string;
  progress_seconds: number;
  completed: boolean;
}
let progressHistoryCache: CachedHistoryRow[] | null = null;
let resumeCache: Map<string, number> | null = null;
let completedCache: Set<string> | null = null;
let progressCacheListenerAdded = false;

function cachedHistory(): CachedHistoryRow[] {
  if (!progressHistoryCache) {
    try {
      const current = localStorage.getItem(PROGRESS_CACHE_KEY);
      const raw = current ?? localStorage.getItem(LEGACY_PROGRESS_CACHE_KEY);
      if (raw !== null && current === null) localStorage.setItem(PROGRESS_CACHE_KEY, raw);
      const parsed = raw ? JSON.parse(raw) as { history?: CachedHistoryRow[] } : null;
      progressHistoryCache = parsed?.history || [];
    } catch {
      // An empty cache only means playback starts from the beginning.
      progressHistoryCache = [];
    }
    if (!progressCacheListenerAdded) {
      progressCacheListenerAdded = true;
      window.addEventListener(PROGRESS_CHANGED_EVENT, () => {
        progressHistoryCache = null;
        resumeCache = null;
        completedCache = null;
      });
    }
  }
  return progressHistoryCache;
}

function getResumeCache(): Map<string, number> {
  if (!resumeCache) {
    resumeCache = new Map();
    for (const row of cachedHistory()) {
      if (!row.completed && row.progress_seconds > 5) {
        resumeCache.set(row.episode_id, Math.floor(row.progress_seconds));
      }
    }
  }
  return resumeCache;
}

/** Episodes already marked complete, so replaying one never resets its flag. */
function getCompletedCache(): Set<string> {
  if (!completedCache) {
    completedCache = new Set();
    for (const row of cachedHistory()) {
      if (row.completed) completedCache.add(row.episode_id);
    }
  }
  return completedCache;
}

// Play the downloaded file when one exists, otherwise stream the real remote URL.
// No experimental/placeholder audio is ever played.
function resolveAudioUrl(url?: string | null, episodeId?: string): string {
  // A downloaded copy wins; otherwise normalise the remote feed URL (https
  // upgrade + HTML entity cleanup) so mixed content never blocks playback.
  return (episodeId && localUrlFor(episodeId)) || normalizeAudioUrl(url);
}

interface PersistedPlayerState {
  currentEpisode: Episode | null;
  currentPodcast: Podcast | null;
  queue: Episode[];
  queueIndex: number;
  queueLabel?: string | null;
  currentTime: number;
  volume: number;
  playbackRate: number;
  repeatMode: RepeatMode;
  syncedAt?: number;
}

interface ActiveLearningPath {
  id: string;
  title: string;
  userId: string;
}

function readPathPlaybackSpeeds(userId: string | undefined): Record<string, number> {
  if (!userId) return {};
  try {
    const raw = localStorage.getItem(`${PATH_PLAYBACK_SPEEDS_KEY}${userId}`);
    if (!raw) return {};
    return parsePathPlaybackSpeeds(JSON.parse(raw) as unknown);
  } catch (error) {
    console.error('Unable to read saved learning-path playback speeds', error);
    return {};
  }
}

function readDefaultPlaybackRate(fallback: number): number {
  try {
    const stored = Number(localStorage.getItem(DEFAULT_PLAYBACK_RATE_KEY));
    return Number.isFinite(stored) && stored >= 0.5 && stored <= 2 ? stored : fallback;
  } catch {
    return fallback;
  }
}

function objectRecord(value: unknown): Record<string, unknown> | null {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
    ? value as Record<string, unknown>
    : null;
}

function parseEpisode(value: unknown): Episode | null {
  const episode = objectRecord(value);
  if (
    !episode
    || typeof episode.id !== 'string'
    || typeof episode.podcast_id !== 'string'
    || typeof episode.title !== 'string'
    || typeof episode.audio_url !== 'string'
    || !episode.audio_url
    || typeof episode.description !== 'string'
    || typeof episode.published_at !== 'string'
    || typeof episode.duration_seconds !== 'number'
    || !Number.isFinite(episode.duration_seconds)
    || typeof episode.plays_count !== 'number'
    || !Number.isFinite(episode.plays_count)
  ) return null;

  const parsed: Episode = {
    id: episode.id,
    podcast_id: episode.podcast_id,
    title: episode.title,
    description: episode.description,
    audio_url: episode.audio_url,
    duration_seconds: Math.max(0, episode.duration_seconds),
    plays_count: Math.max(0, episode.plays_count),
    published_at: episode.published_at,
  };
  if (
    typeof episode.intro_end_seconds === 'number'
    && Number.isFinite(episode.intro_end_seconds)
    && episode.intro_end_seconds >= 0
  ) parsed.intro_end_seconds = episode.intro_end_seconds;
  if (
    typeof episode.outro_start_seconds === 'number'
    && Number.isFinite(episode.outro_start_seconds)
    && episode.outro_start_seconds >= 0
  ) parsed.outro_start_seconds = episode.outro_start_seconds;
  if (typeof episode.image_url === 'string') parsed.image_url = episode.image_url;
  if (typeof episode.source_podcast_id === 'string') parsed.source_podcast_id = episode.source_podcast_id;
  if (typeof episode.source_podcast_title === 'string') parsed.source_podcast_title = episode.source_podcast_title;
  if (typeof episode.source_podcast_cover === 'string') parsed.source_podcast_cover = episode.source_podcast_cover;
  return parsed;
}

function parsePodcast(value: unknown): Podcast | null {
  const podcast = objectRecord(value);
  const podcastTypes: Podcast['type'][] = [
    'religious', 'scientific', 'cultural', 'motivational', 'professional',
    'comedy', 'leadership', 'communication', 'improv', 'technology',
    'health', 'relationships', 'psychology', 'history', 'sports',
    'philosophy', 'kids',
  ];
  const audienceLevels: Podcast['audience_level'][] = ['beginner', 'intermediate', 'expert'];
  if (
    !podcast
    || typeof podcast.id !== 'string'
    || typeof podcast.title !== 'string'
    || typeof podcast.description !== 'string'
    || typeof podcast.host_name !== 'string'
    || typeof podcast.host_bio !== 'string'
    || !(typeof podcast.host_id === 'string' || podcast.host_id === null)
    || typeof podcast.plays_count !== 'number'
    || !Number.isFinite(podcast.plays_count)
    || typeof podcast.rating_avg !== 'number'
    || !Number.isFinite(podcast.rating_avg)
    || typeof podcast.category_id !== 'string'
    || typeof podcast.type !== 'string'
    || !podcastTypes.includes(podcast.type as Podcast['type'])
    || typeof podcast.cover_url !== 'string'
    || typeof podcast.audience_level !== 'string'
    || !audienceLevels.includes(podcast.audience_level as Podcast['audience_level'])
    || typeof podcast.created_at !== 'string'
  ) return null;

  return {
    id: podcast.id,
    title: podcast.title,
    description: podcast.description,
    host_name: podcast.host_name,
    host_bio: podcast.host_bio,
    host_id: podcast.host_id,
    plays_count: podcast.plays_count,
    rating_avg: podcast.rating_avg,
    category_id: podcast.category_id,
    type: podcast.type as Podcast['type'],
    cover_url: podcast.cover_url,
    audience_level: podcast.audience_level as Podcast['audience_level'],
    created_at: podcast.created_at,
  };
}

function episodeForStorage(episode: Episode): Episode {
  const stored = { ...episode };
  delete stored.podcast;
  return stored;
}

function clearPersistedPlayerState(): void {
  try {
    localStorage.removeItem(PLAYER_STATE_KEY);
  } catch (error) {
    console.error('Unable to clear saved audio player state', error);
  }
}

function readPersistedPlayerState(): PersistedPlayerState | null {
  try {
    const raw = localStorage.getItem(PLAYER_STATE_KEY);
    if (!raw) return null;
    const state = objectRecord(JSON.parse(raw) as unknown);
    const currentEpisode = parseEpisode(state?.currentEpisode);
    if (!state) {
      clearPersistedPlayerState();
      return null;
    }

    const currentPodcast = parsePodcast(state.currentPodcast);
    const queue = Array.isArray(state.queue)
      ? state.queue.slice(0, MAX_SAVED_QUEUE_ITEMS)
        .map(parseEpisode)
        .filter((item): item is Episode => item !== null)
        .map((item) => currentPodcast ? { ...item, podcast: currentPodcast } : item)
      : [];
    if (!currentEpisode && queue.length === 0) {
      clearPersistedPlayerState();
      return null;
    }
    const episode = currentEpisode
      ? currentPodcast ? { ...currentEpisode, podcast: currentPodcast } : currentEpisode
      : null;
    const storedIndex = typeof state.queueIndex === 'number' && Number.isInteger(state.queueIndex)
      ? state.queueIndex
      : -1;
    const matchingIndex = episode ? queue.findIndex((item) => item.id === episode.id) : -1;
    const restoredQueue = matchingIndex >= 0 ? queue : episode ? [episode] : queue;
    const queueIndex = episode
      ? matchingIndex >= 0 && storedIndex >= 0 && queue[storedIndex]?.id === episode.id
        ? storedIndex
        : 0
      : Math.min(Math.max(0, storedIndex), Math.max(0, restoredQueue.length - 1));
    const boundedNumber = (value: unknown, fallback: number, min: number, max: number) =>
      typeof value === 'number' && Number.isFinite(value)
        ? Math.min(max, Math.max(min, value))
        : fallback;
    const repeatMode = state.repeatMode === 'one' || state.repeatMode === 'all'
      ? state.repeatMode
      : 'none';

    return {
      currentEpisode: episode,
      currentPodcast,
      queue: restoredQueue,
      currentTime: boundedNumber(
        state.currentTime,
        0,
        0,
        episode?.duration_seconds || Number.MAX_SAFE_INTEGER,
      ),
      queueIndex,
      queueLabel: typeof state.queueLabel === 'string' ? state.queueLabel.slice(0, 80) : undefined,
      volume: boundedNumber(state.volume, 1, 0, 1),
      playbackRate: boundedNumber(state.playbackRate, 1, 0.5, 2),
      repeatMode,
      syncedAt: boundedNumber(state.syncedAt, 0, 0, Number.MAX_SAFE_INTEGER),
    };
  } catch (error) {
    console.error('Unable to restore saved audio player state', error);
    clearPersistedPlayerState();
    return null;
  }
}

function notificationArtist(episode: Episode | null, podcast: Podcast | null): string {
  return episode?.podcast?.title || podcast?.title || episode?.podcast?.host_name
    || podcast?.host_name || 'Sada';
}

// ProgressContext keeps a local copy of listening_history. Reading it here
// means playback can start from the saved position in one request, instead of
// starting from zero and seeking later (which forces a second range request).
function cachedResumeFor(episodeId: string): number {
  return getResumeCache().get(episodeId) || 0;
}

function withStartAt(url: string, seconds: number): string {
  if (!url || seconds <= 5) return url;
  return `${url.split('#')[0]}#t=${Math.floor(seconds)}`;
}

function isLocalAudioUrl(url: string): boolean {
  return url.startsWith('blob:')
    || url.startsWith(OFFLINE_AUDIO_PREFIX)
    || url.startsWith('/')
    || url.includes('/_capacitor_file_')
    || url.includes('/_capacitor_content_');
}

/**
 * A `#t=` fragment makes the browser wait for a second Range request before it
 * fires `playing`. On real CDNs that can add tens of seconds. Local files seek
 * instantly, so we only use the fragment there; remote audio starts now and
 * jumps to the saved position once it is already audible.
 */
function sourceFor(episodeId: string | undefined, audioUrl: string | null | undefined, resumeAt: number) {
  const url = resolveAudioUrl(audioUrl, episodeId);
  const local = isLocalAudioUrl(url);
  return { url: local ? withStartAt(url, resumeAt) : url, local };
}

function resumeAfterAudible(
  audio: HTMLAudioElement,
  time: number,
  isCurrent: () => boolean,
) {
  let applyTimeout = 0;
  let cleanupTimeout = 0;
  const cleanup = () => {
    window.clearTimeout(applyTimeout);
    window.clearTimeout(cleanupTimeout);
    audio.removeEventListener('timeupdate', onTime);
    audio.removeEventListener('playing', onPlaying);
  };
  const apply = () => {
    cleanup();
    if (!isCurrent()) return;
    try {
      if (typeof audio.fastSeek === 'function') audio.fastSeek(time);
      else audio.currentTime = time;
    } catch {
      try { audio.currentTime = time; } catch { /* source changed */ }
    }
  };

  const onTime = () => {
    if (audio.currentTime >= 0.2) {
      apply();
    }
  };
  const onPlaying = () => {
    // Fallback for browsers that don't emit timeupdate quickly.
    applyTimeout = window.setTimeout(apply, 150);
  };

  cleanupTimeout = window.setTimeout(() => {
    cleanup();
  }, 6000);
  audio.addEventListener('timeupdate', onTime);
  audio.addEventListener('playing', onPlaying, { once: true });
}

export function AudioPlayerProvider({ children }: { children: ReactNode }) {
  const { user } = useAuth();
  const [restoredPlayerState] = useState(readPersistedPlayerState);
  const [restoredPendingListenState] = useState(readPendingListenState);
  const audioRef = useRef<HTMLAudioElement | null>(null);
  const lastSaveRef = useRef(0);
  // Credit real playback time, not position differences. Seeking or reloading
  // used to be counted as listening because the old code compared absolute
  // player positions. A jump that is too large for the elapsed wall time is a
  // seek and is intentionally ignored.
  const lastTimeUpdateRef = useRef<{ at: number; position: number } | null>(null);
  const pendingListenRef = useRef(restoredPendingListenState.pending);
  // One idempotency key per pending batch. It survives retries so a failed
  // save can never credit the same seconds twice.
  const pendingEventKeyRef = useRef(restoredPendingListenState.eventKeys);
  // Saves for the same episode are serialized. Without this, a hidden-tab flush
  // and the one-second autosave could send two different batches under the same
  // idempotency key and the second batch would be silently treated as a duplicate.
  const saveChainRef = useRef(new Map<string, Promise<void>>());
  // Once crossed, completion is sticky for the session: later saves
  // (and replays) must never write `completed: false` over it.
  const completedIdsRef = useRef<Set<string>>(new Set(getCompletedCache()));
  // The deep history cache only needs refreshing on completion and every few
  // seconds; per-second credits use a lightweight event instead.
  const lastChangeNotifyRef = useRef(0);
  const saveProgressRef = useRef<(_episodeId: string, _seconds: number, _completed: boolean, _force?: boolean) => Promise<void>>(
    async () => undefined
  );
  // Hidden mobile tabs throttle `timeupdate`; the visibility handler calls this
  // through a ref so playback that advanced without an event is still measured.
  const measurePlaybackDeltaRef = useRef<() => void>(() => undefined);
  // The audio element is created once. These refs let its native handlers call
  // the newest callbacks instead of the empty first-render closures (which is
  // why "next episode after finish" never used to run).
  const handleEndedRef = useRef<() => void>(() => undefined);
  const handleMediaErrorRef = useRef<() => void>(() => undefined);
  // A finished source can emit `ended` more than once. The source token makes
  // auto-advance fire exactly once per episode, including the near-end fallback.
  const endHandledTokenRef = useRef<number>(-1);
  const progressRef = useRef(restoredPlayerState?.currentTime ?? 0);
  const lastTimeRenderRef = useRef(0);
  // Incremented whenever the source changes so a slow history lookup can't
  // seek a later episode or override a newer user action.
  const playTokenRef = useRef(0);
  const currentEpisodeRef = useRef<Episode | null>(restoredPlayerState?.currentEpisode ?? null);
  const currentPodcastRef = useRef<Podcast | null>(restoredPlayerState?.currentPodcast ?? null);
  const playNextRef = useRef<() => void>(() => undefined);
  const playPrevRef = useRef<() => void>(() => undefined);
  const stopRef = useRef<() => void>(() => undefined);
  const lastNotificationSyncRef = useRef(0);
  const playbackRateRef = useRef(restoredPlayerState?.playbackRate ?? 1);
  const resumePlaybackRef = useRef<(resumeSeconds?: number, attempt?: number) => void>(() => undefined);
  const waitingWatchdogRef = useRef<number | null>(null);

  const [currentEpisode, setCurrentEpisode] = useState<Episode | null>(restoredPlayerState?.currentEpisode ?? null);
  const [currentPodcast, setCurrentPodcast] = useState<Podcast | null>(restoredPlayerState?.currentPodcast ?? null);
  const [queue, setQueue] = useState<Episode[]>(restoredPlayerState?.queue ?? []);
  const [queueIndex, setQueueIndex] = useState(restoredPlayerState?.queueIndex ?? 0);
  const [isPlaying, setIsPlaying] = useState(false);
  const [isBuffering, setIsBuffering] = useState(false);
  const [playbackError, setPlaybackError] = useState<string | null>(null);
  const [currentTime, setCurrentTime] = useState(restoredPlayerState?.currentTime ?? 0);
  const [duration, setDuration] = useState(restoredPlayerState?.currentEpisode?.duration_seconds ?? 0);
  const [volume, setVolumeState] = useState(restoredPlayerState?.volume ?? 1);
  const [playbackRate, setPlaybackRateState] = useState(restoredPlayerState?.playbackRate ?? 1);
  const defaultPlaybackRateRef = useRef(
    readDefaultPlaybackRate(restoredPlayerState?.playbackRate ?? 1),
  );
  const [queueLabel, setQueueLabel] = useState<string | null>(restoredPlayerState?.queueLabel ?? null);
  const [currentLearningPath, setCurrentLearningPath] = useState<ActiveLearningPath | null>(null);
  const [pathPlaybackSpeeds, setPathPlaybackSpeeds] = useState<Record<string, number>>({});
  const [repeatMode, setRepeatMode] = useState<RepeatMode>(restoredPlayerState?.repeatMode ?? 'none');
  const [sleepTimerEndAt, setSleepTimerEndAt] = useState<number | null>(() => {
    try {
      const raw = Number(localStorage.getItem(SLEEP_TIMER_KEY) || 0);
      return raw > Date.now() ? raw : null;
    } catch {
      return null;
    }
  });
  const [sleepTimerRemainingSeconds, setSleepTimerRemainingSeconds] = useState(() =>
    sleepTimerEndAt ? Math.max(0, Math.ceil((sleepTimerEndAt - Date.now()) / 1000)) : 0,
  );
  const currentTimeRef = useRef(currentTime);
  currentTimeRef.current = currentTime;

  const persistPlayerState = useCallback((position = currentTimeRef.current) => {
    if (!currentEpisode) {
      if (!queueLabel || queue.length === 0) {
        clearPersistedPlayerState();
        return;
      }

      const savedQueue = queue.slice(0, MAX_SAVED_QUEUE_ITEMS);
      const syncedAt = Date.now();
      const snapshot: PersistedPlayerState = {
        currentEpisode: null,
        currentPodcast: null,
        queue: savedQueue.map(episodeForStorage),
        queueIndex: Math.min(Math.max(0, queueIndex), savedQueue.length - 1),
        queueLabel,
        currentTime: 0,
        volume,
        playbackRate,
        repeatMode,
        syncedAt,
      };
      try {
        localStorage.setItem(PLAYER_STATE_KEY, JSON.stringify(snapshot));
        if (user?.id) {
          void supabase.from('user_player_state').upsert({
            user_id: user.id,
            snapshot,
            updated_at: new Date(syncedAt).toISOString(),
          }, { onConflict: 'user_id' });
        }
      } catch (error) {
        console.error('Unable to save pinned listening queue', error);
      }
      return;
    }

    const activePodcast = currentPodcast || currentEpisode.podcast || null;
    let savedQueue = queue;
    let savedQueueIndex = savedQueue.findIndex((episode) => episode.id === currentEpisode.id);
    if (savedQueueIndex < 0) {
      savedQueue = [currentEpisode];
      savedQueueIndex = 0;
    } else if (savedQueue.length > MAX_SAVED_QUEUE_ITEMS) {
      const start = Math.max(
        0,
        Math.min(savedQueueIndex - Math.floor(MAX_SAVED_QUEUE_ITEMS / 2), savedQueue.length - MAX_SAVED_QUEUE_ITEMS),
      );
      savedQueue = savedQueue.slice(start, start + MAX_SAVED_QUEUE_ITEMS);
      savedQueueIndex -= start;
    }

    const syncedAt = Date.now();
    const snapshot: PersistedPlayerState = {
      currentEpisode: episodeForStorage(currentEpisode),
      currentPodcast: activePodcast,
      queue: savedQueue.map(episodeForStorage),
      queueIndex: savedQueueIndex,
      queueLabel,
      currentTime: Number.isFinite(position)
        ? Math.min(Math.max(0, position), currentEpisode.duration_seconds || Number.MAX_SAFE_INTEGER)
        : 0,
      volume,
      playbackRate,
      repeatMode,
      syncedAt,
    };
    try {
      localStorage.setItem(PLAYER_STATE_KEY, JSON.stringify(snapshot));
      if (user?.id) {
        void supabase.from('user_player_state').upsert({
          user_id: user.id,
          snapshot,
          updated_at: new Date(syncedAt).toISOString(),
        }, { onConflict: 'user_id' });
      }
    } catch (error) {
      console.error('Unable to save audio player state', error);
    }
  }, [currentEpisode, currentPodcast, queue, queueIndex, queueLabel, volume, playbackRate, repeatMode, user?.id]);
  const persistPlayerStateRef = useRef(persistPlayerState);
  persistPlayerStateRef.current = persistPlayerState;

  useEffect(() => {
    if (!currentEpisode) {
      persistPlayerStateRef.current();
      return;
    }
    persistPlayerStateRef.current();
  }, [currentEpisode, currentPodcast, queue, queueIndex, volume, playbackRate, repeatMode, persistPlayerState]);

  useEffect(() => {
    setPathPlaybackSpeeds(readPathPlaybackSpeeds(user?.id));
  }, [user?.id]);

  useEffect(() => {
    if (!user?.id) return undefined;
    let active = true;
    void (async () => {
      try {
        const { data, error } = await supabase
          .from('user_player_state')
          .select('snapshot,updated_at')
          .eq('user_id', user.id)
          .maybeSingle();
        if (error) throw error;
        if (!active || !data) return;
        const snapshot = objectRecord(data.snapshot);
        if (!snapshot) return;
        const remoteEpisode = parseEpisode(snapshot.currentEpisode);
        const remotePodcast = parsePodcast(snapshot.currentPodcast);
        const remoteQueue = Array.isArray(snapshot.queue)
          ? snapshot.queue
            .slice(0, MAX_SAVED_QUEUE_ITEMS)
            .map(parseEpisode)
            .filter((item): item is Episode => item !== null)
          : [];
        if (!remoteEpisode && remoteQueue.length === 0) return;

        const serverUpdatedAt = typeof data.updated_at === 'string'
          ? Date.parse(data.updated_at)
          : 0;
        const localSyncedAt = restoredPlayerState?.syncedAt || 0;
        if (serverUpdatedAt <= localSyncedAt) return;

        const episode = remoteEpisode
          ? remotePodcast ? { ...remoteEpisode, podcast: remotePodcast } : remoteEpisode
          : null;
        const storedIndex = typeof snapshot.queueIndex === 'number' && Number.isInteger(snapshot.queueIndex)
          ? snapshot.queueIndex
          : 0;
        const matchingIndex = episode ? remoteQueue.findIndex((item) => item.id === episode.id) : -1;
        const queue = matchingIndex >= 0 ? remoteQueue : episode ? [episode] : remoteQueue;
        const queueIndex = episode
          ? Math.min(Math.max(0, matchingIndex >= 0 ? storedIndex : 0), Math.max(0, queue.length - 1))
          : Math.min(Math.max(0, storedIndex), Math.max(0, queue.length - 1));
        const currentTime = typeof snapshot.currentTime === 'number' && Number.isFinite(snapshot.currentTime)
          ? Math.max(0, snapshot.currentTime)
          : 0;

        currentEpisodeRef.current = episode;
        currentPodcastRef.current = remotePodcast;
        progressRef.current = currentTime;
        setCurrentEpisode(episode);
        setCurrentPodcast(remotePodcast);
        setQueue(queue);
        setQueueIndex(queueIndex);
        setQueueLabel(typeof snapshot.queueLabel === 'string' ? snapshot.queueLabel.slice(0, 80) : null);
        setCurrentTime(currentTime);
        setDuration(episode?.duration_seconds || 0);
        if (typeof snapshot.volume === 'number' && Number.isFinite(snapshot.volume)) {
          setVolumeState(Math.min(1, Math.max(0, snapshot.volume)));
        }
        if (typeof snapshot.playbackRate === 'number' && Number.isFinite(snapshot.playbackRate)) {
          setPlaybackRateState(Math.min(2, Math.max(0.5, snapshot.playbackRate)));
        }
        if (snapshot.repeatMode === 'one' || snapshot.repeatMode === 'all' || snapshot.repeatMode === 'none') {
          setRepeatMode(snapshot.repeatMode);
        }
      } catch (syncError) {
        console.error('Unable to restore cross-device player state', syncError);
      }
    })();
    return () => { active = false; };
  }, [restoredPlayerState?.syncedAt, user?.id]);

  const activeEpisodeId = currentEpisode?.id;
  const activeUserId = user?.id;
  useEffect(() => {
    let active = true;
    setCurrentLearningPath(null);
    if (!activeUserId || !activeEpisodeId || activeEpisodeId.includes(':')) return undefined;

    const loadPath = async () => {
      const { data: enrollments, error: enrollmentsError } = await supabase
        .from('user_path_enrollments')
        .select('path_id')
        .eq('user_id', activeUserId);
      if (enrollmentsError) throw enrollmentsError;
      const pathIds = (enrollments || []).map((row) => row.path_id);
      if (pathIds.length === 0) return;

      const { data: matchingSteps, error: stepsError } = await supabase
        .from('learning_path_steps')
        .select('path_id')
        .eq('linked_episode_id', activeEpisodeId)
        .in('path_id', pathIds)
        .limit(1);
      if (stepsError) throw stepsError;
      const pathId = matchingSteps?.[0]?.path_id;
      if (!pathId) return;

      const { data: path, error: pathError } = await supabase
        .from('learning_paths')
        .select('id,title')
        .eq('id', pathId)
        .maybeSingle();
      if (pathError) throw pathError;
      if (active && path) setCurrentLearningPath({ ...path, userId: activeUserId });
    };

    void loadPath().catch((error: unknown) => {
      if (active) console.error('Unable to load current learning path for playback speed', error);
    });
    return () => { active = false; };
  }, [activeEpisodeId, activeUserId]);

  const hasLoadedSkipMarkers = Boolean(
    currentEpisode
    && (
      currentEpisode.intro_end_seconds !== undefined
      || currentEpisode.outro_start_seconds !== undefined
    ),
  );
  useEffect(() => {
    let active = true;
    if (
      !activeEpisodeId
      || activeEpisodeId.includes(':')
      || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(activeEpisodeId)
      || hasLoadedSkipMarkers
    ) return undefined;

    void (async () => {
      try {
        const { data, error } = await supabase
          .from('episodes')
          .select('intro_end_seconds,outro_start_seconds')
          .eq('id', activeEpisodeId)
          .maybeSingle();
        if (error) throw error;
        if (!active || !data) return;
        setCurrentEpisode((episode) => (
          episode?.id === activeEpisodeId
            ? { ...episode, ...data }
            : episode
        ));
      } catch (error) {
        if (active) console.error('Unable to load episode skip markers', error);
      }
    })();

    return () => { active = false; };
  }, [activeEpisodeId, currentEpisode, hasLoadedSkipMarkers]);

  useEffect(() => {
    const pathIsActive = currentLearningPath && currentLearningPath.userId === user?.id;
    setPlaybackRateState(playbackRateForPath(
      pathIsActive ? currentLearningPath.id : null,
      pathPlaybackSpeeds,
      defaultPlaybackRateRef.current,
    ));
  }, [currentLearningPath, pathPlaybackSpeeds, user?.id]);

  useEffect(() => {
    if (!currentEpisode) return undefined;
    const interval = window.setInterval(() => {
      const audio = audioRef.current;
      const position = audio && Number.isFinite(audio.currentTime)
        ? Math.max(audio.currentTime, progressRef.current)
        : progressRef.current;
      persistPlayerStateRef.current(position);
    }, 2500);
    return () => window.clearInterval(interval);
  }, [currentEpisode]);

  /**
   * Resume the current episode from the app UI or the Android notification.
   *
   * A notification action is not a WebView user gesture, and Android may leave
   * the media element in a stalled state after a long background pause. Play can
   * also stay pending instead of rejecting, so a watchdog rebuilds the source a
   * couple of times when no audio frame actually arrives.
   */
  const resumePlayback = useCallback((resumeSeconds?: number, attempt = 0) => {
    const audio = audioRef.current;
    const episode = currentEpisodeRef.current;
    if (!audio || !episode?.audio_url) return;
    setPlaybackError(null);
    const ep = episode;
    const el = audio;

    const savedPosition = progressRef.current > 0 ? progressRef.current : el.currentTime;
    const resumeAt = Math.max(0, Math.floor(resumeSeconds ?? savedPosition ?? 0));

    function armWatchdog(token: number, currentAttempt: number) {
      let started = false;
      let timer = 0;

      const cleanup = () => {
        window.clearTimeout(timer);
        el.removeEventListener('playing', onPlaying);
        el.removeEventListener('timeupdate', onTime);
      };
      const onPlaying = () => { started = true; cleanup(); };
      const onTime = () => {
        if (!el.paused && el.currentTime > 0) {
          started = true;
          setIsPlaying(true);
          setIsBuffering(false);
          cleanup();
        }
      };

      timer = window.setTimeout(() => {
        cleanup();
        if (started || token !== playTokenRef.current || audioRef.current !== el) return;
        if (currentAttempt >= 2) {
          setIsPlaying(false);
          setIsBuffering(false);
          setPlaybackError('تعذّر تحميل مصدر الصوت. حاول إعادة التشغيل أو اختر حلقة أخرى.');
          return;
        }
        // No 'playing' event: the WebView accepted play() but never resumed.
        // Rebuilding the source clears the stalled media pipeline.
        startFresh(currentAttempt + 1);
      }, 1500);

      el.addEventListener('playing', onPlaying, { once: true });
      el.addEventListener('timeupdate', onTime);
    }

    function startFresh(currentAttempt: number) {
      const token = ++playTokenRef.current;
      const local = isLocalAudioUrl(resolveAudioUrl(ep.audio_url, ep.id));
      const source = sourceFor(ep.id, ep.audio_url, local ? resumeAt : 0);
      el.src = source.url;
      // Clear any stale MEDIA_ELEMENT_ERROR left by a previous stop()/source swap.
      el.load();
      el.playbackRate = playbackRateRef.current;
      setIsBuffering(true);
      void el.play().catch(() => {
        const retryAttempt = nextPlaybackAttempt(currentAttempt);
        if (token === playTokenRef.current && retryAttempt !== null) {
          startFresh(retryAttempt);
        } else if (token === playTokenRef.current) {
          setIsPlaying(false);
          setIsBuffering(false);
          setPlaybackError('تعذّر تحميل مصدر الصوت. حاول إعادة التشغيل أو اختر حلقة أخرى.');
        }
      });
      if (!source.local && resumeAt > 5) {
        resumeAfterAudible(el, resumeAt, () => token === playTokenRef.current && audioRef.current === el);
      }
      armWatchdog(token, currentAttempt);
    }

    const hasSource = !!el.getAttribute('src');
    if (!hasSource || el.error || el.ended || el.readyState === 0) {
      startFresh(attempt);
      return;
    }

    if (el.ended) {
      try { el.currentTime = 0; } catch { /* ignore */ }
    }
    const token = playTokenRef.current;
    setIsBuffering(true);
    void el.play().catch(() => {
      // A backgrounded WebView can reject play() once; retry with a fresh
      // source before giving up so the notification button still works.
      const retryAttempt = nextPlaybackAttempt(attempt);
      if (token === playTokenRef.current && retryAttempt !== null) startFresh(retryAttempt);
      else if (token === playTokenRef.current) {
        setIsPlaying(false);
        setIsBuffering(false);
      }
    });
    armWatchdog(token, attempt);
  }, []);
  resumePlaybackRef.current = resumePlayback;

  // Initialize audio element once
  useEffect(() => {
    const audio = new Audio();
    audioRef.current = audio;
    // Start buffering as soon as a source is assigned so play() has data ready.
    audio.preload = 'auto';
    audio.volume = 1;

    const pushNotification = (playing: boolean) => {
      if (!isMediaNotificationSupported()) return;
      const episode = currentEpisodeRef.current;
      if (!episode) return;
      const podcast = currentPodcastRef.current;
      const track: MediaTrack = {
        title: episode.title,
        artist: notificationArtist(episode, podcast),
        artwork: optimizedImageUrl(episode.podcast?.cover_url || podcast?.cover_url, 320),
        duration: Math.floor((audio.duration || 0) * 1000),
        position: Math.floor(audio.currentTime * 1000),
        playing,
      };
      syncMediaNotification(track);
    };

    // Sample the audio clock against a monotonic wall clock. This is shared by
    // `timeupdate` and the visibility handlers: mobile browsers throttle events
    // in a hidden tab, so without the latter the advanced seconds are lost.
    const measurePlaybackDelta = () => {
      const episode = currentEpisodeRef.current;
      if (!episode || audio.paused || audio.seeking) {
        lastTimeUpdateRef.current = null;
        return;
      }
      const nowPerf = performance.now();
      const prev = lastTimeUpdateRef.current;
      if (prev) {
        const advanced = audio.currentTime - prev.position;
        const wall = Math.max(0, (nowPerf - prev.at) / 1000);
        const rate = Math.max(0.25, playbackRateRef.current || 1);
        const plausible = advanced > 0 && advanced <= Math.max(1.5, wall * rate + 0.75);
        if (plausible) {
          pendingListenRef.current.set(
            episode.id,
            (pendingListenRef.current.get(episode.id) || 0) + advanced
          );
          if (!pendingEventKeyRef.current.has(episode.id)) {
            pendingEventKeyRef.current.set(episode.id, newEventKey());
          }
          persistPendingListenState(pendingListenRef.current, pendingEventKeyRef.current);
        }
      }
      lastTimeUpdateRef.current = { at: nowPerf, position: audio.currentTime };
    };
    measurePlaybackDeltaRef.current = measurePlaybackDelta;

    const onTimeUpdate = () => {
      progressRef.current = audio.currentTime;
      measurePlaybackDelta();

      // Mark the episode complete at 90% — no need to wait for `ended`, which
      // some streams never emit. Sticky ref makes this fire exactly once.
      const episode = currentEpisodeRef.current;
      const total = audio.duration;
      if (episode && Number.isFinite(total) && total > 0
        && !completedIdsRef.current.has(episode.id)
        && audio.currentTime >= total * COMPLETION_RATIO) {
        completedIdsRef.current.add(episode.id);
        void saveProgressRef.current(episode.id, audio.currentTime, true);
      }
      // Some streams never emit `ended`. Reaching the last second is the same
      // event for the listener, so advance here too. handleEnded is token-guarded
      // and therefore safe to call from both paths.
      if (episode && Number.isFinite(total) && total > 0 && audio.currentTime >= total - 1) {
        handleEndedRef.current();
      }
      // The UI does not need 4 React renders per second. Throttling this keeps
      // the whole page responsive while the audio keeps playing smoothly.
      const now = Date.now();
      if (now - lastNotificationSyncRef.current > 5000) {
        lastNotificationSyncRef.current = now;
        pushNotification(!audio.paused);
      }
      if (now - lastTimeRenderRef.current < 500) return;
      lastTimeRenderRef.current = now;
      setCurrentTime(audio.currentTime);
    };
    const onDurationChange = () => {
      setDuration(audio.duration || 0);
      pushNotification(!audio.paused);
    };
    const onPlay = () => {
      lastTimeUpdateRef.current = { at: performance.now(), position: audio.currentTime };
      setIsPlaying(true);
      pushNotification(true);
      // A verified YouTube video must never overlap with a podcast episode.
      announceAudioStarted();
    };
    const onPlaying = () => {
      if (waitingWatchdogRef.current !== null) {
        window.clearTimeout(waitingWatchdogRef.current);
        waitingWatchdogRef.current = null;
      }
      lastTimeUpdateRef.current = { at: performance.now(), position: audio.currentTime };
      setIsPlaying(true);
      setIsBuffering(false);
      setPlaybackError(null);
      pushNotification(true);
    };
    const onWaiting = () => {
      lastTimeUpdateRef.current = null;
      setIsBuffering(true);
      if (waitingWatchdogRef.current !== null) return;
      const stalledEpisode = currentEpisodeRef.current;
      const stalledToken = playTokenRef.current;
      waitingWatchdogRef.current = window.setTimeout(() => {
        waitingWatchdogRef.current = null;
        if (stalledEpisode?.id !== currentEpisodeRef.current?.id) return;
        if (stalledToken !== playTokenRef.current) return;
        if (isStalledPlayback(audio.paused, audio.readyState)) {
          resumePlaybackRef.current();
        }
      }, PLAYBACK_WAIT_TIMEOUT_MS);
    };
    const onPause = () => {
      if (waitingWatchdogRef.current !== null) {
        window.clearTimeout(waitingWatchdogRef.current);
        waitingWatchdogRef.current = null;
      }
      lastTimeUpdateRef.current = null;
      setIsPlaying(false);
      setIsBuffering(false);
      pushNotification(false);
      // The 1-second autosave is torn down as soon as `isPlaying` flips false.
      // Flush the seconds measured since the last save here, otherwise pausing
      // (or stopping from the phone notification) silently drops them.
      const current = currentEpisodeRef.current;
      // Ignore the synthetic pause emitted while swapping `audio.src`: there
      // the old position is still cached but currentTime has already reset.
      if (current && progressRef.current > 0
        && Math.abs(audio.currentTime - progressRef.current) < 2) {
        void saveProgressRef.current(current.id, progressRef.current, false, true);
      }
    };
    const onEnded = () => handleEndedRef.current();
    const onLoadedMetadata = () => {
      setDuration(audio.duration || 0);
      pushNotification(!audio.paused);
    };
    const onError = () => {
      if (waitingWatchdogRef.current !== null) {
        window.clearTimeout(waitingWatchdogRef.current);
        waitingWatchdogRef.current = null;
      }
      setIsPlaying(false);
      setIsBuffering(false);
      setPlaybackError('تعذّر تحميل مصدر الصوت. حاول إعادة التشغيل أو اختر حلقة أخرى.');
      pushNotification(false);
      handleMediaErrorRef.current();
    };

    audio.addEventListener('timeupdate', onTimeUpdate);
    audio.addEventListener('durationchange', onDurationChange);
    audio.addEventListener('loadedmetadata', onLoadedMetadata);
    audio.addEventListener('play', onPlay);
    audio.addEventListener('playing', onPlaying);
    audio.addEventListener('waiting', onWaiting);
    audio.addEventListener('pause', onPause);
    audio.addEventListener('ended', onEnded);
    audio.addEventListener('error', onError);

    return () => {
      audio.removeEventListener('timeupdate', onTimeUpdate);
      audio.removeEventListener('durationchange', onDurationChange);
      audio.removeEventListener('loadedmetadata', onLoadedMetadata);
      audio.removeEventListener('play', onPlay);
      audio.removeEventListener('playing', onPlaying);
      audio.removeEventListener('waiting', onWaiting);
      audio.removeEventListener('pause', onPause);
      audio.removeEventListener('ended', onEnded);
      audio.removeEventListener('error', onError);
      audio.pause();
    };
  }, []);

  // The video player announces when it starts; pause the podcast audio so two
  // sources are never audible at the same time. Resume state is preserved.
  useEffect(() => {
    const pauseForVideo = () => {
      audioRef.current?.pause();
    };
    window.addEventListener(VIDEO_STARTED_EVENT, pauseForVideo);
    return () => window.removeEventListener(VIDEO_STARTED_EVENT, pauseForVideo);
  }, []);

  useEffect(() => { currentEpisodeRef.current = currentEpisode; }, [currentEpisode]);
  useEffect(() => { currentPodcastRef.current = currentPodcast; }, [currentPodcast]);

  // Start/replace the Android media notification whenever the track changes.
  useEffect(() => {
    if (!isMediaNotificationSupported()) return;
    if (!currentEpisode) {
      stopMediaNotification();
      return;
    }
    startMediaNotification({
      title: currentEpisode.title,
      artist: notificationArtist(currentEpisode, currentPodcast),
      artwork: optimizedImageUrl(currentEpisode.podcast?.cover_url || currentPodcast?.cover_url, 320),
      duration: Math.floor(duration * 1000),
      position: Math.floor(currentTime * 1000),
      playing: isPlaying,
    });
    // Position/playing are synchronised separately from audio events; only a
    // new episode or podcast needs to restart the notification.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [currentEpisode, currentPodcast]);

  // Apply playback rate
  useEffect(() => {
    playbackRateRef.current = playbackRate;
    if (audioRef.current) {
      audioRef.current.playbackRate = playbackRate;
    }
  }, [playbackRate]);

  // Apply volume
  useEffect(() => {
    if (audioRef.current) {
      audioRef.current.volume = volume;
    }
  }, [volume]);

  const saveProgress = useCallback(
    (episodeId: string, seconds: number, completed: boolean, force = false): Promise<void> => {
      // Serialize per episode: an autosave, a pause flush and a hidden-tab flush
      // can all happen in the same tick, and two concurrent RPCs would otherwise
      // reuse one idempotency key for two different batches.
      const previous = saveChainRef.current.get(episodeId) || Promise.resolve();
      const run = async () => {
        // Curated recitations/lessons have no row in listening_history; writing
        // their synthetic IDs would either fail or pollute real completion stats.
        if (!user || isQuranRecitationId(episodeId) || episodeId.startsWith('curated:')) return;
        const isComplete = completed || completedIdsRef.current.has(episodeId);
        if (isComplete) completedIdsRef.current.add(episodeId);
        const now = Date.now();
        if (!force && now - lastSaveRef.current < SAVE_INTERVAL_MS && !isComplete) return;
        lastSaveRef.current = now;

        const listenedSeconds = takePendingListenSeconds(
          pendingListenRef.current,
          episodeId,
          MAX_LISTEN_CREDIT_PER_CALL,
        );
        let eventKey = listenedSeconds > 0 ? pendingEventKeyRef.current.get(episodeId) : null;
        if (listenedSeconds > 0 && !eventKey) {
          eventKey = newEventKey();
          pendingEventKeyRef.current.set(episodeId, eventKey);
        }

        try {
          const result = await recordListeningProgress(
            user.id, episodeId, Math.floor(seconds), listenedSeconds, isComplete, eventKey
          );
          if (result?.duplicate && eventKey) {
            // The first attempt reached the server but its response was lost.
            // Remove exactly the seconds that server already paid; any newer
            // seconds stay pending for the next save. A zero-credit duplicate
            // means the key was consumed by a capped/rejected attempt, so keep
            // the pending seconds and let the next save use a fresh key.
            const already = Math.max(0, result.alreadyCreditedSeconds || 0);
            if (already > 0) {
              const remaining = pendingListenRef.current.get(episodeId) || 0;
              pendingListenRef.current.set(
                episodeId, Math.max(0, remaining - Math.min(already, listenedSeconds))
              );
            }
            pendingEventKeyRef.current.delete(episodeId);
            persistPendingListenState(pendingListenRef.current, pendingEventKeyRef.current);
          } else {
            if (eventKey) pendingEventKeyRef.current.delete(episodeId);
            notifyListeningCredited(Math.max(0, result?.creditedSeconds || 0));
            persistPendingListenState(pendingListenRef.current, pendingEventKeyRef.current);
          }
          // Resume/completion caches are expensive to rebuild. A quiet 5-second
          // cadence is enough for them; the exact seconds are already live on the
          // progress screen through LISTENING_CREDITED_EVENT.
          if (isComplete || now - lastChangeNotifyRef.current >= 5000) {
            lastChangeNotifyRef.current = now;
            notifyProgressChanged();
          }
        } catch (err) {
          console.error('Listening credit failed; seconds will be retried', err);
          // Keep the uncredited seconds so the next save can retry them. The
          // same event key is restored, so a lost response can never pay twice.
          if (listenedSeconds > 0) {
            pendingListenRef.current.set(
              episodeId, (pendingListenRef.current.get(episodeId) || 0) + listenedSeconds
            );
            if (eventKey && !pendingEventKeyRef.current.has(episodeId)) {
              pendingEventKeyRef.current.set(episodeId, eventKey);
            }
          }
          persistPendingListenState(pendingListenRef.current, pendingEventKeyRef.current);
        }
      };
      const next = previous.catch(() => undefined).then(run);
      saveChainRef.current.set(episodeId, next);
      const cleanup = () => {
        if (saveChainRef.current.get(episodeId) === next) saveChainRef.current.delete(episodeId);
      };
      next.then(cleanup, cleanup);
      return next;
    },
    [user]
  );
  // The audio element is created once on mount, so its handlers reach the
  // latest save function through this ref instead of a stale closure.
  saveProgressRef.current = saveProgress;

  /** Start one item of the active queue. Every advance path shares this so the
   * source, counting baseline and media notification cannot drift apart. */
  const startQueuedEpisode = useCallback(
    (idx: number, list: Episode[] = queue) => {
      const ep = list[idx];
      if (!ep || !audioRef.current) return false;
      const audio = audioRef.current;
      // Manual next/previous must not drop the fractional remainder of the
      // outgoing episode. saveProgress consumes pending synchronously, so this
      // can be fired before the refs and source are replaced.
      const outgoing = currentEpisodeRef.current;
      if (outgoing && outgoing.id !== ep.id) {
        measurePlaybackDeltaRef.current();
        void saveProgressRef.current(outgoing.id, audio.currentTime || progressRef.current, false, true);
      }
      const token = ++playTokenRef.current;
      endHandledTokenRef.current = -1;
      setQueueIndex(idx);
      setPlaybackError(null);
      currentEpisodeRef.current = ep;
      if (ep.podcast) currentPodcastRef.current = ep.podcast;
      setCurrentEpisode(ep);
      pendingListenRef.current.set(ep.id, 0);
      lastTimeUpdateRef.current = null;
      const local = isLocalAudioUrl(resolveAudioUrl(ep.audio_url, ep.id));
      // Auto-advance starts the next lesson from the beginning.
      const resumeAt = local ? cachedResumeFor(ep.id) : 0;
      progressRef.current = resumeAt;
      setCurrentTime(resumeAt);
      setDuration(ep.duration_seconds || 0);
      const source = sourceFor(ep.id, ep.audio_url, resumeAt);
      audio.src = source.url;
      audio.playbackRate = playbackRateRef.current;
      setIsBuffering(true);
      void audio.play().catch(() => {
        if (token === playTokenRef.current) {
          setIsPlaying(false);
          setIsBuffering(false);
          resumePlaybackRef.current(resumeAt, 1);
        }
      });
      if (!source.local && resumeAt > 5) {
        resumeAfterAudible(audio, resumeAt, () => token === playTokenRef.current && audioRef.current === audio);
      }
      return true;
    },
    [queue]
  );

  /** Favourites, downloads and mission links start with a one-item queue. Load
   * the real siblings of that podcast in series order so "next after finish"
   * works there too, not just when the user pressed "play all". */
  const loadSiblingAndPlay = useCallback(
    async (finished: Episode | null) => {
      const token = playTokenRef.current;
      const stopIfCurrent = () => {
        if (token !== playTokenRef.current) return;
        playTokenRef.current += 1;
        setIsPlaying(false);
        setIsBuffering(false);
        stopMediaNotification();
      };
      if (!finished || finished.id.startsWith('curated:') || finished.id.startsWith('quran:')) {
        stopIfCurrent();
        return;
      }
      try {
        const { data } = await supabase
          .from('episodes')
          .select('id, podcast_id, title, description, audio_url, duration_seconds, plays_count, published_at, image_url')
          .eq('podcast_id', finished.podcast_id);
        if (token !== playTokenRef.current) return;
        const siblings = ((data || []) as Episode[])
          .filter((ep) => !!ep.audio_url)
          .sort(bySeries);
        if (siblings.length === 0) {
          const fallback = await loadFallbackEpisodes(finished.podcast_id);
          if (token !== playTokenRef.current) return;
          const playable = fallback.filter((ep) => !!ep.audio_url).sort(bySeries);
          if (playable.length === 0) {
            stopIfCurrent();
            return;
          }
          const podcast = currentPodcastRef.current || finished.podcast || undefined;
          const withPodcast = playable.map((ep) => ({ ...ep, podcast: ep.podcast || podcast }));
          setQueue(withPodcast);
          startQueuedEpisode(0, withPodcast);
          return;
        }
        const currentIdx = siblings.findIndex((ep) => ep.id === finished.id);
        const nextIdx = currentIdx < 0 ? 0 : (currentIdx + 1) % siblings.length;
        const podcast = currentPodcastRef.current || finished.podcast || undefined;
        const withPodcast = siblings.map((ep) => ({ ...ep, podcast: ep.podcast || podcast }));
        setQueue(withPodcast);
        startQueuedEpisode(nextIdx, withPodcast);
      } catch {
        stopIfCurrent();
      }
    },
    [startQueuedEpisode]
  );

  const stopAfterQueue = useCallback(() => {
    playTokenRef.current += 1;
    setIsPlaying(false);
    setIsBuffering(false);
    stopMediaNotification();
  }, []);

  const handleEnded = useCallback(() => {
    if (endHandledTokenRef.current === playTokenRef.current) return;
    endHandledTokenRef.current = playTokenRef.current;

    const finished = currentEpisodeRef.current;
    if (finished) void saveProgressRef.current(finished.id, progressRef.current, true, true);

    if (repeatMode === 'one') {
      if (audioRef.current) {
        const token = ++playTokenRef.current;
        endHandledTokenRef.current = -1;
        if (finished) measurePlaybackDeltaRef.current();
        lastTimeUpdateRef.current = null;
        audioRef.current.currentTime = 0;
        setIsBuffering(true);
        void audioRef.current.play().catch(() => { if (token === playTokenRef.current) setIsPlaying(false); });
      }
      return;
    }

    // Ordered queue: lesson 1 → 2 → 3 … no matter where playback started.
    if (queueIndex >= 0 && queueIndex < queue.length - 1) {
      startQueuedEpisode(queueIndex + 1, queue);
      return;
    }
    if (repeatMode === 'all' && queue.length > 1) {
      startQueuedEpisode(0, queue);
      return;
    }
    if (queue.length <= 1) {
      void loadSiblingAndPlay(finished);
      return;
    }
    stopAfterQueue();
  }, [queue, queueIndex, repeatMode, startQueuedEpisode, loadSiblingAndPlay, stopAfterQueue]);

  // Native `ended` comes from an element created on the first render; this ref
  // keeps it connected to the latest queue/repeat state.
  handleEndedRef.current = handleEnded;
  handleMediaErrorRef.current = () => {
    const failed = currentEpisodeRef.current;
    if (failed) void loadSiblingAndPlay(failed);
  };

  // Auto-save progress periodically while playing
  useEffect(() => {
    if (!isPlaying || !currentEpisode) return;
    const interval = setInterval(() => {
      if (audioRef.current && progressRef.current > 0) {
        void saveProgress(currentEpisode.id, progressRef.current, false);
      }
    }, SAVE_INTERVAL_MS);
    return () => clearInterval(interval);
  }, [isPlaying, currentEpisode, saveProgress]);

  // Retry locally persisted failed credits even while playback is paused.
  // This also covers a resumed app session that restored pending seconds
  // after the network was unavailable during the original save.
  useEffect(() => {
    if (!user || !currentEpisode) return;
    const retry = window.setInterval(() => {
      const pending = pendingListenRef.current.get(currentEpisode.id) || 0;
      if (pending <= 0) return;
      const position = audioRef.current?.currentTime || progressRef.current;
      void saveProgressRef.current(currentEpisode.id, position, false, true);
    }, 10000);
    return () => window.clearInterval(retry);
  }, [user, currentEpisode]);

  const playEpisode = useCallback(
    (episode: Episode, podcast?: Podcast, newQueue?: Episode[], resumeSeconds = 0, newQueueLabel?: string) => {
      if (!audioRef.current) return;
      if (!episode.audio_url) return;

      if (newQueue && newQueue.length > 0) {
        setQueue(newQueue);
        const idx = newQueue.findIndex((e) => e.id === episode.id);
        setQueueIndex(idx >= 0 ? idx : 0);
        setQueueLabel(newQueueLabel || null);
      } else if (currentEpisode?.id !== episode.id) {
        setQueueLabel(null);
      }

      // If same episode, just toggle play
      if (currentEpisode?.id === episode.id) {
        if (audioRef.current.paused) {
          resumePlayback();
        } else {
          audioRef.current.pause();
        }
        return;
      }

      // Flush any playback time measured for the episode we are leaving.
      if (currentEpisode) {
        void saveProgress(currentEpisode.id, progressRef.current, false, true);
      }

      const activePodcast = podcast || episode.podcast || null;
      setPlaybackError(null);
      currentEpisodeRef.current = episode;
      currentPodcastRef.current = activePodcast;
      setCurrentEpisode(episode);
      setCurrentPodcast(activePodcast);

      const audio = audioRef.current;
      const token = ++playTokenRef.current;
      endHandledTokenRef.current = -1;
      const isCurrent = () => token === playTokenRef.current && audioRef.current === audio;
      const local = isLocalAudioUrl(resolveAudioUrl(episode.audio_url, episode.id));
      // Downloaded files seek instantly. Streamed audio starts at zero unless
      // the caller explicitly asks to continue — an implicit remote seek adds
      // a second range request and a visible stall right after the first frame.
      const resumeAt = local ? cachedResumeFor(episode.id) : Math.max(0, resumeSeconds);
      progressRef.current = resumeAt;
      setCurrentTime(resumeAt);
      setDuration(episode.duration_seconds || 0);
      // Position is resume state only. Credited seconds come from measured
      // playback, so resuming at 10:00 never adds those 10 minutes again.
      pendingListenRef.current.set(episode.id, 0);
      lastTimeUpdateRef.current = null;
      const source = sourceFor(episode.id, episode.audio_url, resumeAt);
      audio.src = source.url;
      audio.playbackRate = playbackRate;
      setIsBuffering(true);

      // Start immediately. Neither Supabase nor a remote `#t=` seek is allowed
      // to sit between the user's tap and the first audible frame.
      audio.play().catch(() => {
        if (isCurrent()) {
          setIsPlaying(false);
          setIsBuffering(false);
          resumePlaybackRef.current(resumeAt, 1);
        }
      });

      // Only an explicit "continue listening" action seeks a remote stream.
      if (!source.local && resumeAt > 5) {
        resumeAfterAudible(audio, resumeAt, isCurrent);
      }
    },
    [currentEpisode, playbackRate, resumePlayback, saveProgress]
  );

  const setCurrentQueue = useCallback((episodes: Episode[], label?: string) => {
    setQueue(episodes);
    setQueueLabel(episodes.length > 0 ? label?.trim().slice(0, 80) || null : null);
    setQueueIndex(() => {
      const id = currentEpisode?.id;
      if (!id) return 0;
      const found = episodes.findIndex((ep) => ep.id === id);
      return found >= 0 ? found : 0;
    });
  }, [currentEpisode?.id]);

  const togglePlay = useCallback(() => {
    if (!audioRef.current || !currentEpisode) return;
    if (audioRef.current.paused) {
      resumePlayback();
    } else {
      audioRef.current.pause();
    }
  }, [currentEpisode, resumePlayback]);

  const seek = useCallback((time: number) => {
    if (!audioRef.current) return;
    // A seek is not listening time; drop the interval baseline so the next
    // timeupdate cannot treat the jump as 10 minutes of playback.
    lastTimeUpdateRef.current = null;
    audioRef.current.currentTime = time;
    progressRef.current = time;
    setCurrentTime(time);
  }, []);

  const skip = useCallback((seconds: number) => {
    if (!audioRef.current) return;
    lastTimeUpdateRef.current = null;
    audioRef.current.currentTime = Math.max(0, Math.min(audioRef.current.duration, audioRef.current.currentTime + seconds));
    progressRef.current = audioRef.current.currentTime;
    setCurrentTime(audioRef.current.currentTime);
  }, []);

  const setVolume = useCallback((vol: number) => {
    setVolumeState(vol);
  }, []);

  const setPlaybackRate = useCallback((rate: number) => {
    const boundedRate = Math.min(2, Math.max(0.5, rate));
    setPlaybackRateState(boundedRate);
    defaultPlaybackRateRef.current = boundedRate;
    try {
      localStorage.setItem(DEFAULT_PLAYBACK_RATE_KEY, String(boundedRate));
    } catch (error) {
      console.error('Unable to save default playback speed', error);
    }
    if (!currentLearningPath || currentLearningPath.userId !== user?.id || !user) return;
    const next = { ...pathPlaybackSpeeds, [currentLearningPath.id]: boundedRate };
    setPathPlaybackSpeeds(next);
    try {
      localStorage.setItem(`${PATH_PLAYBACK_SPEEDS_KEY}${user.id}`, JSON.stringify(next));
    } catch (error) {
      console.error('Unable to save learning-path playback speed', error);
    }
  }, [currentLearningPath, pathPlaybackSpeeds, user]);

  const cycleRepeatMode = useCallback(() => {
    setRepeatMode((prev) => (prev === 'none' ? 'all' : prev === 'all' ? 'one' : 'none'));
  }, []);

  const playNext = useCallback(() => {
    if (queue.length === 0) return;
    const nextIdx = queueIndex + 1 < queue.length ? queueIndex + 1 : 0;
    startQueuedEpisode(nextIdx, queue);
  }, [queue, queueIndex, startQueuedEpisode]);

  const playPrev = useCallback(() => {
    if (queue.length === 0) return;
    const prevIdx = queueIndex - 1 >= 0 ? queueIndex - 1 : queue.length - 1;
    startQueuedEpisode(prevIdx, queue);
  }, [queue, queueIndex, startQueuedEpisode]);

  const stop = useCallback(() => {
    playTokenRef.current += 1;
    if (waitingWatchdogRef.current !== null) {
      window.clearTimeout(waitingWatchdogRef.current);
      waitingWatchdogRef.current = null;
    }
    if (audioRef.current) {
      audioRef.current.pause();
      audioRef.current.src = '';
    }
    currentEpisodeRef.current = null;
    currentPodcastRef.current = null;
    progressRef.current = 0;
    lastTimeUpdateRef.current = null;
    clearPersistedPlayerState();
    stopMediaNotification();
    setCurrentEpisode(null);
    setCurrentPodcast(null);
    setIsPlaying(false);
    setIsBuffering(false);
    setCurrentTime(0);
    setDuration(0);
  }, []);

  const setSleepTimer = useCallback((minutes: number) => {
    const safeMinutes = Math.min(720, Math.max(1, Math.round(minutes)));
    const endAt = Date.now() + safeMinutes * 60 * 1000;
    try {
      localStorage.setItem(SLEEP_TIMER_KEY, String(endAt));
    } catch {
      // The timer still works in memory if localStorage is unavailable.
    }
    setSleepTimerEndAt(endAt);
    setSleepTimerRemainingSeconds(safeMinutes * 60);
  }, []);

  const cancelSleepTimer = useCallback(() => {
    try {
      localStorage.removeItem(SLEEP_TIMER_KEY);
    } catch {
      // Ignore storage failures.
    }
    setSleepTimerEndAt(null);
    setSleepTimerRemainingSeconds(0);
  }, []);

  useEffect(() => {
    if (!sleepTimerEndAt) {
      setSleepTimerRemainingSeconds(0);
      return undefined;
    }

    const updateTimer = () => {
      const remaining = Math.max(0, Math.ceil((sleepTimerEndAt - Date.now()) / 1000));
      setSleepTimerRemainingSeconds(remaining);
      if (remaining > 0) return;

      try {
        localStorage.removeItem(SLEEP_TIMER_KEY);
      } catch {
        // Ignore storage failures.
      }
      setSleepTimerEndAt(null);
      audioRef.current?.pause();
      setIsPlaying(false);
      setIsBuffering(false);
    };

    updateTimer();
    const interval = window.setInterval(updateTimer, 1000);
    document.addEventListener('visibilitychange', updateTimer);
    window.addEventListener('focus', updateTimer);
    return () => {
      window.clearInterval(interval);
      document.removeEventListener('visibilitychange', updateTimer);
      window.removeEventListener('focus', updateTimer);
    };
  }, [sleepTimerEndAt]);

  // Keep stable refs for notification actions so the listener never captures
  // stale closures when the queue changes.
  useEffect(() => { playNextRef.current = playNext; }, [playNext]);
  useEffect(() => { playPrevRef.current = playPrev; }, [playPrev]);
  useEffect(() => { stopRef.current = stop; }, [stop]);

  useEffect(() => {
    if (!isMediaNotificationSupported()) return undefined;
    let handle: { remove: () => void } | null = null;
    void listenMediaNotificationActions(({ action, value }) => {
      const audio = audioRef.current;
      if (!audio) return;
      switch (action) {
        case 'play':
          resumePlayback();
          break;
        case 'pause':
          audio.pause();
          break;
        case 'next':
          playNextRef.current();
          break;
        case 'prev':
          playPrevRef.current();
          break;
        case 'seek':
          try {
            lastTimeUpdateRef.current = null;
            audio.currentTime = Math.max(0, Math.min(audio.duration || 0, value));
          } catch {
            // Source changed between the tap and the seek.
          }
          break;
        case 'stop':
          stopRef.current();
          break;
        default:
          break;
      }
    }).then((listener) => { handle = listener; }).catch(() => undefined);
    return () => { handle?.remove(); };
  }, [resumePlayback]);

  // Save progress on unmount/page hide/backgrounding. Mobile browsers do not
  // always fire pagehide when the app is merely sent to the background, so the
  // visibility change is the reliable signal for flushing pending seconds.
  useEffect(() => {
    const flush = (id: string, position: number) => {
      if (position > 0) void saveProgressRef.current(id, position, false, true);
    };
    const onHide = () => {
      // Sample before flushing: a hidden tab may have advanced the audio clock
      // without firing a throttled `timeupdate`.
      measurePlaybackDeltaRef.current();
      const episode = currentEpisodeRef.current;
      const audio = audioRef.current;
      if (episode && audio) {
        const position = Math.max(audio.currentTime, progressRef.current);
        flush(episode.id, position);
        persistPlayerStateRef.current(position);
      }
    };
    const onVisibility = () => {
      if (document.visibilityState === 'hidden') {
        onHide();
        return;
      }
      // On return, credit the wall time spent hidden before the autosave resumes.
      measurePlaybackDeltaRef.current();
      const episode = currentEpisodeRef.current;
      const audio = audioRef.current;
      if (episode && audio && !audio.paused) {
        flush(episode.id, audio.currentTime || progressRef.current);
      }
    };
    window.addEventListener('pagehide', onHide);
    document.addEventListener('visibilitychange', onVisibility);
    return () => {
      window.removeEventListener('pagehide', onHide);
      document.removeEventListener('visibilitychange', onVisibility);
    };
  }, []);

  const value = useMemo<AudioPlayerContextValue>(() => ({
    currentEpisode,
    currentPodcast,
    queue,
    queueIndex,
    queueLabel,
    currentLearningPath,
    isPlaying,
    isBuffering,
    playbackError,
    volume,
    playbackRate,
    repeatMode,
    playEpisode,
    setCurrentQueue,
    togglePlay,
    seek,
    skip,
    setVolume,
    setPlaybackRate,
    cycleRepeatMode,
    playNext,
    playPrev,
    stop,
    sleepTimerEndAt,
    setSleepTimer,
    cancelSleepTimer,
  }), [
    currentEpisode,
    currentPodcast,
    queue,
    queueIndex,
    queueLabel,
    currentLearningPath,
    isPlaying,
    isBuffering,
    playbackError,
    volume,
    playbackRate,
    repeatMode,
    playEpisode,
    setCurrentQueue,
    togglePlay,
    seek,
    skip,
    setVolume,
    setPlaybackRate,
    cycleRepeatMode,
    playNext,
    playPrev,
    stop,
    sleepTimerEndAt,
    setSleepTimer,
    cancelSleepTimer,
  ]);

  const progressValue = useMemo<AudioProgressState>(() => ({
    currentTime,
    duration,
    sleepTimerRemainingSeconds,
  }), [currentTime, duration, sleepTimerRemainingSeconds]);

  return (
    <AudioPlayerContext.Provider value={value}>
      <AudioProgressContext.Provider value={progressValue}>
        {children}
      </AudioProgressContext.Provider>
    </AudioPlayerContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useAudioPlayer() {
  const ctx = useContext(AudioPlayerContext);
  if (!ctx) throw new Error('useAudioPlayer must be used within AudioPlayerProvider');
  return ctx;
}

// eslint-disable-next-line react-refresh/only-export-components
export function useAudioProgress() {
  const ctx = useContext(AudioProgressContext);
  if (!ctx) throw new Error('useAudioProgress must be used within AudioPlayerProvider');
  return ctx;
}
