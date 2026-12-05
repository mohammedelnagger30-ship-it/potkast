import { supabase } from './supabase';

export type LeaderboardTimeframe = 'alltime' | 'weekly';

export interface LeaderboardEntry {
  user_id: string;
  name: string;
  avatar: string | null;
  total_xp: number;
  score: number;
  missions: number;
  streak: number;
  rank: number;
  is_me: boolean;
}

export interface LeaderboardPayload {
  timeframe: LeaderboardTimeframe;
  participants: number;
  entries: LeaderboardEntry[];
  me: LeaderboardEntry | null;
}

type CacheEntry = { at: number; payload: LeaderboardPayload };

const CACHE_TTL_MS = 60 * 1000;
const cache = new Map<LeaderboardTimeframe, CacheEntry>();

function normalise(raw: Record<string, unknown>): LeaderboardEntry {
  return {
    user_id: String(raw.user_id || ''),
    name: String(raw.name || 'مستخدم'),
    avatar: typeof raw.avatar === 'string' ? raw.avatar : null,
    total_xp: Number(raw.total_xp) || 0,
    score: Number(raw.score) || 0,
    missions: Number(raw.missions) || 0,
    streak: Number(raw.streak) || 0,
    rank: Number(raw.rank) || 0,
    is_me: raw.is_me === true,
  };
}

/**
 * The only public read path for the leaderboard. The SECURITY DEFINER RPC
 * applies opt-outs and cross-user ranking on the server; every client sees
 * the same truthful data instead of only its own RLS-visible rows.
 */
export async function loadLeaderboard(
  timeframe: LeaderboardTimeframe,
  force = false,
): Promise<LeaderboardPayload> {
  const cached = cache.get(timeframe);
  if (
    timeframe === 'alltime'
    && !force
    && cached
    && Date.now() - cached.at < CACHE_TTL_MS
  ) {
    return cached.payload;
  }

  const { data, error } = await supabase.rpc('get_leaderboard', { p_timeframe: timeframe });
  if (error) throw error;

  const raw = (data || {}) as Record<string, unknown>;
  const payload: LeaderboardPayload = {
    timeframe: raw.timeframe === 'weekly' ? 'weekly' : 'alltime',
    participants: Number(raw.participants) || 0,
    entries: Array.isArray(raw.entries)
      ? raw.entries.map((entry) => normalise(entry as Record<string, unknown>))
      : [],
    me: raw.me ? normalise(raw.me as Record<string, unknown>) : null,
  };

  if (timeframe === 'alltime') cache.set(timeframe, { at: Date.now(), payload });
  return payload;
}
