import { supabase } from '@/lib/supabase';

/**
 * XP is never awarded by the browser. Trusted database actions derive the
 * amount from the mission/step/wheel row and call award_xp_trusted() atomically.
 * This export remains only so older callers fail loudly instead of silently
 * opening a self-award path.
 */
export async function awardXp(): Promise<never> {
  throw new Error('لا يمكن منح النقاط من المتصفح — استخدم إجراءً موثوقاً من الخادم.');
}

export async function ensureUserStats(userId: string) {
  const { data, error } = await supabase
    .from('user_stats')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw new Error(error.message);
  return data;
}

/**
 * The completion stats (streak, mission count, category XP) are applied inside
 * the same SECURITY DEFINER RPC that approves a mission. Keeping this as a
 * read-only helper prevents a client from writing a forged streak.
 */
export async function getMyStats(userId: string) {
  const { data, error } = await supabase
    .from('user_stats')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw new Error(error.message);
  return data;
}

/**
 * Listening credit is server-authoritative: the browser reports measured
 * playback seconds and a stable event key; PostgreSQL validates elapsed time,
 * rate-limits the delta and updates history, ledger and counters atomically.
 *
 * There is deliberately no fallback write path. If the RPC fails, seconds stay
 * pending in the player and are retried; a failure never becomes "0 credited".
 */
export async function recordListeningProgress(
  userId: string,
  episodeId: string,
  positionSeconds: number,
  listenedSeconds: number,
  completed: boolean,
  eventKey?: string | null
): Promise<{ success: boolean; creditedSeconds: number; alreadyCreditedSeconds?: number; duplicate?: boolean }> {
  const position = Math.max(0, Math.floor(positionSeconds || 0));
  const seconds = Math.max(0, Math.floor(listenedSeconds || 0));

  const { data, error } = await supabase.rpc('record_listening_progress', {
    p_episode_id: episodeId,
    p_position_seconds: position,
    p_listened_seconds: seconds,
    p_completed: completed,
    p_event_key: eventKey || null,
  });

  if (error) throw new Error(error.message);
  const result = data as {
    success?: boolean;
    creditedSeconds?: number;
    alreadyCreditedSeconds?: number;
    reason?: string;
    duplicate?: boolean;
  } | null;
  if (!result || result.success !== true) {
    throw new Error(result?.reason || 'تعذّر تسجيل وقت الاستماع. ستتم إعادة المحاولة تلقائياً.');
  }

  return {
    success: true,
    creditedSeconds: Math.max(0, Math.floor(result.creditedSeconds || 0)),
    alreadyCreditedSeconds: Math.max(0, Math.floor(result.alreadyCreditedSeconds || 0)),
    duplicate: result.duplicate === true,
  };
}
