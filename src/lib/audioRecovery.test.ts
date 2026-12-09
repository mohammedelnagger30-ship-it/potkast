import { describe, expect, it } from 'vitest';
import {
  isStalledPlayback,
  nextPlaybackAttempt,
  takePendingListenSeconds,
} from './audioRecovery';

describe('audio recovery', () => {
  it('allows exactly two recovery retries', () => {
    expect(nextPlaybackAttempt(0)).toBe(1);
    expect(nextPlaybackAttempt(1)).toBe(2);
    expect(nextPlaybackAttempt(2)).toBeNull();
  });

  it('detects only genuinely stalled active playback', () => {
    expect(isStalledPlayback(false, 2)).toBe(true);
    expect(isStalledPlayback(false, 3)).toBe(false);
    expect(isStalledPlayback(true, 2)).toBe(false);
  });

  it('takes one capped listening batch without losing the remainder', () => {
    const pending = new Map([['episode-1', 37]]);
    expect(takePendingListenSeconds(pending, 'episode-1', 15)).toBe(15);
    expect(pending.get('episode-1')).toBe(22);
  });

  it('preserves exact small listening batches', () => {
    const pending = new Map([['episode-1', 4]]);
    expect(takePendingListenSeconds(pending, 'episode-1', 15)).toBe(4);
    expect(pending.get('episode-1')).toBe(0);
  });

  it('does not credit unknown episodes or negative batches', () => {
    const pending = new Map([['episode-1', -4]]);
    expect(takePendingListenSeconds(pending, 'missing', 15)).toBe(0);
    expect(takePendingListenSeconds(pending, 'episode-1', 15)).toBe(0);
  });
});
