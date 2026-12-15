import type { Host } from '@/types/podcast';

export interface HostSharedAudio {
  /** Podcasts owned by another host/network that this presenter hosts or co-hosts. */
  sharedPodcastIds: string[];
  /** Verified guest or solo episodes in other Sada podcasts. */
  extraEpisodeIds: string[];
}

export const HOST_SHARED_AUDIO: Record<string, HostSharedAudio> = {
  'mashhoor-aldubayan': {
    // سوالف بزنس مع مشهور الدبيان (ثمانية | Thmanyah)
    sharedPodcastIds: ['7f5dd1e5-d151-4e99-b92a-da2b1e1ddf97'],
    extraEpisodeIds: [
      'd7db2bdb-7cca-4e0f-ad6b-08f89ab469fd', // #54 علاقتي مع ضيوف سوالف بزنس مستمرة - مشهور الدبيان
      '6a459530-1262-48ea-b1c1-88c933ce1350', // 61: الذكاء الاصطناعي من مسلمات العصر مع مشهور الدبيان
      'f4ede0bb-7bbc-4fe5-a7aa-acd107f78f49', // 319: حلقة خاصة: الكواليس خلف برامج ثمانية الحوارية
    ],
  },
  'saja-aljulaud': {
    // كلام سايبر (سجى الجلعود ونوره المبيريك)
    sharedPodcastIds: ['a7bde85b-e06b-42b7-9c27-5b849d07b2ff'],
    extraEpisodeIds: [],
  },
  'bader-saleh': {
    sharedPodcastIds: [],
    extraEpisodeIds: [
      'b1418288-fd78-46e1-ab15-430a6ac0183c', // كواليس الكوميديا وصناعة النكتة (بترولي)
    ],
  },
  'khaled-almuneef': {
    sharedPodcastIds: [],
    extraEpisodeIds: [
      '1a24a2c2-4fcd-4d32-b02b-a8179cc891a3', // لا تنساق وراء الآخرين (بترولي)
      '384a5880-3c2d-4233-a6b6-0ca6d175000a', // ملخص كتاب كبر دماغك | خالد بن صالح المنيف (مُلخص كتاب)
    ],
  },
  'ahmed-al-shugairi': {
    sharedPodcastIds: [],
    extraEpisodeIds: [
      '1ec7ecd2-8ebc-4824-a92e-feb9403023ec', // ملخص كتاب أربعون | أحمد الشقيري
      'ea97578a-b847-4f2b-abc8-e7b57aeb89d7', // ملخص كتاب لو كان بيننا الحبيب | أحمد الشقيري
      '66175e83-d25e-4944-88e5-d69f68fb5062', // كتاب لو كان بيننا الحبيب | أحمد الشقيري (ملخص)
    ],
  },
};

export function hostSharedAudioFor(slug?: string | null): HostSharedAudio | undefined {
  return slug ? HOST_SHARED_AUDIO[slug] : undefined;
}

/**
 * Fallback metadata for hosts whose audio shows live under a network/co-hosted
 * podcast row so they still appear cleanly in /hosts before/with host_catalog().
 */
export const MASHOOR_ALDUBAYAN_FALLBACK_HOST: Host = {
  id: '21e806fe-dd78-497a-9ef5-b1c8e8ba844f',
  name_ar: 'مشهور الدبيان',
  slug: 'mashhoor-aldubayan',
  photo_url:
    'https://yt3.googleusercontent.com/1zfOKuQuzQQ24B5qNfcIE3fLlzqETyTRKCccn8dTghPxWZkEFX1sY0iNZAv-rAOgi2jtna2m=s900-c-k-c0x00ffffff-no-rj',
  cover_url:
    'https://yt3.googleusercontent.com/1zfOKuQuzQQ24B5qNfcIE3fLlzqETyTRKCccn8dTghPxWZkEFX1sY0iNZAv-rAOgi2jtna2m=s900-c-k-c0x00ffffff-no-rj',
  title_ar: 'رائد أعمال ومقدم بودكاست',
  specialty_ar: 'سوالف بزنس وريادة الأعمال',
  bio_ar:
    'رائد أعمال ومقدم بودكاست سعودي، يقدّم بودكاست «سوالف بزنس» مع إذاعة ثمانية، ويستضيف فيه مؤسسي الشركات والمشاريع للحديث عن قصص البناء والتشغيل والنمو.',
  country: 'السعودية',
  category_id: 'b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8',
  is_verified: true,
  followers_count: 1900000,
  followers_source_url: 'https://x.com/dubayan',
  followers_source_label: 'حسابه الرسمي على إكس',
  social_links: {
    youtube: 'https://www.youtube.com/@dubayan',
    twitter: 'https://x.com/dubayan',
    linkedin: 'https://www.linkedin.com/in/mashhoor/',
  },
  created_at: '2026-11-23T00:00:00.000Z',
  category: {
    id: 'b6faa3d0-cb8b-46b0-a8eb-b563d7a6dca8',
    name_ar: 'المال والاستثمار',
    icon: '',
    color: '',
    created_at: '2026-11-23T00:00:00.000Z',
  },
};

export const SAJA_ALJULAUD_FALLBACK_HOST: Host = {
  id: 'd7c9090d-950f-49ae-ae08-1501521744f3',
  name_ar: 'سجى الجلعود',
  slug: 'saja-aljulaud',
  photo_url:
    'https://yt3.googleusercontent.com/-YrMDErnvI8v3sbcxybrGeXGDgG9gek4J4ox4jnHPvW9JPVwLG20TJxA_jTwbkEDoZWrK37UJA=s900-c-k-c0x00ffffff-no-rj',
  cover_url:
    'https://yt3.googleusercontent.com/-YrMDErnvI8v3sbcxybrGeXGDgG9gek4J4ox4jnHPvW9JPVwLG20TJxA_jTwbkEDoZWrK37UJA=s900-c-k-c0x00ffffff-no-rj',
  title_ar: 'مهندسة أمن معلومات ومقدمة',
  specialty_ar: 'الأمن السيبراني',
  bio_ar:
    'مهندسة أمن معلومات ومقدمة محتوى تقني سعودية، تشارك في تقديم بودكاست «كلام سايبر» وتقدّم سلسلة «Security+ باللغة العربية» على يوتيوب.',
  country: 'السعودية',
  category_id: '9f28d38d-5095-49d7-96c2-9d03c3914888',
  is_verified: true,
  followers_count: 5000,
  followers_source_url: 'https://x.com/SajaAljulaud',
  followers_source_label: 'حسابها الرسمي على إكس',
  social_links: {
    youtube: 'https://www.youtube.com/@SajaAljulaud',
    twitter: 'https://x.com/SajaAljulaud',
    website: 'https://www.buzzsprout.com/2369623',
  },
  created_at: '2026-11-25T00:00:00.000Z',
  category: {
    id: '9f28d38d-5095-49d7-96c2-9d03c3914888',
    name_ar: 'التقنية',
    icon: '',
    color: '',
    created_at: '2026-11-25T00:00:00.000Z',
  },
};
