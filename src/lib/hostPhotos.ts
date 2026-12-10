// Verified portraits that must win over stale artwork imported from RSS feeds.
const HOST_PHOTO_OVERRIDES: Record<string, string> = {
  // Keep this map empty until each portrait has an explicit licensing source.
};

const HOST_PHOTO_FALLBACKS: Record<string, string> = {};

/** Verified override first, database photo second, then a known fallback. */
export function hostPhotoUrl(host?: { slug?: string | null; photo_url?: string | null } | null): string {
  if (host?.slug && HOST_PHOTO_OVERRIDES[host.slug]) return HOST_PHOTO_OVERRIDES[host.slug];
  if (host?.photo_url) return host.photo_url;
  return (host?.slug && HOST_PHOTO_FALLBACKS[host.slug]) || '';
}

// Hero artwork imported from RSS feeds can rot (e.g. Simplecast starts
// returning 403). These are verified images for the same programme.
const HOST_COVER_OVERRIDES: Record<string, string> = {
  // «في الحضارة» — official Al Araby programme artwork featuring محمد السعدني.
  'mohamed-saadani': 'https://i.ytimg.com/vi/namSSqEcrGQ/maxresdefault.jpg',
};

export function hostCoverUrl(
  host?: { slug?: string | null; cover_url?: string | null; photo_url?: string | null } | null
): string {
  if (host?.slug && HOST_COVER_OVERRIDES[host.slug]) return HOST_COVER_OVERRIDES[host.slug];
  const cover = host?.cover_url || '';
  if (!cover || /picsum\.photos/i.test(cover)) return hostPhotoUrl(host);
  return cover;
}
