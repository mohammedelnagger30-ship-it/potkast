/**
 * Shared image-URL health rules.
 *
 * The catalog mixes real feed artwork with synthetic rows from older seed
 * migrations. Those seeds point at random stock photos (picsum, unsplash
 * stand-ins) which show a stranger's face on a host profile. These rules are
 * the single source of truth for "is this a usable image reference?" and are
 * exercised by both the unit tests and `scripts/check-images.mjs`.
 */

const PLACEHOLDER_DOMAINS = new Set([
  'picsum.photos',
  'fastly.picsum.photos',
  'placehold.co',
  'placehold.it',
  'placeholder.com',
  'via.placeholder.com',
  'dummyimage.com',
  'dummyimage.com',
  'lorempixel.com',
  'fakeimg.pl',
]);

const LOCAL_IMAGE_PATH = /^\/[\w\-./%]+\.(?:svg|png|jpe?g|webp|avif)$/i;

/**
 * Return null when the value is a usable image reference, otherwise a short
 * machine-readable problem code.
 */
export function imageUrlProblem(value) {
  const url = typeof value === 'string' ? value.trim() : '';
  if (!url) return 'empty';
  if (/^(?:data|blob):/i.test(url)) return 'inline-data';

  // Images shipped with the app are served from the bundle root.
  if (url.startsWith('/') && !url.startsWith('//')) {
    return LOCAL_IMAGE_PATH.test(url) ? null : 'invalid-local-path';
  }

  let parsed;
  try {
    parsed = new URL(url);
  } catch {
    return 'not-a-url';
  }

  if (parsed.protocol === 'http:') return 'insecure-http';
  if (parsed.protocol !== 'https:') return `unsupported-protocol:${parsed.protocol.replace(':', '')}`;
  if (!parsed.hostname.includes('.')) return 'invalid-host';
  if (/&(?:amp|quot|#39|lt|gt);/i.test(url)) return 'unencoded-entity';
  if (PLACEHOLDER_DOMAINS.has(parsed.hostname.toLowerCase())) return 'placeholder';
  if (/picsum\.photos/i.test(parsed.hostname)) return 'placeholder';

  return null;
}

/** True when the reference needs no network check (bundled asset). */
export function isLocalImage(value) {
  const url = typeof value === 'string' ? value.trim() : '';
  return url.startsWith('/') && !url.startsWith('//') && LOCAL_IMAGE_PATH.test(url);
}

/** Insecure http artwork would be blocked by the app's network policy. */
export function toSecureImageUrl(value) {
  const url = typeof value === 'string' ? value.trim() : '';
  return url.replace(/^http:\/\//i, 'https://');
}

/** Feed XML occasionally leaks HTML entities into the href attribute. */
export function decodeImageEntities(value) {
  const url = typeof value === 'string' ? value.trim() : '';
  return url
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/g, "'")
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>');
}
