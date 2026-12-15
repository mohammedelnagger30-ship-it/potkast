import { describe, expect, it } from 'vitest';
import {
  buildEpisodeShareUrl,
  buildTimestampedSnippet,
  sortBookmarksByTime,
} from './playerMoments';

describe('playerMoments', () => {
  it('builds a formatted timestamped snippet with episode, time, note, and url', () => {
    const snippet = buildTimestampedSnippet({
      episodeTitle: 'فن الإصغاء',
      podcastTitle: 'بودكاست وعي',
      hostName: 'أحمد العربي',
      timestampSeconds: 185,
      note: 'الإنصات يبدأ بترك مقاطعة المتحدث.',
      shareUrl: 'https://potkast-iota.vercel.app/podcasts/pod-1',
    });

    expect(snippet).toContain('فن الإصغاء');
    expect(snippet).toContain('بودكاست وعي');
    expect(snippet).toContain('أحمد العربي');
    expect(snippet).toContain('3:05');
    expect(snippet).toContain('الإنصات يبدأ بترك مقاطعة المتحدث.');
    expect(snippet).toContain('https://potkast-iota.vercel.app/podcasts/pod-1');
  });

  it('omits empty note and host gracefully and clamps negative timestamps', () => {
    const snippet = buildTimestampedSnippet({
      episodeTitle: 'حلقة سريعة',
      timestampSeconds: -10,
      note: '   ',
    });

    expect(snippet).toContain('0:00');
    expect(snippet).not.toContain('💡');
    expect(snippet).not.toContain('🗣️');
  });

  it('builds encoded podcast share URLs', () => {
    expect(buildEpisodeShareUrl('pod-1', 'https://example.com')).toBe(
      'https://example.com/podcasts/pod-1',
    );
    expect(buildEpisodeShareUrl(null, 'https://example.com')).toBeNull();
  });

  it('sorts bookmarks chronologically by timestamp_seconds', () => {
    const sorted = sortBookmarksByTime([
      { id: '2', timestamp_seconds: 240, created_at: '2026-12-10T10:00:00Z' },
      { id: '1', timestamp_seconds: 45, created_at: '2026-12-10T10:05:00Z' },
      { id: '3', timestamp_seconds: 45, created_at: '2026-12-10T09:00:00Z' },
    ]);

    expect(sorted.map((b) => b.id)).toEqual(['3', '1', '2']);
  });
});
