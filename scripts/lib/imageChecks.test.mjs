import { describe, expect, it } from 'vitest';
import { imageUrlProblem, isLocalImage, toSecureImageUrl } from './imageChecks.mjs';

describe('imageUrlProblem', () => {
  it('accepts real feed artwork and bundled assets', () => {
    expect(imageUrlProblem('https://media.rss.com/show/cover.jpg')).toBeNull();
    expect(imageUrlProblem('https://upload.wikimedia.org/wikipedia/commons/a/b/file.jpg')).toBeNull();
    expect(imageUrlProblem('/images/hosts/abc.svg')).toBeNull();
  });

  it('rejects missing references', () => {
    expect(imageUrlProblem(null)).toBe('empty');
    expect(imageUrlProblem('')).toBe('empty');
    expect(imageUrlProblem('   ')).toBe('empty');
  });

  it('rejects placeholder generators', () => {
    expect(imageUrlProblem('https://picsum.photos/seed/foo/400/400')).toBe('placeholder');
    expect(imageUrlProblem('https://fastly.picsum.photos/id/1/400')).toBe('placeholder');
    expect(imageUrlProblem('https://via.placeholder.com/400')).toBe('placeholder');
    expect(imageUrlProblem('https://dummyimage.com/400x400')).toBe('placeholder');
  });

  it('rejects insecure and non-http references', () => {
    expect(imageUrlProblem('http://example.com/cover.jpg')).toBe('insecure-http');
    expect(imageUrlProblem('data:image/png;base64,AAAA')).toBe('inline-data');
    expect(imageUrlProblem('ftp://example.com/cover.jpg')).toBe('unsupported-protocol:ftp');
  });

  it('rejects malformed and hostless values', () => {
    expect(imageUrlProblem('not a url')).toBe('not-a-url');
    expect(imageUrlProblem('https://localhost/cover.jpg')).toBe('invalid-host');
    expect(imageUrlProblem('/cover')).toBe('invalid-local-path');
    expect(imageUrlProblem('https://cdn.example.com/a.jpg?x=1&amp;y=2')).toBe('unencoded-entity');
  });
});

describe('isLocalImage', () => {
  it('separates bundled assets from remote URLs', () => {
    expect(isLocalImage('/images/hosts/1.svg')).toBe(true);
    expect(isLocalImage('https://example.com/1.jpg')).toBe(false);
    expect(isLocalImage('')).toBe(false);
  });
});

describe('toSecureImageUrl', () => {
  it('upgrades http and leaves everything else alone', () => {
    expect(toSecureImageUrl('http://cdn.example.com/a.jpg')).toBe('https://cdn.example.com/a.jpg');
    expect(toSecureImageUrl('https://cdn.example.com/a.jpg')).toBe('https://cdn.example.com/a.jpg');
    expect(toSecureImageUrl('')).toBe('');
  });
});
