import { describe, expect, it } from 'vitest';
import { isInsecureAudioUrl, isPlayableAudioUrl, normalizeAudioUrl } from './audioUrl';

describe('audio URL normalisation', () => {
  it('upgrades plain http feeds to https', () => {
    expect(normalizeAudioUrl('http://app.mixfm-sa.com/a.mp3'))
      .toBe('https://app.mixfm-sa.com/a.mp3');
    expect(normalizeAudioUrl('  HTTP://dts.podtrac.com/redirect.mp3/x.mp3  '))
      .toBe('https://dts.podtrac.com/redirect.mp3/x.mp3');
  });

  it('leaves secure and local URLs untouched', () => {
    expect(normalizeAudioUrl('https://cdn.example.com/a.mp3')).toBe('https://cdn.example.com/a.mp3');
    expect(normalizeAudioUrl('blob:https://app/123')).toBe('blob:https://app/123');
    expect(normalizeAudioUrl('_capacitor_file_/a.mp3')).toBe('_capacitor_file_/a.mp3');
  });

  it('repairs double-escaped feed URLs', () => {
    expect(normalizeAudioUrl('https://cdn.example.com/a.mp3?x=1&amp;amp;y=2'))
      .toBe('https://cdn.example.com/a.mp3?x=1&y=2');
  });

  it('treats empty values as unplayable', () => {
    expect(normalizeAudioUrl(null)).toBe('');
    expect(normalizeAudioUrl('   ')).toBe('');
    expect(isPlayableAudioUrl('')).toBe(false);
    expect(isPlayableAudioUrl('https://cdn.example.com/a.mp3')).toBe(true);
    expect(isPlayableAudioUrl('/__offline_audio__/ep-1')).toBe(true);
  });

  it('reports the original scheme before normalisation', () => {
    expect(isInsecureAudioUrl('http://app.mixfm-sa.com/a.mp3')).toBe(true);
    expect(isInsecureAudioUrl('https://app.mixfm-sa.com/a.mp3')).toBe(false);
  });
});
