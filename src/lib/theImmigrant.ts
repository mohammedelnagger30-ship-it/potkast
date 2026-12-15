import type { Host } from '@/types/podcast';

/**
 * The Immigrant / المهاجر — verified public presenter profile.
 *
 * Checked 2026-12-12:
 * - official YouTube channel: https://www.youtube.com/@helfeki76
 * - channel title: "The Immigrant المهاجر"
 * - channel description: an Egyptian–Arab creator who moved to Canada more
 *   than 17 years ago and discusses daily life, immigration, work and travel
 *   from personal experience.
 * - public links shown on the channel: Instagram @helfeki76, TikTok
 *   @helfeki.76, Facebook profile, an English sister channel (@LifeQuest-v8j)
 *   and a contact e-mail.
 * - the channel itself warns that any other page claiming to be his and
 *   asking for money is an impostor.
 *
 * No stable unsigned MP3/RSS feed was found for this catalogue. His
 * discussions therefore remain YouTube videos opened with YouTube's own
 * player (see theImmigrantVideos.ts). Nothing here invents audio episodes,
 * episode counts, or listening history.
 */

export const THE_IMMIGRANT_SLUG = 'the-immigrant';
export const THE_IMMIGRANT_HOST_ID = '6d2a6f84-8d4b-4a3d-9d3f-2c3a9c1b7e10';
export const THE_IMMIGRANT_PHOTO =
  'https://yt3.googleusercontent.com/Ure6SRXu6J9rAbn-gCSufN9sCt0VcN-RLaz8flt0B5U_4nI0loa-_gEoFincCmifOARpIMg=s900-c-k-c0x00ffffff-no-rj';
export const THE_IMMIGRANT_SOURCE_URL = 'https://www.youtube.com/@helfeki76';
export const THE_IMMIGRANT_ENGLISH_CHANNEL = 'https://www.youtube.com/@LifeQuest-v8j';

export const THE_IMMIGRANT_HOST: Host = {
  id: THE_IMMIGRANT_HOST_ID,
  name_ar: 'المهاجر',
  slug: THE_IMMIGRANT_SLUG,
  photo_url: THE_IMMIGRANT_PHOTO,
  cover_url: THE_IMMIGRANT_PHOTO,
  title_ar: '',
  specialty_ar: 'تطوير الذات والهجرة والعمل',
  bio_ar:
    'قناة "The Immigrant / المهاجر" يقدّمها مصري عربي هاجر إلى كندا قبل أكثر من 17 سنة، ويناقش فيها تحديات الحياة اليومية والهجرة والعمل والسفر وتطوير الذات من واقع تجربته وخبرته. محتواه منشور علناً على يوتيوب؛ ولا توجد ملفات صوت ثابتة منشورة باسم القناة يمكن تشغيلها هنا، لذلك لا تُضاف كحلقات صوت في صدى. تنبيه من القناة نفسها: أي جهة تدّعي أنها صفحته وتطلب مقابلًا ماديًا هي جهة محتالة.',
  country: 'كندا',
  category_id: null,
  is_verified: true,
  followers_count: 309000,
  followers_source_url: THE_IMMIGRANT_SOURCE_URL,
  followers_source_label: 'قناته الرسمية على يوتيوب',
  social_links: {
    youtube: THE_IMMIGRANT_SOURCE_URL,
    instagram: 'https://www.instagram.com/helfeki76/',
    tiktok: 'https://www.tiktok.com/@helfeki.76',
    facebook: 'https://www.facebook.com/profile.php?id=61595214854841',
  },
  created_at: '2026-12-12T00:00:00.000Z',
  category: {
    id: '',
    name_ar: 'الشخصية القوية',
    icon: 'Sparkles',
    color: '#C2410C',
    created_at: '2026-12-12T00:00:00.000Z',
  },
};

export const THE_IMMIGRANT_SOURCES = [
  { label: 'قناته الرسمية على يوتيوب', url: THE_IMMIGRANT_SOURCE_URL },
  { label: 'قناته الإنجليزية', url: THE_IMMIGRANT_ENGLISH_CHANNEL },
  { label: 'إنستغرام', url: 'https://www.instagram.com/helfeki76/' },
  { label: 'تيك توك', url: 'https://www.tiktok.com/@helfeki.76' },
  { label: 'فيسبوك', url: 'https://www.facebook.com/profile.php?id=61595214854841' },
];
