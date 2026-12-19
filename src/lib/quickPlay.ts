import type { Episode } from '@/types/podcast';
import { normalizeAudioUrl } from '@/lib/audioUrl';
import { supabase } from '@/lib/supabase';

/**
 * Instant-play index.
 *
 * `public/first-episodes.json` is generated from the real catalog by
 * `scripts/build-quickplay-index.mjs`. It holds the newest playable episode of
 * each podcast so a play button never has to await Supabase before calling
 * `audio.play()`. A copy is kept in localStorage for offline/cold starts.
 */
const CACHE_KEY = 'sada:quickplay-index';
const META_KEY = 'sada:quickplay-meta';
const INDEX_URL = '/first-episodes.json';

type IndexRow = Pick<
  Episode,
  'id' | 'podcast_id' | 'title' | 'audio_url' | 'duration_seconds'
>;

const quickEpisodes = new Map<string, Episode>();
const pendingEpisodeLoads = new Map<string, Promise<Episode | undefined>>();
let loadedFromCache = false;
let loadPromise: Promise<void> | null = null;

function normalizeEpisode(row: IndexRow | Episode): Episode | null {
  const audioUrl = normalizeAudioUrl(row?.audio_url);
  if (!audioUrl) return null;
  const base = row as Episode;
  return {
    ...base,
    description: base.description || '',
    plays_count: base.plays_count || 0,
    audio_url: audioUrl,
    podcast_id: row.podcast_id,
  } as Episode;
}

function seed(rows: Record<string, IndexRow>) {
  for (const [podcastId, row] of Object.entries(rows)) {
    const episode = normalizeEpisode(row);
    if (episode) quickEpisodes.set(podcastId, episode);
  }
}

/** Parse the saved copy only when the idle loader runs, never before first paint. */
function seedFromCache(): void {
  if (loadedFromCache) return;
  loadedFromCache = true;
  try {
    const raw = localStorage.getItem(CACHE_KEY);
    if (raw) seed(JSON.parse(raw) as Record<string, IndexRow>);
  } catch {
    // Ignore a blocked or corrupted cache - the network index still loads.
  }
}

/** Seed the locally cached index without fetching the 280KB network snapshot. */
export function warmQuickPlayFromCache(): void {
  seedFromCache();
}

export function quickEpisodeFor(podcastId: string): Episode | undefined {
  return quickEpisodes.get(podcastId);
}

export function rememberEpisodes(podcastId: string, episodes: Episode[]) {
  const first = episodes.find((ep) => ep.audio_url);
  if (!first) return;
  const episode = normalizeEpisode(first);
  if (episode) quickEpisodes.set(podcastId, episode);
}

/**
 * Fast path for a cold start: fetch only one playable episode for a single
 * podcast instead of downloading the whole 300KB index on first play.
 */
export async function loadQuickEpisode(podcastId: string): Promise<Episode | undefined> {
  const known = quickEpisodes.get(podcastId);
  if (known) return known;
  const pending = pendingEpisodeLoads.get(podcastId);
  if (pending) return pending;

  const request = (async (): Promise<Episode | undefined> => {
    // Prefer a tiny static shard over a Supabase round trip: ~20KB instead of
    // the 320KB full index or a network query on the click path.
    const shard = podcastId.replace(/[^0-9a-f]/gi, '').slice(0, 1).toLowerCase() || 'x';
    try {
      const res = await fetch(`/quickplay/${shard}.json`);
      if (res.ok) {
        const rows = await res.json() as Record<string, IndexRow>;
        if (rows) seed(rows);
        const episode = quickEpisodes.get(podcastId);
        if (episode) return episode;
      }
    } catch {
      // Fall through to the live query when a shard is missing or offline.
    }

    const { data, error } = await supabase
      .from('episodes')
      .select('id,podcast_id,title,audio_url,duration_seconds,image_url,published_at,plays_count')
      .eq('podcast_id', podcastId)
      .not('audio_url', 'is', null)
      .neq('audio_url', '')
      .order('published_at', { ascending: false })
      .limit(1)
      .maybeSingle();

    if (error || !data) return undefined;
    const episode = normalizeEpisode(data as unknown as IndexRow);
    if (episode) quickEpisodes.set(podcastId, episode);
    return episode ?? undefined;
  })().finally(() => {
    pendingEpisodeLoads.delete(podcastId);
  });

  pendingEpisodeLoads.set(podcastId, request);
  return request;
}

export function loadQuickPlayIndex(): Promise<void> {
  if (loadPromise) return loadPromise;
  seedFromCache();
  loadPromise = fetch(INDEX_URL)
    .then((res) => (res.ok ? res.json() as Promise<Record<string, IndexRow>> : Promise.reject(new Error('index'))))
    .then((rows) => {
      seed(rows);
      // Avoid re-parsing/rewriting a 300KB snapshot on every cold start.
      // Keep only a small metadata marker in localStorage; HTTP/SW cache serves the file.
      const count = Object.keys(rows).length;
      try {
        const savedCount = Number(localStorage.getItem(META_KEY) || 0) || 0;
        if (savedCount !== count) localStorage.setItem(META_KEY, String(count));
        // Drop the old large duplicate copy if it exists.
        localStorage.removeItem(CACHE_KEY);
      } catch {
        // Storage is optional; the in-memory index is already populated.
      }
    })
    .catch(() => undefined);
  return loadPromise;
}
