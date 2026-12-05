import type { Podcast } from '@/types/podcast';

/**
 * Real podcast artwork only.
 *
 * Some imported feeds stored the presenter's portrait as the cover of every
 * series, and their episodes have no image_url. For those few shows we use the
 * artwork of the matching YouTube playlist/episode — an actual image, not a
 * generated label. Where an episode image exists, it wins first.
 */

const COVER_OVERRIDES: Record<string, string> = {
  // Dirham | درهم — official programme cover for Ahmed bin Moussa.
  '95dc4ac8-8d09-463a-821a-5d1e9c060f4c': 'https://files.cohostpodcasting.com/quill-file-prod/cc50e981-a2fc-4193-ba07-1ffa9b51df9c/shows/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/cover-art/original_469838b7b6597410ff03fb18d99251a2.jpg',
  // Ahmad bin Moussa (shown in the UI as "أحمد بن موسى | مال وفكر") — use real programme art until a dedicated cover is found.
  '6c1dd4d4-fcbc-4cfa-8b34-e9d670e16ecc': 'https://files.cohostpodcasting.com/quill-file-prod/cc50e981-a2fc-4193-ba07-1ffa9b51df9c/shows/cc54c6b4-e66a-4d83-92fb-68630a8ea7c6/cover-art/original_469838b7b6597410ff03fb18d99251a2.jpg',
  // Highest-resolution artwork available for each playlist/episode. The client
  // proxy crops these to the same square shape as every other podcast cover.
  // د. أحمد عبد المنعم — playlists linked from the imported RSS feeds.
  '0fec59ca-1f6e-52a8-af96-bab6c7c57bce': 'https://i.ytimg.com/vi/PCvkBlD_wvs/maxresdefault.jpg', // تربويات
  'b22031ab-10ac-5f81-9f92-ff1f8cd0035f': 'https://i.ytimg.com/vi/FD2pnGsMEcY/maxresdefault.jpg', // عن القرآن
  '07d7b7ba-b3a0-5d81-b4db-7ea06b6352ad': 'https://i.ytimg.com/vi/U_BAOVorAnQ/maxresdefault.jpg', // هدى للناس

  // عبد الرحمن منصور — matching series/episode artwork.
  '6d2b4b52-fa59-5699-bc59-2e16a7fd08a0': 'https://i.ytimg.com/vi/TyaO8XGQp5g/sddefault.jpg', // الناس والسحر
  'c1dcf32b-2e15-5713-926d-cb0fb7e9a09e': 'https://i.ytimg.com/vi/7jTyTU04R5o/mqdefault.jpg', // للبيوت أسرار
  '053d2ac3-bb78-5607-afde-e4342aca6cc4': 'https://i.ytimg.com/vi/uyKVwqs3iIY/maxresdefault.jpg', // قصة التأهيل
  '87bc3a87-dbaa-5311-ac97-ba2f0c9f6b23': 'https://i.ytimg.com/vi/RkHvi2E8NnE/sddefault.jpg', // أضلني صاحبي
  '97e440b7-bef7-597c-a67c-40dbfa6ef98a': 'https://i.ytimg.com/vi/BE5-FL-t1R8/maxresdefault.jpg', // محاضرات متنوعة

  // محمد السعدني — the feed's Simplecast artwork now returns 403, so use the
  // official artwork of «في الحضارة» (Al Araby programme promo) instead.
  '5be81f1d-dced-4872-95c6-b5fe349cdfbd': 'https://i.ytimg.com/vi/namSSqEcrGQ/maxresdefault.jpg', // في الحضارة
};

import { hostPhotoUrl } from '@/lib/hostPhotos';

/**
 * Cover of the first episode when available, then verified series artwork,
 * then the feed's own cover. Never returns generated/placeholder SVGs.
 */
export function podcastCoverUrl(
  podcast: Pick<Podcast, 'id' | 'title' | 'cover_url'> & { host?: Podcast['host'] },
  episodeCover?: string | null
): string {
  const cover = (podcast.cover_url || '').trim();
  const realEpisodeCover = (episodeCover || '').trim();

  if (realEpisodeCover && !/picsum\.photos|images\.unsplash\.com|placeholder|dummyimage/i.test(realEpisodeCover)) {
    return realEpisodeCover;
  }

  const override = COVER_OVERRIDES[podcast.id];
  if (override) return override;

  // Old seed rows still carrying a generated placeholder image are treated as
  // artwork-less; callers should fall back to host photo/placeholder UI.
  if (
    !cover ||
    /picsum\.photos/i.test(cover) ||
    /images\.unsplash\.com/i.test(cover) ||
    /placeholder/i.test(cover) ||
    /dummyimage/i.test(cover) ||
    /\/podcast-artwork\/.*\.svg$/i.test(cover)
  ) {
    const hostPhoto = hostPhotoUrl(podcast.host);
    return hostPhoto || '';
  }

  return cover;
}
