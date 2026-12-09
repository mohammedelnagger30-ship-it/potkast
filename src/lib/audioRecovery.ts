export const MAX_PLAYBACK_RETRIES = 2;
export const PLAYBACK_WAIT_TIMEOUT_MS = 8000;

export function nextPlaybackAttempt(attempt: number): number | null {
  const safeAttempt = Math.max(0, Math.floor(attempt));
  return safeAttempt < MAX_PLAYBACK_RETRIES ? safeAttempt + 1 : null;
}

export function isStalledPlayback(paused: boolean, readyState: number): boolean {
  return !paused && readyState < 3;
}

export function takePendingListenSeconds(
  pending: Map<string, number>,
  episodeId: string,
  maximum: number,
): number {
  const available = Math.max(0, Math.floor(pending.get(episodeId) || 0));
  const listened = Math.min(available, Math.max(0, Math.floor(maximum)));
  pending.set(episodeId, Math.max(0, available - listened));
  return listened;
}
