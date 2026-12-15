import { supabase } from '@/lib/supabase';

/**
 * Video credit is server-authoritative, exactly like listening credit.
 *
 * The browser only reports measured playback seconds and a stable event key;
 * PostgreSQL validates elapsed wall-clock time, dedupes the event and pays
 * 1 XP for every full minute. There is deliberately no client-side award path:
 * a failed call keeps the seconds pending in the player and is retried later.
 */
export interface VideoWatchAward {
  success: boolean;
  creditedSeconds: number;
  xpAwarded: number;
  totalMinutes: number;
  totalSeconds: number;
  xp?: number | null;
  level?: number | null;
  duplicate?: boolean;
}

export interface VideoWatchHistoryRow {
  videoKey: string;
  watchedSeconds: number;
  completed: boolean;
  updatedAt: string;
}

export interface VideoWatchSummary {
  totalMinutes: number;
  totalSeconds: number;
  history: VideoWatchHistoryRow[];
}

export async function recordVideoWatch(
  videoKey: string,
  channelSlug: string,
  title: string,
  seconds: number,
  duration: number,
  eventKey: string | null,
): Promise<VideoWatchAward> {
  const { data, error } = await supabase.rpc('record_video_watch', {
    p_video_key: videoKey,
    p_channel_slug: channelSlug || null,
    p_title: title || null,
    p_seconds: Math.max(0, Math.floor(seconds || 0)),
    p_duration: Math.max(0, Math.floor(duration || 0)),
    p_event_key: eventKey || null,
  });

  if (error) throw new Error(error.message);

  const result = data as Partial<VideoWatchAward> | null;
  if (!result || result.success !== true) {
    throw new Error('تعذّر احتساب وقت الفيديو. ستتم إعادة المحاولة تلقائياً.');
  }

  return {
    success: true,
    creditedSeconds: Math.max(0, Math.floor(result.creditedSeconds || 0)),
    xpAwarded: Math.max(0, Math.floor(result.xpAwarded || 0)),
    totalMinutes: Math.max(0, Math.floor(result.totalMinutes || 0)),
    totalSeconds: Math.max(0, Math.floor(result.totalSeconds || 0)),
    xp: result.xp ?? null,
    level: result.level ?? null,
    duplicate: result.duplicate === true,
  };
}

export async function fetchMyVideoWatch(limit = 80): Promise<VideoWatchSummary> {
  const { data, error } = await supabase.rpc('get_my_video_watch', {
    p_limit: Math.max(1, Math.min(limit, 200)),
  });

  if (error) throw new Error(error.message);

  const result = data as {
    totalMinutes?: number;
    totalSeconds?: number;
    history?: VideoWatchHistoryRow[];
  } | null;

  return {
    totalMinutes: Math.max(0, Math.floor(result?.totalMinutes || 0)),
    totalSeconds: Math.max(0, Math.floor(result?.totalSeconds || 0)),
    history: Array.isArray(result?.history) ? result.history : [],
  };
}
