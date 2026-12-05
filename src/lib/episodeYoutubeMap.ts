/**
 * Manual mapping of Sada/RSS episodes to their official YouTube video IDs
 * when a real video version exists (different platform). Add entries as needed.
 *
 * Key: episode.id (from Supabase/RSS). Value: YouTube video id (the `v=` part).
 */
export const EPISODE_YOUTUBE_MAP: Record<string, string> = {
  // Add real episode ids and their YouTube video ids here.
};

export function youtubeIdFromText(text?: string | null): string | null {
  if (!text) return null;
  // youtu.be/<id>
  const short = text.match(/youtu\.be\/([a-zA-Z0-9_-]{6,15})/);
  if (short?.[1]) return short[1];
  // youtube.com/watch?v=<id> (also handles &amp; in HTML entities)
  const long = text.match(/[?&]v=([a-zA-Z0-9_-]{6,15})/);
  if (long?.[1]) return long[1];
  // youtube.com/embed/<id>
  const embed = text.match(/youtube\.com\/embed\/([a-zA-Z0-9_-]{6,15})/);
  if (embed?.[1]) return embed[1];
  return null;
}

export function youtubeIdForEpisode(episodeId: string, description?: string | null): string | null {
  return EPISODE_YOUTUBE_MAP[episodeId] || youtubeIdFromText(description) || null;
}
