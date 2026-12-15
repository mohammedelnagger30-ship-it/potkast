import type { Host } from '@/types/podcast';

/**
 * العلامة الفقيه الشيخ عبدالحميد المهاجر — verified public presenter profile.
 *
 * Checked 2026-12-12:
 * - official YouTube channel: https://www.youtube.com/@Al-muhajir
 * - official website: https://al-muhajir.com
 * - channel description states: a Husseini preacher from Karbala; lectures
 *   and lessons in fiqh, language, tafsir and adab; works on the biography of
 *   Ahl al-Bayt; an archive of majalis/lectures covering 13 hijri years
 *   (1404–1437 AH).
 * - channel links also list Facebook (sheikhalmuhajir) and Twitter
 *   (almuhajir). The older iTunes podcast link shown there no longer resolves,
 *   and no live unsigned MP3/RSS feed was found.
 *
 * His lectures therefore remain YouTube videos opened with YouTube's own
 * player (see abdulhamidAlmuhajirVideos.ts). Nothing here invents audio
 * episodes, episode counts, or listening history.
 */

export const ABDULHAMID_ALMUHAJIR_SLUG = 'abdulhamid-almuhajir';
export const ABDULHAMID_ALMUHAJIR_HOST_ID = 'd0b8d9f5-3f7e-4f1a-8a6a-1f2e4d8c9b21';
export const ABDULHAMID_ALMUHAJIR_PHOTO =
  'https://yt3.googleusercontent.com/9Mliu4nbcsuhJAOCnuzOaJEn439d2gBIitakb_yf1N_icS8AEQAhyarEYYrx1ktpsF5TrS1SWm4=s900-c-k-c0x00ffffff-no-rj';
export const ABDULHAMID_ALMUHAJIR_SOURCE_URL = 'https://www.youtube.com/@Al-muhajir';
export const ABDULHAMID_ALMUHAJIR_WEBSITE = 'https://al-muhajir.com';

export const ABDULHAMID_ALMUHAJIR_HOST: Host = {
  id: ABDULHAMID_ALMUHAJIR_HOST_ID,
  name_ar: 'عبدالحميد المهاجر',
  slug: ABDULHAMID_ALMUHAJIR_SLUG,
  photo_url: ABDULHAMID_ALMUHAJIR_PHOTO,
  cover_url: ABDULHAMID_ALMUHAJIR_PHOTO,
  title_ar: 'الشيخ',
  specialty_ar: 'فقه ومحاضرات حسينية وسيرة أهل البيت',
  bio_ar:
    'العلامة الفقيه الشيخ عبدالحميد المهاجر، خطيب حسيني من كربلاء المقدسة. يقدّم محاضرات ودروساً في الفقه واللغة والتفسير والآداب، ومؤلفات في سيرة أهل البيت عليهم السلام، مع أرشيف مجالس ومحاضرات يمتد من 1404 إلى 1437 هـ. محتواه المرئي منشور علناً على قناته الرسمية وموقعه؛ ولا توجد ملفات صوت ثابتة منشورة يمكن تشغيلها هنا، لذلك لا تُضاف كحلقات صوت في صدى.',
  country: 'العراق',
  category_id: null,
  is_verified: true,
  followers_count: 94800,
  followers_source_url: ABDULHAMID_ALMUHAJIR_SOURCE_URL,
  followers_source_label: 'قناته الرسمية على يوتيوب',
  social_links: {
    youtube: ABDULHAMID_ALMUHAJIR_SOURCE_URL,
    website: ABDULHAMID_ALMUHAJIR_WEBSITE,
    facebook: 'https://www.facebook.com/sheikhalmuhajir',
    twitter: 'https://twitter.com/almuhajir',
  },
  created_at: '2026-12-12T00:00:00.000Z',
  category: {
    id: '',
    name_ar: 'روحاني / ديني',
    icon: 'Heart',
    color: '#0F766E',
    created_at: '2026-12-12T00:00:00.000Z',
  },
};

export const ABDULHAMID_ALMUHAJIR_SOURCES = [
  { label: 'قناته الرسمية على يوتيوب', url: ABDULHAMID_ALMUHAJIR_SOURCE_URL },
  { label: 'الموقع الرسمي', url: ABDULHAMID_ALMUHAJIR_WEBSITE },
  { label: 'فيسبوك', url: 'https://www.facebook.com/sheikhalmuhajir' },
  { label: 'تويتر', url: 'https://twitter.com/almuhajir' },
];
