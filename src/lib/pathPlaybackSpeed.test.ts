import { describe, expect, it } from 'vitest';
import { parsePathPlaybackSpeeds, playbackRateForPath } from './pathPlaybackSpeed';

describe('learning-path playback speeds', () => {
  it('keeps only valid supported rates from saved settings', () => {
    expect(parsePathPlaybackSpeeds({
      pathA: 1.5,
      pathB: 0.75,
      tooSlow: 0.25,
      tooFast: 2.5,
      invalid: '1.25',
    })).toEqual({ pathA: 1.5, pathB: 0.75 });
    expect(parsePathPlaybackSpeeds(null)).toEqual({});
  });

  it('uses the path preference or falls back to the regular playback speed', () => {
    const speeds = { pathA: 1.25 };
    expect(playbackRateForPath('pathA', speeds, 1)).toBe(1.25);
    expect(playbackRateForPath('pathB', speeds, 1.5)).toBe(1.5);
    expect(playbackRateForPath(null, speeds, 1)).toBe(1);
  });
});
