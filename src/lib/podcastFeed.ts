import { supabase } from './supabase';
import type { Episode } from '@/types/podcast';

/**
 * Real episodes for a podcast page, card or download queue.
 *
 * Old seed shells have no episodes of their own after the placeholder audio was
 * removed. Where the shell names a presenter who really has imported episodes,
 * the catalog exposes that presenter's feed through `podcast_fallback_episodes`.
 * Nothing here generates an episode, title, duration or play count.
 */

const FALLBACK_LIMIT = 40;
const DIRECT_PAGE_SIZE = 500;

type FallbackRow = {
  id: string;
  podcast_id: string;
  title: string;
  description?: string | null;
  audio_url?: string | null;
  duration_seconds?: number | string | null;
  published_at?: string | null;
  plays_count?: number | string | null;
  image_url?: string | null;
  source_podcast_id?: string | null;
  source_podcast_title?: string | null;
  source_podcast_cover?: string | null;
};

function numeric(value: number | string | null | undefined): number {
  const parsed = Number(value ?? 0);
  return Number.isFinite(parsed) ? parsed : 0;
}

function fromFallbackRow(row: FallbackRow): Episode {
  return {
    id: row.id,
    podcast_id: row.podcast_id,
    title: row.title,
    description: row.description || '',
    audio_url: row.audio_url || '',
    duration_seconds: numeric(row.duration_seconds),
    published_at: row.published_at || '',
    plays_count: numeric(row.plays_count),
    image_url: row.image_url || undefined,
    source_podcast_id: row.source_podcast_id || undefined,
    source_podcast_title: row.source_podcast_title || undefined,
    source_podcast_cover: row.source_podcast_cover || undefined,
  };
}

export async function loadFallbackEpisodes(
  podcastId: string,
  limit = FALLBACK_LIMIT
): Promise<Episode[]> {
  const { data, error } = await supabase.rpc('podcast_fallback_episodes', {
    p_podcast_id: podcastId,
  });
  if (error) {
    console.warn('Fallback feed unavailable:', error.message);
    return [];
  }
  const rows = Array.isArray(data) ? (data as FallbackRow[]) : [];
  return rows.slice(0, Math.max(0, limit)).map(fromFallbackRow);
}

export interface FirstEpisodeBatch {
  episodes: Episode[];
  usesHostFeed: boolean;
}

/** Direct episodes first; only an empty show falls back to its presenter's feed. */
export async function loadFirstEpisodeBatch(
  podcastId: string,
  limit = 100
): Promise<FirstEpisodeBatch> {
  const { data, error } = await supabase
    .from('episodes')
    .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url,intro_end_seconds,outro_start_seconds')
    .eq('podcast_id', podcastId)
    .order('title', { ascending: true })
    .range(0, Math.max(0, limit - 1));

  if (error) {
    console.warn('Episodes unavailable:', error.message);
    return { episodes: [], usesHostFeed: false };
  }

  const direct = (data || []) as Episode[];
  if (direct.length > 0) return { episodes: direct, usesHostFeed: false };

  const fallback = await loadFallbackEpisodes(podcastId, Math.min(limit, FALLBACK_LIMIT));
  return { episodes: fallback, usesHostFeed: fallback.length > 0 };
}

/** Everything a podcast can legitimately download: its own feed, or the real host feed. */
export async function loadAllPodcastEpisodes(podcastId: string): Promise<Episode[]> {
  const all: Episode[] = [];
  let offset = 0;

  while (true) {
    const { data, error } = await supabase
      .from('episodes')
      .select('id,podcast_id,title,description,audio_url,duration_seconds,plays_count,published_at,image_url,intro_end_seconds,outro_start_seconds')
      .eq('podcast_id', podcastId)
      .order('published_at', { ascending: false })
      .range(offset, offset + DIRECT_PAGE_SIZE - 1);
    if (error) throw error;

    const batch = (data || []) as Episode[];
    all.push(...batch);
    if (batch.length < DIRECT_PAGE_SIZE) break;
    offset += DIRECT_PAGE_SIZE;
  }

  return all.length > 0 ? all : loadFallbackEpisodes(podcastId);
}

/** One catalog read instead of one RPC per empty card. */
export async function loadFallbackEpisodeCounts(): Promise<Record<string, number>> {
  const { data, error } = await supabase.rpc('podcast_fallback_counts');
  if (error) {
    console.warn('Fallback counts unavailable:', error.message);
    return {};
  }

  const counts: Record<string, number> = {};
  const rows = Array.isArray(data) ? (data as { id: string; count: number | string }[]) : [];
  rows.forEach((row) => {
    const count = numeric(row.count);
    if (row.id && count > 0) counts[row.id] = count;
  });
  return counts;
}
