import { AHMED_ARABI_PHOTO } from './ahmedArabi';
import { BASEL_MOUNES_PHOTO } from './baselMounes';
import { EBRAHIM_HEGAZY_PHOTO } from './ebrahimHegazy';
import { HESHAM_ESMAT_PHOTO } from './heshamEsmat';

// Verified portraits that must win over stale artwork imported from RSS feeds.
const HOST_PHOTO_OVERRIDES: Record<string, string> = {
  // د. أحمد عبد المنعم — official public profile (@A_Abdelmonem82), which links
  // to إنه القرآن. The old SoundCloud avatar is no longer representative.
  'ahmed-abdelmoneim': 'https://unavatar.io/x/A_Abdelmonem82',
  // د. أحمد العربي — portrait from his only official channel (t.me/Ahmed_Elaraby).
  'ahmed-arabi': AHMED_ARABI_PHOTO,
  // م. باسل مؤنس — portrait from his own channel (t.me/ttbasil).
  'basel-mounes': BASEL_MOUNES_PHOTO,
  // إبراهيم حجازي (Zigoo0) — avatar from his public YouTube channel.
  'ibrahim-hegazy': EBRAHIM_HEGAZY_PHOTO,
  // د. هشام عصمت — avatar from his public YouTube channel @DrHeshamEsmat.
  'hesham-esmat': HESHAM_ESMAT_PHOTO,
};

const HOST_PHOTO_FALLBACKS: Record<string, string> = {
  // Wikimedia Commons / Wikidata: Ahmad Al-Shugairi (أحمد الشقيري).
  // The imported RSS feeds have no artwork, so keep a known good portrait
  // available even before the database migration is run.
  'ahmed-al-shugairi': 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/15/Ahmad_Al-Shukairy_2010.jpg/500px-Ahmad_Al-Shugairi_2010.jpg',
  'ahmad-al-shugairi': 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/15/Ahmad_Al-Shugairy_2010.jpg/500px-Ahmad_Al-Shugairi_2010.jpg',
};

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
