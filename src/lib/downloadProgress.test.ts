import { describe, expect, it } from 'vitest';
import {
  calculateDownloadProgress,
  clampDownloadProgress,
  formatDownloadBytes,
} from './downloadProgress';

describe('download progress', () => {
  it('calculates the real downloaded percentage', () => {
    expect(calculateDownloadProgress(25, 100, 0)).toBe(0.25);
  });

  it('never moves backward when stale bytes are reported', () => {
    expect(calculateDownloadProgress(20, 100, 0.35)).toBe(0.35);
  });

  it('clamps invalid and out-of-range values', () => {
    expect(clampDownloadProgress(-1)).toBe(0);
    expect(clampDownloadProgress(1.5)).toBe(1);
    expect(clampDownloadProgress(Number.NaN)).toBe(0);
  });

  it('keeps unknown totals undecorated', () => {
    expect(calculateDownloadProgress(20, 0, 0.08)).toBe(0.08);
  });

  it('formats Arabic download sizes', () => {
    expect(formatDownloadBytes(512)).toBe('512 بايت');
    expect(formatDownloadBytes(1024)).toBe('1 ك.ب');
    expect(formatDownloadBytes(1024 * 1024)).toBe('1 م.ب');
  });
});
