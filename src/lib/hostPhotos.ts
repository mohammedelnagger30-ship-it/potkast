// Verified portraits that must win over stale artwork imported from RSS feeds.
const HOST_PHOTO_OVERRIDES: Record<string, string> = {
  'ahmed-arabi':
    'https://yt3.googleusercontent.com/SAVvJuj7rz5FrJlmZHW-gnvIEo6ro-SiORRuxbFZ0Mw69lVfIS2Yk0CigCN3MpM3_QeNCdWxvw=s900-c-k-c0x00ffffff-no-rj',
  'basel-mounes': '/images/basel-mounes-portrait.jpg',
  'ahmed-al-shugairi':
    'https://yt3.googleusercontent.com/ytc/AIdro_kizEtrmG3JBhwW6EfVT1DDi0sXeQJXfZcZwFbnums=s900-c-k-c0x00ffffff-no-rj',
  'yasser-hizimi':
    'https://yt3.googleusercontent.com/qPXN-OQeENayWpTiskLGHb6uZiF0U23LW1jKstB-oROnQezMswwfASeb4j9JEMj0dasflXIO=s900-c-k-c0x00ffffff-no-rj',
  'bader-saleh':
    'https://yt3.googleusercontent.com/6lGycRGPm62lyoMw33HX8tsO2EQFN72yy89PCmYSuagCRY_BzNTopxgjUgaDBvEhlnZG-mIk=s900-c-k-c0x00ffffff-no-rj',
  'mashhoor-aldubayan':
    'https://yt3.googleusercontent.com/1zfOKuQuzQQ24B5qNfcIE3fLlzqETyTRKCccn8dTghPxWZkEFX1sY0iNZAv-rAOgi2jtna2m=s900-c-k-c0x00ffffff-no-rj',
  'khaled-almuneef':
    'https://yt3.googleusercontent.com/vcGIgDNYAsVGHZHl7sT4lqxv7drtG06xIvTdpZXAkIZbjfCwpng9Yd868P2RqBFqoGvuGHBW5g=s900-c-k-c0x00ffffff-no-rj',
  'saja-aljulaud':
    'https://yt3.googleusercontent.com/-YrMDErnvI8v3sbcxybrGeXGDgG9gek4J4ox4jnHPvW9JPVwLG20TJxA_jTwbkEDoZWrK37UJA=s900-c-k-c0x00ffffff-no-rj',
  'ahmed-abdelmoneim':
    'https://raw.githubusercontent.com/dev-fos/islampodcast/main/%D8%A3%D8%AD%D9%85%D8%AF-%D8%B9%D8%A8%D8%AF%D8%A7%D9%84%D9%85%D9%86%D8%B9%D9%85/a-abdelmonem.jpg',
  // unavatar.io intermittently 404s for X avatars (and wsrv.nl caches the
  // failure), so the verified portrait is bundled with the app instead.
  'mohamed-saadani': '/images/mohamed-saadani-portrait.jpg',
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
