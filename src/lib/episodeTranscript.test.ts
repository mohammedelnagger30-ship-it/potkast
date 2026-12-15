import { describe, expect, it } from 'vitest';
import { normalizeTranscriptSearch, parseEpisodeTranscript } from './episodeTranscript';

describe('episode transcript parsing', () => {
  it('parses timed WebVTT cues and keeps millisecond precision', () => {
    const segments = parseEpisodeTranscript(
      'WEBVTT\n\n00:00:02.250 --> 00:00:04.500\n<c.voice>أهلاً&nbsp;بكم</c>\n\n00:04.500 --> 00:07.000\nنبدأ الآن',
    );

    expect(segments).toEqual([
      { start_ms: 2250, end_ms: 4500, content: 'أهلاً بكم' },
      { start_ms: 4500, end_ms: 7000, content: 'نبدأ الآن' },
    ]);
  });

  it('parses SubRip cues, sorts them, and rejects invalid timing or empty files', () => {
    const segments = parseEpisodeTranscript(
      '2\n00:00:04,000 --> 00:00:05,000\nالثاني\n\n1\n00:00:01,000 --> 00:00:02,000\nالأول',
    );
    expect(segments.map((segment) => segment.start_ms)).toEqual([1000, 4000]);
    expect(() => parseEpisodeTranscript('00:00:03 --> 00:00:02\nغير صالح')).toThrow(/توقيت/);
    expect(() => parseEpisodeTranscript('لا يوجد تفريغ')).toThrow(/لم يتم العثور/);
  });

  it('normalizes Arabic text for diacritic-insensitive search', () => {
    expect(normalizeTranscriptSearch('إِعْلَام  وَتَطْوِير')).toBe('اعلام وتطوير');
  });
});
