import type { Host } from '@/types/podcast';

/**
 * Follower numbers are shown only when they come from a named public page.
 *
 * Rules followed here:
 *  - one platform per person, never a sum of X + Instagram + YouTube (that
 *    double-counts the same human and inflates the number);
 *  - invented seed counts and `.example.com` links are not sources;
 *  - a presenter with no documented source has no number, not a fake zero.
 *
 * The database stores the same provenance in `followers_source_url`,
 * `followers_source_label` and `followers_verified_at` for non-curated rows.
 */
export interface VerifiedFollowers {
  count: number;
  sourceUrl: string;
  sourceLabel: string;
  note?: string;
}

export const VERIFIED_FOLLOWERS: Readonly<Record<string, VerifiedFollowers>> = {
  'ahmed-al-shugairi': {
    count: 20711341,
    sourceUrl: 'https://www.facebook.com/AhmadAlShugairi/',
    sourceLabel: 'صفحته الرسمية على فيسبوك',
  },
  'yasser-hizimi': {
    count: 5000000,
    sourceUrl: 'https://www.instagram.com/ybh.100/',
    sourceLabel: 'حسابه الرسمي على إنستغرام',
  },
  'bader-saleh': {
    count: 2600000,
    sourceUrl: 'https://www.youtube.com/@badersshow',
    sourceLabel: 'قناته الرسمية على يوتيوب',
    note: 'أكبر منصاته؛ لا تُجمع المنصات لتجنّب عدّ الشخص نفسه أكثر من مرة.',
  },
  'mashhoor-aldubayan': {
    count: 1900000,
    sourceUrl: 'https://x.com/dubayan',
    sourceLabel: 'حسابه الرسمي على إكس',
  },
  'khaled-almuneef': {
    count: 71300,
    sourceUrl: 'https://www.instagram.com/khalids225/',
    sourceLabel: 'حسابه الرسمي على إنستغرام',
  },
  'saja-aljulaud': {
    count: 5000,
    sourceUrl: 'https://x.com/SajaAljulaud',
    sourceLabel: 'حسابها الرسمي على إكس',
  },
  'ahmed-arabi': {
    count: 179000,
    sourceUrl: 'https://t.me/Ahmed_Elaraby',
    sourceLabel: 'قناته الرسمية على تليجرام',
  },
  'basel-mounes': {
    count: 39280,
    sourceUrl: 'https://t.me/ttbasil',
    sourceLabel: 'قناته الرسمية على تليجرام',
  },
  'ibrahim-hegazy': {
    count: 34800,
    sourceUrl: 'https://www.youtube.com/@Zigoo0',
    sourceLabel: 'قناته الرسمية على يوتيوب',
  },
  'hesham-esmat': {
    count: 38600,
    sourceUrl: 'https://www.youtube.com/@DrHeshamEsmat',
    sourceLabel: 'قناته الرسمية على يوتيوب',
  },
  'the-immigrant': {
    count: 309000,
    sourceUrl: 'https://www.youtube.com/@helfeki76',
    sourceLabel: 'قناته الرسمية على يوتيوب',
  },
  'abdulhamid-almuhajir': {
    count: 94800,
    sourceUrl: 'https://www.youtube.com/@Al-muhajir',
    sourceLabel: 'قناته الرسمية على يوتيوب',
  },
};

type FollowerHost = Pick<
  Host,
  'slug' | 'followers_count' | 'followers_source_url' | 'followers_source_label'
>;

export function verifiedFollowersFor(host: FollowerHost): VerifiedFollowers | null {
  const curated = VERIFIED_FOLLOWERS[host.slug];
  if (curated) return curated;

  const count = Number(host.followers_count) || 0;
  const sourceUrl = host.followers_source_url;
  if (count <= 0 || !sourceUrl || /\.example\.com/i.test(sourceUrl)) return null;

  return {
    count,
    sourceUrl,
    sourceLabel: host.followers_source_label || new URL(sourceUrl).hostname.replace(/^www\./, ''),
  };
}
