// Title-matched recitation videos from Basel Moanes's public channel. Keep
// this map scoped to his collection; other reciters use the generic local art.
const BASEL_RECITATION_VIDEO_IDS: Partial<Record<number, string>> = {
  1: 'p34FMoS9GVM',
  4: 'hu1jFQU-yqo',
  7: 'r_1vX-3x9lM',
  8: 'MYG7NB9vIaw',
  10: 'JhoUVobUUvc',
  11: 'GVcjvvfOktQ',
  14: '2Q9SAZeY6nw',
  15: 'K2kT2Mv_BxI',
  16: 'PIPhoKXmGus',
  17: 'VVuhR0lXmNU',
  18: 'PfqEgtmSztc',
  20: 'd0v_O00B8GA',
  22: '-asBgvsUy8w',
  23: 'wjprRtFMDVs',
  24: 'kE5C26N9nAo',
  25: 'tB9i1hNK9Os',
  28: 't47CORsmCRU',
  29: 'ZkdqEyFaGEQ',
  30: 'aGBUL7ZoGcQ',
  31: 'qHV9Bg4ENOI',
  33: 'ezc98w6-8NY',
  34: 'tKKzKV4xDr4',
  35: 'EEO1d26DycY',
  36: 'N0w7MMZX150',
  37: 'zofslbyqFnM',
  41: 'mcUWPuTBktU',
  42: '-axVrfjNDJ8',
  43: 'Jv1OhL1nbqg',
  44: 'kl_NaM0lOsE',
  46: 'i7eDPN5nXFc',
  47: 'jOv5y0UXxRg',
  48: 'GSguJi-IUAU',
  50: '6uHl0gwnu6s',
  52: 'MrYBiILrKGc',
  53: 'i2az1OiNt80',
  54: 'Yz2nOFJwksg',
  55: 'bCBLhB49l4U',
  56: 'XlmQMRa9HMU',
  57: 'UOnqYiRRRgY',
  59: 'a824PBprJZg',
  60: 'a7yFHh81a8o',
  61: 'vtTw-ePetJ0',
  62: 'Kh8r8NBwBvs',
  63: '0vOU6MD1MXE',
  64: 'TrLAHhVwj8k',
  67: 'VFH3wjA0eb0',
  68: 'DC4ETEd8esY',
  69: '6xq4pao48ow',
  73: 'c50xIwtS_0o',
  74: 'Q6ngSEiqa2g',
  75: 'UHamXZ4YDoY',
  77: 'TBMm4abhFgA',
  78: 'qvGZRvNogpg',
  82: '0355xnH7kw0',
  83: 'SOUXMK7th4Q',
  84: 'sVopy7PX74M',
  85: 'ILBE3ZydSfI',
  86: '32DxT1Rd6QQ',
  87: 'upiovsgmfPw',
  88: 'MZWYdrLDSvY',
  89: 'iXikwkI1d6I',
  90: 'M9ywLT8IaJI',
  91: 'iqKa79HpG7Y',
  92: 'c_io4X1v4yw',
  93: 'ry_-ZQ0NhaI',
  103: 'bTbRq0GHXvI',
  109: 'HdRnRuk3H7s',
};

export function surahArtUrl(surahNumber: number): string {
  return `/images/quran-surahs/${String(surahNumber).padStart(3, '0')}.webp`;
}

export function baselSurahArtUrl(surahNumber: number): string {
  if (surahNumber === 9) return surahArtUrl(surahNumber);
  const videoId = BASEL_RECITATION_VIDEO_IDS[surahNumber];
  return videoId
    ? `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`
    : baselSurahFallbackArtUrl(surahNumber);
}

export function baselSurahFallbackArtUrl(surahNumber: number): string {
  return surahNumber === 9
    ? surahArtUrl(surahNumber)
    : '/images/quran-surahs/audio-player.svg';
}
