import type { HostVideoCollection } from './hostVideos';

/**
 * Verified YouTube courses, playlists, and video series for the featured
 * Arab presenters in Sada. Played inside Sada via YouTube's official embed
 * player (with a video / audio-only toggle), separate from RSS audio counts.
 */
export const FEATURED_HOST_VIDEO_COLLECTIONS: Record<string, HostVideoCollection> = {
  "ahmed-arabi": {
    "channelName": "د. أحمد العربي",
    "channelHandle": "Drahmedelarabyofficial",
    "channelUrl": "https://www.youtube.com/@Drahmedelarabyofficial",
    "sectionTitle": "محاضراته على يوتيوب",
    "categories": [
      {
        "key": "lectures",
        "label": "محاضرات ولقاءات (4)"
      }
    ],
    "videos": [
      {
        "id": "ZyVIctM01lQ",
        "title": "أعوذ بك من الهم والحزن | علاج الهم والحزن من دعاء النبي ﷺ",
        "category": "lectures",
        "duration": "1:01:06"
      },
      {
        "id": "XlTletJvfsI",
        "title": "حال المؤمن مع نكبات إخوانه | رفقًا بالمنكوبين | د. أحمد العربي",
        "category": "lectures",
        "duration": "42:07"
      },
      {
        "id": "qO_DGVtUsnE",
        "title": "يا ليت قومي يعلمون - محاضرة د أحمد العربي والشيخ أحمد النفيس",
        "category": "lectures",
        "duration": "49:58"
      },
      {
        "id": "35dxmgthnPM",
        "title": "ماذا أريد من رمضان؟ د. أحمد العربي - الشيخ هيثم الدخين",
        "category": "lectures",
        "duration": "1:42:11"
      }
    ]
  },
  "basel-mounes": {
    "channelName": "باسل مؤنس",
    "channelHandle": "BaselMoanes",
    "channelUrl": "https://www.youtube.com/@BaselMoanes",
    "sectionTitle": "سلاسل ومحاضرات يوتيوب",
    "categories": [
      {
        "key": "qossas",
        "label": "تدبر سورة القصص (11)"
      },
      {
        "key": "sadaqa",
        "label": "سلسلة وصدق الله ورسوله (3)"
      },
      {
        "key": "misc",
        "label": "دروس متفرقة (15)"
      },
      {
        "key": "channel",
        "label": "مقاطع وتلاوات (24)"
      }
    ],
    "videos": [
      {
        "id": "xMwATKRljuc",
        "title": "١- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "1:02:23"
      },
      {
        "id": "RWGCtKqKcYI",
        "title": "٢- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "1:03:45"
      },
      {
        "id": "mAbpIG2lj-M",
        "title": "٣- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "57:29"
      },
      {
        "id": "-Lwtk33QLsw",
        "title": "٤- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "59:36"
      },
      {
        "id": "xTG8dbMZFuQ",
        "title": "٥- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "1:05:18"
      },
      {
        "id": "GB_5B_74ZiM",
        "title": "٦ - تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "59:05"
      },
      {
        "id": "ZHQkFs9tqwQ",
        "title": "٧- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "59:10"
      },
      {
        "id": "yhP7NeEJsic",
        "title": "٨- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "57:01"
      },
      {
        "id": "tcW2MfTmxVE",
        "title": "٩- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "54:41"
      },
      {
        "id": "lqDC4Oxt3eQ",
        "title": "١٠- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "1:06:55"
      },
      {
        "id": "DImvpGgl5dY",
        "title": "١١- تدبر سورة القصص - باسل مؤنس رحمه الله",
        "category": "qossas",
        "duration": "51:21"
      },
      {
        "id": "I8ttP8KFM48",
        "title": "١- \"وَصَدَقَ ٱللَّهُ وَرَسُولُهُ\" - باسل مؤنس رحمه الله",
        "category": "sadaqa",
        "duration": "1:03:22"
      },
      {
        "id": "jeg6NqM0iQE",
        "title": "٢- \"وَصَدَقَ ٱللَّهُ وَرَسُولُهُ\" - باسل مؤنس رحمه الله",
        "category": "sadaqa",
        "duration": "1:15:50"
      },
      {
        "id": "-UxSUr0LC1U",
        "title": "٣- \"وَصَدَقَ ٱللَّهُ وَرَسُولُهُ\" - باسل مؤنس رحمه الله",
        "category": "sadaqa",
        "duration": "1:02:50"
      },
      {
        "id": "E0R4KZPR0zM",
        "title": "\"قُتِلَ أَصۡحَـٰبُ ٱلۡأُخۡدُودِ\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "57:17"
      },
      {
        "id": "AZNnQhRHdFA",
        "title": "إزاي نتدبر القرآن - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "56:53"
      },
      {
        "id": "JCSieVUGsK0",
        "title": "\"وَلَم أَكُن بِدُعائِكَ رَبِّ شَقِيًّا\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "48:10"
      },
      {
        "id": "1KJF3Vn0B7Y",
        "title": "\"وَجَـٰهِدۡهُم بِهِۦ جِهَادࣰا كَبِیرࣰا\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "1:00:40"
      },
      {
        "id": "pzTpJNnseWY",
        "title": "\"إِنَّا سَنُلۡقِی عَلَیۡكَ قَوۡلࣰا ثَقِیلًا\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "56:34"
      },
      {
        "id": "XGP7MRRIVvU",
        "title": "وقفات مع آيات الصيام - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "1:03:47"
      },
      {
        "id": "HjNXc17-XI0",
        "title": "فتاب عليه - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "56:42"
      },
      {
        "id": "X2FwovrC6iY",
        "title": "\"وَلَیَالٍ عَشۡرࣲ\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "52:49"
      },
      {
        "id": "b3RU-oTZ9Ac",
        "title": "املك الزمام - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "56:24"
      },
      {
        "id": "anwACrHGOhE",
        "title": "\"سَمِعۡنَا وَأَطَعۡنَا\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "45:47"
      },
      {
        "id": "3aZWyFwowkg",
        "title": "\"ٱلَّذِینَ یَسۡتَمِعُونَ ٱلۡقَوۡلَ فَیَتَّبِعُونَ أَحۡسَنَهُ\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "40:40"
      },
      {
        "id": "GvmhEE6Ul8A",
        "title": "\"لِیُحِقَّ ٱلۡحَقَّ\" - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "58:20"
      },
      {
        "id": "e851OD2C-bA",
        "title": "مقاصد الأذكار - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "59:20"
      },
      {
        "id": "5w984xbhuZQ",
        "title": "ليلة القدر - باسل مؤنس رحمه الله",
        "category": "misc",
        "duration": "37:02"
      },
      {
        "id": "-cwam4cFUfw",
        "title": "مجلس في رثاء م. باسل مؤنس رحمه الله - د. أحمد العربي",
        "category": "misc",
        "duration": "22:55"
      },
      {
        "id": "bZ6bJIINhk4",
        "title": "لم يترك آية في القرآن إلا وعمل بها!",
        "category": "channel",
        "duration": "3:48"
      },
      {
        "id": "2HrKP3jtgiM",
        "title": "الله سبحانه وتعالى يخاطبك بهذا الكلام! - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "3:12"
      },
      {
        "id": "easowjaqNHM",
        "title": "\"وَلَمۡ أَكُنۢ بِدُعَاۤىِٕكَ رَبِّ شَقِیࣰّا\" - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "1:17"
      },
      {
        "id": "ry_-ZQ0NhaI",
        "title": "تلاوة سورة الضحى - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "0:54"
      },
      {
        "id": "qvGZRvNogpg",
        "title": "تلاوة سورة النبأ - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "4:47"
      },
      {
        "id": "bCBLhB49l4U",
        "title": "تلاوة سورة الرحمن - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "8:19"
      },
      {
        "id": "wuGaXVbdo4w",
        "title": "تدبر \"سورة الشرح\" - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "53:58"
      },
      {
        "id": "0355xnH7kw0",
        "title": "تلاوة سورة الانفطار -  باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "1:53"
      },
      {
        "id": "sVopy7PX74M",
        "title": "تلاوة سورة الانشقاق - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "2:17"
      },
      {
        "id": "pCGnjR2ZNoI",
        "title": "تلاوة من \"سورة النمل\" - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "5:01"
      },
      {
        "id": "SOUXMK7th4Q",
        "title": "تلاوة سورة المطففين - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "3:40"
      },
      {
        "id": "c_io4X1v4yw",
        "title": "تلاوة سورة الليل - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "1:45"
      },
      {
        "id": "Q6ngSEiqa2g",
        "title": "تلاوة سورة المدثر - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "6:24"
      },
      {
        "id": "GVcjvvfOktQ",
        "title": "تلاوة لما تيسر من سورة هود - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "20:41"
      },
      {
        "id": "MrYBiILrKGc",
        "title": "تلاوة سورة الطور - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "7:24"
      },
      {
        "id": "a824PBprJZg",
        "title": "تلاوة سورة الحشر - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "9:12"
      },
      {
        "id": "jOv5y0UXxRg",
        "title": "تلاوة سورة محمد - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "12:01"
      },
      {
        "id": "ezc98w6-8NY",
        "title": "تلاوة سورة الأحزاب - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "8:52"
      },
      {
        "id": "Lpmq1uj7tJc",
        "title": "ماتستخسرش في القرآن - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "4:52"
      },
      {
        "id": "thmttcPhFbw",
        "title": "خطورة المعاصي! - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "3:11"
      },
      {
        "id": "9oru2PeF1PU",
        "title": "أنا صاحبك القرآن - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "4:55"
      },
      {
        "id": "xIthLZZLhes",
        "title": "أساس علاقتك بالله - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "4:34"
      },
      {
        "id": "SeC1Xv_gSNo",
        "title": "مشاعرنا مع القرآن - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "4:57"
      },
      {
        "id": "32DxT1Rd6QQ",
        "title": "تلاوة سورة الطارق - باسل مؤنس رحمه الله",
        "category": "channel",
        "duration": "1:29"
      }
    ]
  },
  "ahmed-al-shugairi": {
    "channelName": "أحمد الشقيري — آرام تي في",
    "channelHandle": "aramtv",
    "channelUrl": "https://www.youtube.com/@aramtv",
    "sectionTitle": "برامجه وسلاسله الكاملة على يوتيوب",
    "categories": [
      {
        "key": "seen3",
        "label": "برنامج سين ٣ (22)"
      },
      {
        "key": "seen2",
        "label": "برنامج سين ٢ (30)"
      },
      {
        "key": "seen1",
        "label": "برنامج سين ١ (30)"
      },
      {
        "key": "rowad",
        "label": "برنامج الرواد (18)"
      },
      {
        "key": "ihsan",
        "label": "إحسان من المستقبل (20)"
      },
      {
        "key": "kapsula",
        "label": "كبسولة خواطر (9)"
      },
      {
        "key": "sakina",
        "label": "سكينة (5)"
      },
      {
        "key": "abi",
        "label": "أبي مواقف وعبر (14)"
      }
    ],
    "videos": [
      {
        "id": "vsvPIji4iTc",
        "title": "برنامج سين ٣ | السيارات الكهربائية - الحلقة ٢١ كاملة",
        "category": "seen3",
        "duration": "27:03"
      },
      {
        "id": "8diVrp7AJIo",
        "title": "برنامج سين ٣ | الرمل - الحلقة ٢٠ كاملة",
        "category": "seen3",
        "duration": "23:51"
      },
      {
        "id": "3tZ-pPdxHpk",
        "title": "برنامج سين ٣ | اللغة الصينية - الحلقة ١٩ كاملة",
        "category": "seen3",
        "duration": "25:06"
      },
      {
        "id": "5L0IK-8HU5o",
        "title": "برنامج سين ٣ | السعادة - الحلقة ١٨ كاملة",
        "category": "seen3",
        "duration": "34:48"
      },
      {
        "id": "gu-cNSLqn4M",
        "title": "برنامج سين ٣ | جودة الحياة - الحلقة ١٧ كاملة",
        "category": "seen3",
        "duration": "30:45"
      },
      {
        "id": "NIV2UrA1r1c",
        "title": "برنامج سين ٣ | النوم - الحلقة ١٦ كاملة",
        "category": "seen3",
        "duration": "26:58"
      },
      {
        "id": "_WfbraaxX-w",
        "title": "برنامج سين ٣ | ٢٤ ساعة - الحلقة ١٥ كاملة",
        "category": "seen3",
        "duration": "27:53"
      },
      {
        "id": "EuMMmwlhd4I",
        "title": "برنامج سين ٣ | الالم - الحلقة ١٤ كاملة",
        "category": "seen3",
        "duration": "27:56"
      },
      {
        "id": "DnDzTbo3Hpo",
        "title": "برنامج سين ٣ | الذاكرة - الحلقة ١٣ كاملة",
        "category": "seen3",
        "duration": "26:13"
      },
      {
        "id": "_K75C1yXq0o",
        "title": "برنامج سين ٣ | قرار مصيري - الحلقة ١٢ كاملة",
        "category": "seen3",
        "duration": "27:25"
      },
      {
        "id": "Qpd21A_EtcE",
        "title": "برنامج سين ٣ | المحميات - الحلقة ١١ كاملة",
        "category": "seen3",
        "duration": "35:02"
      },
      {
        "id": "kZTSzFfMFjY",
        "title": "برنامج سين ٣ | الحرية المالية - الحلقة ١٠ كاملة",
        "category": "seen3",
        "duration": "25:29"
      },
      {
        "id": "iSFu9QDpINY",
        "title": "برنامج سين ٣ | القهوة - الحلقة ٩ كاملة",
        "category": "seen3",
        "duration": "25:44"
      },
      {
        "id": "k5J40eEFawU",
        "title": "برنامج سين ٣ | المستقبل الان - الحلقة ٨ كاملة",
        "category": "seen3",
        "duration": "24:13"
      },
      {
        "id": "8W6V-dIX_oI",
        "title": "برنامج سين ٣ | العمر المنسي - الحلقة ٧ كاملة",
        "category": "seen3",
        "duration": "23:12"
      },
      {
        "id": "-4taOcZ4kNM",
        "title": "برنامج سين ٣ | كم عمرك - الحلقة ٦ كاملة",
        "category": "seen3",
        "duration": "29:14"
      },
      {
        "id": "I1ZCh08iy9M",
        "title": "برنامج سين ٣ | إبادة الفقر - الحلقة ٥ كاملة",
        "category": "seen3",
        "duration": "28:28"
      },
      {
        "id": "bb1OGrSeLF0",
        "title": "برنامج سين ٣ | الرياضة الالكترونية - الحلقة ٤ كاملة",
        "category": "seen3",
        "duration": "23:00"
      },
      {
        "id": "k2qoBaW6sC0",
        "title": "برنامج سين ٣ | سوريا الأمل - الحلقة ٣ كاملة",
        "category": "seen3",
        "duration": "38:59"
      },
      {
        "id": "LhQh6q5Bwcs",
        "title": "برنامج سين ٣ | الاولمبياد - الحلقة ٢ كاملة",
        "category": "seen3",
        "duration": "30:58"
      },
      {
        "id": "9thMVV4yM3Y",
        "title": "برنامج سين ٣ | الحج - الحلقه ١ كاملة",
        "category": "seen3",
        "duration": "31:44"
      },
      {
        "id": "ulMp3kykUxY",
        "title": "حتى لاينسى العالم..SO THE WORLD DOES NOT FORGET",
        "category": "seen3",
        "duration": "11:04"
      },
      {
        "id": "oxSeQ9Oywts",
        "title": "برنامج سين٢ | الحلقة الأولى كاملة",
        "category": "seen2",
        "duration": "17:43"
      },
      {
        "id": "QsRtj0HeEGQ",
        "title": "برنامج سين٢ | صناعات العرب - الحلقة ٢ كاملة",
        "category": "seen2",
        "duration": "26:13"
      },
      {
        "id": "9lbowDVSI9k",
        "title": "برنامج سين٢ | الأمن الغذائي - الحلقة ٣ كاملة",
        "category": "seen2",
        "duration": "27:20"
      },
      {
        "id": "cffDkgIWKvI",
        "title": "برنامج سين٢ | أنبل المهن - الحلقة ٤ كاملة",
        "category": "seen2",
        "duration": "24:58"
      },
      {
        "id": "1KRdjmNE8Qg",
        "title": "برنامج سين٢ | أنهار السعودية - الحلقة ٥ كاملة",
        "category": "seen2",
        "duration": "28:13"
      },
      {
        "id": "R6ybuePmy4k",
        "title": "برنامج سين٢ | ٩١١ - الحلقة ٦ كاملة",
        "category": "seen2",
        "duration": "23:25"
      },
      {
        "id": "X7yj6cFxtDo",
        "title": "برنامج سين٢ | كأس العالم - الحلقة ٧ كاملة",
        "category": "seen2",
        "duration": "26:04"
      },
      {
        "id": "yCidz7gU5Rc",
        "title": "برنامج سين٢ | الجودة - الحلقة ٨ كاملة",
        "category": "seen2",
        "duration": "23:15"
      },
      {
        "id": "syBdRlMMVK0",
        "title": "برنامج سين٢ | ايسلاندا - الحلقة ٩ كاملة",
        "category": "seen2",
        "duration": "31:38"
      },
      {
        "id": "s7XBhED9ZJE",
        "title": "برنامج سين٢ |الصندوق السيادي - الحلقة ١٠ كاملة",
        "category": "seen2",
        "duration": "26:10"
      },
      {
        "id": "LpzGi8J8Ogg",
        "title": "برنامج سين٢ | شريك العرب - الحلقة ١١ كاملة",
        "category": "seen2",
        "duration": "24:58"
      },
      {
        "id": "qjcL5jlMm2k",
        "title": "برنامج سين٢ | المخدرات - الحلقة ١٢ كاملة",
        "category": "seen2",
        "duration": "28:27"
      },
      {
        "id": "szdj38bInII",
        "title": "برنامج سين٢ | زحمة من النعم - الحلقة ١٣ كاملة",
        "category": "seen2",
        "duration": "30:42"
      },
      {
        "id": "JA-Vr3pcTp0",
        "title": "برنامج سين٢ | العطاء - الحلقة ١٤ كاملة",
        "category": "seen2",
        "duration": "24:36"
      },
      {
        "id": "5VrhWPAfGiQ",
        "title": "برنامج سين٢ | الطيران - الحلقة ١٥ كاملة",
        "category": "seen2",
        "duration": "28:58"
      },
      {
        "id": "Mb6xoAk1XfQ",
        "title": "برنامج سين٢ | الأشجار - الحلقة ١٦ كاملة",
        "category": "seen2",
        "duration": "27:50"
      },
      {
        "id": "J2qCrKF_0o8",
        "title": "برنامج سين٢ | المستقبل - الحلقة ١٧ كاملة",
        "category": "seen2",
        "duration": "28:05"
      },
      {
        "id": "82ETlrSTHBE",
        "title": "برنامج سين٢ | من بيتك - الحلقة ١٨ كاملة",
        "category": "seen2",
        "duration": "29:43"
      },
      {
        "id": "sDGWetK97S4",
        "title": "برنامج سين٢ | الاختيارات - الحلقة ١٩ كاملة",
        "category": "seen2",
        "duration": "25:21"
      },
      {
        "id": "ZJq_FJYarZU",
        "title": "برنامج سين٢ | الوقاية خير من العلاج - الحلقة ٢٠ كاملة",
        "category": "seen2",
        "duration": "29:54"
      },
      {
        "id": "SyRiV2AU4qo",
        "title": "برنامج سين٢ | المانيا - الحلقة ٢١ كاملة",
        "category": "seen2",
        "duration": "27:17"
      },
      {
        "id": "-i5LklS-wtY",
        "title": "برنامج سين٢ | قرقر - الحلقة ٢٢ كاملة",
        "category": "seen2",
        "duration": "28:34"
      },
      {
        "id": "9KC4XKEn10o",
        "title": "برنامج سين٢ | مستقبل الأكل - الحلقة ٢٣ كاملة",
        "category": "seen2",
        "duration": "24:52"
      },
      {
        "id": "J-vI0i8Iq7Q",
        "title": "برنامج سين٢ | معضلات فكرية - الحلقة ٢٤ كاملة",
        "category": "seen2",
        "duration": "23:13"
      },
      {
        "id": "eCWjX8Z9QrY",
        "title": "برنامج سين٢ | المواصلات - الحلقة ٢٥ كاملة",
        "category": "seen2",
        "duration": "23:03"
      },
      {
        "id": "gBcEy6RBsfo",
        "title": "برنامج سين٢ | إنتاج وليس فقط استهلاك  - الحلقة ٢٦ كاملة",
        "category": "seen2",
        "duration": "26:05"
      },
      {
        "id": "EQEsrGUcjZ4",
        "title": "برنامج سين٢ | الضحك - الحلقة ٢٧ كاملة",
        "category": "seen2",
        "duration": "23:01"
      },
      {
        "id": "Oikmetk1Aec",
        "title": "برنامج سين٢ | خلف الكواليس - الحلقة ٢٨ كاملة",
        "category": "seen2",
        "duration": "29:48"
      },
      {
        "id": "OX-IZbSr6Rg",
        "title": "برنامج سين٢ | مقاطع لم تعرض - الحلقة ٣٠ كاملة",
        "category": "seen2",
        "duration": "22:49"
      },
      {
        "id": "QRrNOcgM2io",
        "title": "برنامج سين٢ | أحلى المقاطع - الحلقة ٢٩ كاملة",
        "category": "seen2",
        "duration": "30:46"
      },
      {
        "id": "RGEBo8pGokY",
        "title": "برنامج سين | مقاطع مختارة - الحلقة ٣٠ كاملة",
        "category": "seen1",
        "duration": "19:34"
      },
      {
        "id": "9k3UpqkRdvw",
        "title": "برنامج سين | مقاطع لم تعرض - الحلقة ٢٩ كاملة",
        "category": "seen1",
        "duration": "20:08"
      },
      {
        "id": "s0Kpp8_PlcM",
        "title": "برنامج سين | خلف الكواليس - الحلقة ٢٨ كاملة",
        "category": "seen1",
        "duration": "22:21"
      },
      {
        "id": "U1WMMPcjE5Q",
        "title": "برنامج سين | منصة إحسان - الحلقة ٢٧ كاملة",
        "category": "seen1",
        "duration": "14:26"
      },
      {
        "id": "G_IS2n9VKM4",
        "title": "برنامج سين | ما بعد الأربعين - الحلقة ٢٦ كاملة",
        "category": "seen1",
        "duration": "13:56"
      },
      {
        "id": "0SlkRPXKUAU",
        "title": "برنامج سين | لأول مرة - الحلقة ٢٥ كاملة",
        "category": "seen1",
        "duration": "20:11"
      },
      {
        "id": "yOUSKBtRwTw",
        "title": "برنامج سين | التطوع - الحلقة ٢٤ كاملة",
        "category": "seen1",
        "duration": "18:20"
      },
      {
        "id": "55uDIUqHxjs",
        "title": "برنامج سين | إدمان - الحلقة ٢٣ كاملة",
        "category": "seen1",
        "duration": "22:35"
      },
      {
        "id": "gf95Cq6Iehc",
        "title": "برنامج سين | الأوقاف - الحلقة ٢٢ كاملة",
        "category": "seen1",
        "duration": "20:14"
      },
      {
        "id": "knS_l6QjEZw",
        "title": "برنامج سين | انقراض - الحلقة ٢١ كاملة",
        "category": "seen1",
        "duration": "19:05"
      },
      {
        "id": "7opsfkRffqw",
        "title": "برنامج سين | الكهوف - الحلقة ٢٠ كاملة",
        "category": "seen1",
        "duration": "22:45"
      },
      {
        "id": "pjkcblpsRBI",
        "title": "برنامج سين | كورونا - الحلقة ١٩ كاملة",
        "category": "seen1",
        "duration": "20:16"
      },
      {
        "id": "mx5F9xGARbc",
        "title": "برنامج سين | العربات المتنقلة - الحلقة ١٨ كاملة",
        "category": "seen1",
        "duration": "17:29"
      },
      {
        "id": "nSxI4gg77OU",
        "title": "برنامج سين | السياحة - الحلقة ١٧ كاملة",
        "category": "seen1",
        "duration": "23:29"
      },
      {
        "id": "MrowcXopHYg",
        "title": "برنامج سين | التشوه البصري - الحلقة ١٦ كاملة",
        "category": "seen1",
        "duration": "19:39"
      },
      {
        "id": "v3iIXShPDSc",
        "title": "برنامج سين | النعمة الخفية - الحلقة ١٥ كاملة",
        "category": "seen1",
        "duration": "18:08"
      },
      {
        "id": "RVP7GEs1guw",
        "title": "برنامج سين | الهوايات - الحلقة ١٤ كاملة",
        "category": "seen1",
        "duration": "22:27"
      },
      {
        "id": "7BMQZb4Cedg",
        "title": "برنامج سين | التعدين - الحلقة ١٣ كاملة",
        "category": "seen1",
        "duration": "24:10"
      },
      {
        "id": "-jPn82XIUOQ",
        "title": "برنامج سين | الخيل العربية الأصيلة - الحلقة ١٢ كاملة",
        "category": "seen1",
        "duration": "23:20"
      },
      {
        "id": "8LN5hOlWccc",
        "title": "برنامج سين | الإسكان - الحلقة ١١ كاملة",
        "category": "seen1",
        "duration": "23:15"
      },
      {
        "id": "DEob0UbLLCU",
        "title": "برنامج سين | البحر الأحمر - الحلقة ١٠ كاملة",
        "category": "seen1",
        "duration": "20:54"
      },
      {
        "id": "KLO0sVDcwAQ",
        "title": "برنامج سين | الصناعة - الحلقة ٩ كاملة",
        "category": "seen1",
        "duration": "22:30"
      },
      {
        "id": "amzNrdjvOGs",
        "title": "برنامج سين | الرياضة للجميع - الحلقة ٨ كاملة",
        "category": "seen1",
        "duration": "24:45"
      },
      {
        "id": "9Zhd27QcCFg",
        "title": "برنامج سين | زراعة الأعضاء - الحلقة ٧ كاملة",
        "category": "seen1",
        "duration": "23:21"
      },
      {
        "id": "VOyIVb2z-1I",
        "title": "برنامج سين | المرور - الحلقة ٦ كاملة",
        "category": "seen1",
        "duration": "22:40"
      },
      {
        "id": "2D8qn85JjUM",
        "title": "برنامج سين | الاثار - الحلقه ٥ كاملة",
        "category": "seen1",
        "duration": "28:25"
      },
      {
        "id": "cznVSGLazps",
        "title": "برنامج سين | الطاقة - الحلقة ٤ كاملة",
        "category": "seen1",
        "duration": "22:08"
      },
      {
        "id": "MdsntW70O_Y",
        "title": "برنامج سين | الاستزراع السمكي - الحلقة ٣ كاملة",
        "category": "seen1",
        "duration": "20:40"
      },
      {
        "id": "zqp1wYrA7is",
        "title": "برنامج سين | التحول الرقمي -الحلقة ٢ كاملة",
        "category": "seen1",
        "duration": "20:15"
      },
      {
        "id": "8isYGyB_dnA",
        "title": "برنامج سين | تعريف - الحلقة ١ كاملة",
        "category": "seen1",
        "duration": "16:29"
      },
      {
        "id": "FuZm29ongrc",
        "title": "الرواد | الجزء الأول",
        "category": "rowad",
        "duration": "33:55"
      },
      {
        "id": "GXje8RNpieg",
        "title": "الرواد | الجزء الثاني",
        "category": "rowad",
        "duration": "26:27"
      },
      {
        "id": "2B9h1DEVRh0",
        "title": "الرواد | الجزء الثالث",
        "category": "rowad",
        "duration": "32:50"
      },
      {
        "id": "cPu9khdKZ5c",
        "title": "الرواد | خلف الكواليس",
        "category": "rowad",
        "duration": "12:02"
      },
      {
        "id": "WP3s0UiLI3c",
        "title": "أغنية برنامج الرواد",
        "category": "rowad",
        "duration": "1:48"
      },
      {
        "id": "JH62kKYgXM0",
        "title": "الرواد | مقاطع لم تعرض - مرني",
        "category": "rowad",
        "duration": "1:34"
      },
      {
        "id": "8lE7LNIPWiA",
        "title": "الرواد | مقاطع لم تعرض - Red Sea Farms",
        "category": "rowad",
        "duration": "3:33"
      },
      {
        "id": "DFu9sjQ_4Fk",
        "title": "الرواد | مقاطع لم تعرض - ثوبي",
        "category": "rowad",
        "duration": "4:10"
      },
      {
        "id": "tZvBUxR70xU",
        "title": "الرواد | مقاطع لم تعرض - Ossia",
        "category": "rowad",
        "duration": "3:54"
      },
      {
        "id": "J9eEjEvGPvc",
        "title": "الرواد | مقاطع لم تعرض - PetroApp",
        "category": "rowad",
        "duration": "3:31"
      },
      {
        "id": "86Szt2w1vw4",
        "title": "الرواد | مقاطع لم تعرض - ملاعب",
        "category": "rowad",
        "duration": "3:30"
      },
      {
        "id": "m5kZgZSJ82Y",
        "title": "الرواد | مقاطع لم تعرض - دربكو",
        "category": "rowad",
        "duration": "3:36"
      },
      {
        "id": "Ho-rOeli4fs",
        "title": "الرواد | مقاطع لم تعرض - CuCkoo Clocks",
        "category": "rowad",
        "duration": "4:16"
      },
      {
        "id": "Vygo-y49mmQ",
        "title": "الرواد | مقاطع لم تعرض - سكيبلاينو",
        "category": "rowad",
        "duration": "3:21"
      },
      {
        "id": "KmpG56vb78Y",
        "title": "الرواد | مقاطع لم تعرض - المركبات ذاتية القيادة",
        "category": "rowad",
        "duration": "1:38"
      },
      {
        "id": "An3ubq0dbXs",
        "title": "الرواد | مقاطع لم تعرض - المطابخ الافتراضية Kitchify",
        "category": "rowad",
        "duration": "2:37"
      },
      {
        "id": "iihJs96sQec",
        "title": "الرواد | مقاطع لم تعرض - بيكيا",
        "category": "rowad",
        "duration": "3:11"
      },
      {
        "id": "JG_R53rR56Q",
        "title": "الرواد | مقاطع لم تعرض - Takeleap",
        "category": "rowad",
        "duration": "3:06"
      },
      {
        "id": "2cPu1g_NBLU",
        "title": "فيلم إحسان من المستقبل مع أحمد الشقيري | الجزء الأول   #رمضان_2020",
        "category": "ihsan",
        "duration": "40:24"
      },
      {
        "id": "l0xmmKmGtQI",
        "title": "فيلم إحسان من المستقبل مع أحمد الشقيري | الجزء الثاني #رمضان2020",
        "category": "ihsan",
        "duration": "45:36"
      },
      {
        "id": "aQz3WjWVCTk",
        "title": "أغنية فيلم إحسان من المستقبل | أداء سيف فاضل",
        "category": "ihsan",
        "duration": "2:15"
      },
      {
        "id": "yhR2gR_l2fc",
        "title": "الشقيري غلط و أحمد صح #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:47"
      },
      {
        "id": "LE6RY0-I4VA",
        "title": "خلف الكواليس | #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "3:09"
      },
      {
        "id": "jq1OilonzAU",
        "title": "خلينا نتخيل بيت المستقبل #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "1:52"
      },
      {
        "id": "zpZUtW7Yd4s",
        "title": "هل ستقضي التكنولوجيا على الوظائف؟ #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "2:12"
      },
      {
        "id": "Sl7K46L94L8",
        "title": "تعرّف على سائق المستقبل #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "4:17"
      },
      {
        "id": "_6e8RBhi7bo",
        "title": "الشقيري يجرب يلعب تنس ضد الروبوت #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "1:19"
      },
      {
        "id": "xz11S3tflZQ",
        "title": "مواصلات المستقبل | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:42"
      },
      {
        "id": "XNqsYnqU1mQ",
        "title": "الطباعة ثلاثية الأبعاد | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:21"
      },
      {
        "id": "6rGA-RVlZaQ",
        "title": "النانو | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "2:59"
      },
      {
        "id": "cRzFzKvwqHk",
        "title": "الزراعة الأفقية | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:57"
      },
      {
        "id": "iPygNZ6rFvc",
        "title": "البرمجة | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "1:30"
      },
      {
        "id": "IoM6vI7oa0M",
        "title": "مدرسة الجبيل | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "2:38"
      },
      {
        "id": "3-WsL49kZHc",
        "title": "تاكسي المستقبل | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:28"
      },
      {
        "id": "WTcQvHKWXS8",
        "title": "انترنت الأشياء | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "2:21"
      },
      {
        "id": "P8y1YDcdjYM",
        "title": "الأطفال | مقاطع لم تعرض من فيلم #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "6:31"
      },
      {
        "id": "cDu3mdv946M",
        "title": "تطبيقات تقنية الحساسات #احسان_من_المستقبل",
        "category": "ihsan",
        "duration": "0:47"
      },
      {
        "id": "X0ffViLMbME",
        "title": "إحسان من المستقبل برومو  - أحمد الشقيري",
        "category": "ihsan",
        "duration": "1:13"
      },
      {
        "id": "43hDu1aKhfU",
        "title": "كبسولة خواطر | كم عمرك المروني؟",
        "category": "kapsula",
        "duration": "1:02"
      },
      {
        "id": "ZxWJ3UR1FVc",
        "title": "كبسولة خواطر | تكتيكات زوجية",
        "category": "kapsula",
        "duration": "0:41"
      },
      {
        "id": "lt8X2NYip2s",
        "title": "كبسولة خواطر | جرعة ايجابية",
        "category": "kapsula",
        "duration": "0:51"
      },
      {
        "id": "BHmJes5R5n0",
        "title": "كبسولة خواطر | المجاهرة بالصدقة",
        "category": "kapsula",
        "duration": "0:49"
      },
      {
        "id": "vsSTIV2w6nU",
        "title": "كبسولة خواطر | الفزع من الفراغ",
        "category": "kapsula",
        "duration": "0:51"
      },
      {
        "id": "LKjgG28O55Q",
        "title": "كبسولة خواطر | اذا اردت ان تتخلص من عادة سيئة",
        "category": "kapsula",
        "duration": "0:33"
      },
      {
        "id": "AVmQA3sezx8",
        "title": "كبسولة خواطر | ولا يملأ جوف ابن آدم إلا التراب",
        "category": "kapsula",
        "duration": "0:49"
      },
      {
        "id": "29YmbNRC6XI",
        "title": "كبسولة خواطر | قاعدة ذهبية من قواعد الحرية الماليه",
        "category": "kapsula",
        "duration": "0:44"
      },
      {
        "id": "NvmoCz-EBIU",
        "title": "كبسولة خواطر | صحّتك والنوم",
        "category": "kapsula",
        "duration": "1:07"
      },
      {
        "id": "g6EcnbAwe3c",
        "title": "سكينة | خمسة أسباب للخوف من الموت",
        "category": "sakina",
        "duration": "4:23"
      },
      {
        "id": "_Ae50I5T9xE",
        "title": "سكينة | قيمتك",
        "category": "sakina",
        "duration": "2:54"
      },
      {
        "id": "xtyPfNJOhFA",
        "title": "سكينة | الكاسة",
        "category": "sakina",
        "duration": "2:54"
      },
      {
        "id": "B7GcLONxOlA",
        "title": "سكينة | العادات",
        "category": "sakina",
        "duration": "2:54"
      },
      {
        "id": "n0CEl4QxMdw",
        "title": "سكينة | المعاناة",
        "category": "sakina",
        "duration": "2:27"
      },
      {
        "id": "0UDmjHOGjCE",
        "title": "أبي مواقف وعبر | وهذه أيضا ستمضي",
        "category": "abi",
        "duration": "6:30"
      },
      {
        "id": "3MJjxbCpafo",
        "title": "أبي مواقف وعبر | الحقنة",
        "category": "abi",
        "duration": "5:10"
      },
      {
        "id": "eTHmSAOtWkM",
        "title": "أبي مواقف و عبر | الكورة",
        "category": "abi",
        "duration": "8:01"
      },
      {
        "id": "uMbgPgI7zB0",
        "title": "أبي مواقف و عبر | الميزان",
        "category": "abi",
        "duration": "5:48"
      },
      {
        "id": "WlYet7VfDQ0",
        "title": "أبي مواقف وعبر | لوحة المكتب",
        "category": "abi",
        "duration": "4:31"
      },
      {
        "id": "Zf5Gktj1QbE",
        "title": "أبي مواقف وعبر | الاستاذ",
        "category": "abi",
        "duration": "4:45"
      },
      {
        "id": "yjhg6zgNloE",
        "title": "أبي مواقف وعبر | قربت تخرب",
        "category": "abi",
        "duration": "4:05"
      },
      {
        "id": "3fH0sDAEq6s",
        "title": "أبي مواقف و عبر | الصداقة",
        "category": "abi",
        "duration": "5:01"
      },
      {
        "id": "XR57ev28vFI",
        "title": "أبي مواقف وعبر | إلا أمك",
        "category": "abi",
        "duration": "3:52"
      },
      {
        "id": "PvyhKJb1WCA",
        "title": "أبي مواقف و عبر | الكروكس",
        "category": "abi",
        "duration": "5:22"
      },
      {
        "id": "ue0ETT9I1Bg",
        "title": "أبي مواقف وعبر | الدعاء",
        "category": "abi",
        "duration": "6:02"
      },
      {
        "id": "tJVOO47OHYM",
        "title": "أبي مواقف و عبر | إلى الشباب",
        "category": "abi",
        "duration": "6:18"
      },
      {
        "id": "pjJLzNWo4-g",
        "title": "أبي مواقف وعبر | الخاتم",
        "category": "abi",
        "duration": "5:02"
      },
      {
        "id": "i25FjDB6V1k",
        "title": "معادلة صلاح الإنسان  #احمد_الشقيري",
        "category": "abi",
        "duration": "0:28"
      }
    ]
  },
  "yasser-hizimi": {
    "channelName": "ياسر الحزيمي | القناة الرسمية",
    "channelHandle": "ybh_1000",
    "channelUrl": "https://www.youtube.com/@ybh_1000",
    "sectionTitle": "سلاسل ودورات ياسر الحزيمي على يوتيوب",
    "categories": [
      {
        "key": "bayyina",
        "label": "سلسلة على بينة (3)"
      },
      {
        "key": "takhallaq",
        "label": "تخلق (31)"
      },
      {
        "key": "resael",
        "label": "رسائل سلام (31)"
      },
      {
        "key": "mithaq",
        "label": "الميثاق الغليظ (5)"
      },
      {
        "key": "tadreeb",
        "label": "تدريب بلا خرافات (3)"
      },
      {
        "key": "khotwa",
        "label": "خطوة عقل (3)"
      },
      {
        "key": "channel",
        "label": "حلقات ومقاطع أخرى (1)"
      }
    ],
    "videos": [
      {
        "id": "V7SA12e425c",
        "title": "الحلقة الثالثة | تجاهل السياق | من سلسلة على بينة",
        "category": "bayyina",
        "duration": "2:46"
      },
      {
        "id": "UOywRGPlPYM",
        "title": "الحلقة الثانية | زال الخطر | من سلسلة على بينة",
        "category": "bayyina",
        "duration": "2:43"
      },
      {
        "id": "mfJoaI_HbZ8",
        "title": "الحلقة الأولى | الوعي الأخضر | من سلسلة على بينة",
        "category": "bayyina",
        "duration": "4:10"
      },
      {
        "id": "AWtoaCMXUhc",
        "title": "#تخلق | صديق الفصول الأربعة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "9:33"
      },
      {
        "id": "SUNe4tC_i6k",
        "title": "#تخلق | كيف تكون موثوقاً | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "8:01"
      },
      {
        "id": "JBLmbo8w5is",
        "title": "#تخلق | المجاملة المسمومة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "21:29"
      },
      {
        "id": "hALHA6kBMmw",
        "title": "#تخلق | حسن الظن | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "16:43"
      },
      {
        "id": "rf3zT6jC1AQ",
        "title": "#تخلق | الاستئذان | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "5:20"
      },
      {
        "id": "FZFJAcMb8SI",
        "title": "#تخلق | نزع الأقنعة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "11:46"
      },
      {
        "id": "USU0wBT_e9c",
        "title": "#تخلق | المروءة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "9:56"
      },
      {
        "id": "mSHF0-QEZds",
        "title": "#تخلق | الاعتذار | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "10:11"
      },
      {
        "id": "U6i-bGeDmgw",
        "title": "#تخلق | آداب عامة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "9:21"
      },
      {
        "id": "npcb9BWzYMU",
        "title": "#تخلق | السلام | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "4:57"
      },
      {
        "id": "js-DlvgSnBs",
        "title": "#تخلق | تمتين العلاقات | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "11:03"
      },
      {
        "id": "qliEVMcxgRU",
        "title": "#تخلق | آداب رد السلفة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "13:45"
      },
      {
        "id": "Td53aITURlY",
        "title": "#تخلق | العطاء | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "13:39"
      },
      {
        "id": "1Gy3XRQem0I",
        "title": "#تخلق | آداب المواساة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "21:12"
      },
      {
        "id": "6HwdH7dseu0",
        "title": "#تخلق | أدب نقل الأخبار | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "6:35"
      },
      {
        "id": "0B6B0mBEMpU",
        "title": "#تخلق | ألغام المفاهيم | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "9:00"
      },
      {
        "id": "dqgR087kZ90",
        "title": "#تخلق | الهدية | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "5:05"
      },
      {
        "id": "GASzlKl2kuE",
        "title": "#تخلق | الميانة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "5:17"
      },
      {
        "id": "ZXECAmldSFE",
        "title": "#تخلق | الثقلاء | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "7:26"
      },
      {
        "id": "8_zD-PYqYAs",
        "title": "#تخلق | آداب الخلوة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "4:38"
      },
      {
        "id": "IOPEqYMrcdc",
        "title": "#تخلق | المجالس العامة والخاصة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "6:14"
      },
      {
        "id": "UuzDYB-sngA",
        "title": "#تخلق | التكلف | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "15:09"
      },
      {
        "id": "6_YUj7f8QDg",
        "title": "#تخلق | آداب الاستماع | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "12:16"
      },
      {
        "id": "WDcJa6aIcK0",
        "title": "#تخلق | آداب الكلام | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "10:24"
      },
      {
        "id": "9znNCh3WnbQ",
        "title": "#تخلق | آداب الطعام | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "12:42"
      },
      {
        "id": "eXhtOnc2om0",
        "title": "#تخلق | آداب الجلوس | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "6:02"
      },
      {
        "id": "PXddPBjoAC8",
        "title": "#تخلق | المناسبات الخاصة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "5:03"
      },
      {
        "id": "tEnAHM_RARQ",
        "title": "#تخلق | أدب إرسال الدعوة | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "5:37"
      },
      {
        "id": "M1E6drohyLw",
        "title": "#تخلق | الأدب مع الوالدين | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "8:15"
      },
      {
        "id": "u3KUo2RcUmE",
        "title": "#تخلق | مجلس النبي ﷺ | ياسر الحزيمي",
        "category": "takhallaq",
        "duration": "9:35"
      },
      {
        "id": "5WB0DQBPUtE",
        "title": "تخلّق .. قريباً",
        "category": "takhallaq",
        "duration": "1:13"
      },
      {
        "id": "IqoU7v2FObw",
        "title": "برنامج رسائل سلام",
        "category": "resael",
        "duration": "0:29"
      },
      {
        "id": "p06JOSN5ehI",
        "title": "البدايات | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:20"
      },
      {
        "id": "0Xj4o0mFhT4",
        "title": "حسن الظن بالله | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:18"
      },
      {
        "id": "1mTXzWV8DX0",
        "title": "الابتلاء | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:19"
      },
      {
        "id": "W_ywLSqSVlQ",
        "title": "الفقد | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:59"
      },
      {
        "id": "6N_AMqOOuiY",
        "title": "الخوف | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:56"
      },
      {
        "id": "rLOmk9Oy9nY",
        "title": "الإحباط | ياسر الحزيمي",
        "category": "resael",
        "duration": "4:06"
      },
      {
        "id": "yBFnWmQc6ng",
        "title": "التثبيط | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:56"
      },
      {
        "id": "8aN8AZGM1bs",
        "title": "فلسفة الخطأ | ياسر الحزيمي",
        "category": "resael",
        "duration": "4:10"
      },
      {
        "id": "aFTn0p62LdI",
        "title": "النهوض | ياسر الحزيمي",
        "category": "resael",
        "duration": "4:00"
      },
      {
        "id": "z-xgvHQjkTg",
        "title": "التغيير | ياسر الحزيمي",
        "category": "resael",
        "duration": "4:25"
      },
      {
        "id": "pGGqmYoWyMA",
        "title": "إيجابية | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:42"
      },
      {
        "id": "3dmDtoeOSpQ",
        "title": "الوقت | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:09"
      },
      {
        "id": "-2Zb05kgeWY",
        "title": "الطموح | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:11"
      },
      {
        "id": "vuTvHt8l24E",
        "title": "التوازن | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:06"
      },
      {
        "id": "1PwBy-TOfXA",
        "title": "طلب الكمال | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:59"
      },
      {
        "id": "nRtTpIbQ5ZQ",
        "title": "الصلابة | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:34"
      },
      {
        "id": "J3yAgX74ERM",
        "title": "الرضا | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:13"
      },
      {
        "id": "kQP0p6DGHiU",
        "title": "تقبل الذات | ياسر الحزيمي",
        "category": "resael",
        "duration": "4:21"
      },
      {
        "id": "G8-P2z1B8s8",
        "title": "الثقة | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:08"
      },
      {
        "id": "0wtrwT6TYQk",
        "title": "التفاؤل | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:22"
      },
      {
        "id": "-F3QhwDJc7c",
        "title": "التأمل | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:03"
      },
      {
        "id": "qO96zJowewY",
        "title": "القناعة | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:52"
      },
      {
        "id": "zKdccEniKos",
        "title": "التسامح | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:39"
      },
      {
        "id": "SHrp-SgG6y8",
        "title": "النصيحة | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:43"
      },
      {
        "id": "M7pIvn2ztfw",
        "title": "التواضع | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:31"
      },
      {
        "id": "Ufz1CbqBBAs",
        "title": "الحلم | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:08"
      },
      {
        "id": "DIG-TW-igU8",
        "title": "الصدق | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:28"
      },
      {
        "id": "oLu3_n37SEU",
        "title": "التأثير | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:27"
      },
      {
        "id": "hGK5xwFTNVE",
        "title": "التعايش | ياسر الحزيمي",
        "category": "resael",
        "duration": "2:33"
      },
      {
        "id": "5BavIcg2yRw",
        "title": "العطاء | ياسر الحزيمي",
        "category": "resael",
        "duration": "3:19"
      },
      {
        "id": "9j2j3zzZtAs",
        "title": "فلوسي وفلوسك | الميثاق الغليظ | الحلقة (١)",
        "category": "mithaq",
        "duration": "4:15"
      },
      {
        "id": "XYd2T5aGIFQ",
        "title": "الزواج الوردي | الميثاق الغليظ | الحلقة (٢)",
        "category": "mithaq",
        "duration": "3:04"
      },
      {
        "id": "yDxPZ0Cd9Lg",
        "title": "القوامة أم شيء جديد على الكون ؟ | الميثاق الغليظ | الحلقة (٣)",
        "category": "mithaq",
        "duration": "5:55"
      },
      {
        "id": "PgI8AgCCar0",
        "title": "أبغى حقوقي | الميثاق الغليظ | الحلقة (٤)",
        "category": "mithaq",
        "duration": "4:13"
      },
      {
        "id": "JVuVU8a4D_k",
        "title": "حكمة بستان | الميثاق الغليظ | الحلقة (٥)",
        "category": "mithaq",
        "duration": "3:09"
      },
      {
        "id": "Cz-bd_kYc0w",
        "title": "ندوة فيزيائية بعنوان الموقف العلمي من الطاقة والروحانيين | برنامج طوق",
        "category": "tadreeb",
        "duration": "2:31:11"
      },
      {
        "id": "zVuKr1Z_cbM",
        "title": "١٧- إدارة الذات | ياسر الحزيمي مع رائد العيد",
        "category": "tadreeb",
        "duration": "1:18:16"
      },
      {
        "id": "Og2ADDCgYfk",
        "title": "ندوة بعنوان: رؤية نفسية للممارسات النفسية الروحانية الشرقية | برنامج طوق",
        "category": "tadreeb",
        "duration": "2:57:03"
      },
      {
        "id": "OX9YLEKj2mo",
        "title": "التخطيط رؤية مختلفة|| مع ياسر الحزيمي",
        "category": "khotwa",
        "duration": "16:10"
      },
      {
        "id": "1kBXeF8m-Zo",
        "title": "الهدايا السامة | ياسر الحزيمي",
        "category": "khotwa",
        "duration": "4:59"
      },
      {
        "id": "W4RzmYjMCZU",
        "title": "أين موقعك الآن ؟ || 🎙مع ياسر الحزيمي",
        "category": "khotwa",
        "duration": "2:17"
      },
      {
        "id": "IlYerB-a1c4",
        "title": "ارفع رأسك أنت سعودي .. 🇸🇦",
        "category": "channel",
        "duration": "9:18"
      }
    ]
  },
  "bader-saleh": {
    "channelName": "برنامج بدر اليوتيوبي BadersShow",
    "channelHandle": "badersshow",
    "channelUrl": "https://www.youtube.com/@badersshow",
    "sectionTitle": "برامجه وحلقاته على يوتيوب",
    "categories": [
      {
        "key": "s1",
        "label": "BadersShow — الموسم ١ (16)"
      },
      {
        "key": "s2",
        "label": "BadersShow — الموسم ٢ (9)"
      },
      {
        "key": "layla",
        "label": "الليلة مع بدر صالح (30)"
      },
      {
        "key": "eysh",
        "label": "إيش اللي EyshElly (30)"
      },
      {
        "key": "other",
        "label": "حلقات متنوعة (17)"
      }
    ],
    "videos": [
      {
        "id": "o0lBv6BQ-50",
        "title": "BadersShow | الحلقة الأولى | نقد، مو حش",
        "category": "s1",
        "duration": "24:12"
      },
      {
        "id": "DsuzwhJgVBg",
        "title": "BadersShow | الحلقة الثالثة | جمال الكليجا",
        "category": "s1",
        "duration": "21:12"
      },
      {
        "id": "Tml33A2ctz0",
        "title": "BadersShow | الحلقة الرابعة | الناس أذواق",
        "category": "s1",
        "duration": "23:38"
      },
      {
        "id": "KjAUVKvVhts",
        "title": "BadersShow | الحلقة الخامسة | ليش نتفلكس",
        "category": "s1",
        "duration": "23:31"
      },
      {
        "id": "gMN20qsPHZ0",
        "title": "BadersShow | الحلقة السابعة | الكورة الجديدة",
        "category": "s1",
        "duration": "24:26"
      },
      {
        "id": "VByCaPWTQ20",
        "title": "BadersShow | الحلقة الثامنة | ساعدني أصدقك",
        "category": "s1",
        "duration": "24:48"
      },
      {
        "id": "ijtNER0przY",
        "title": "BadersShow | الحلقة التاسعة | أنا هنا",
        "category": "s1",
        "duration": "26:50"
      },
      {
        "id": "vmlmgRkG4xg",
        "title": "BadersShow | الحلقة الثانية عشر|  موسم الميمز",
        "category": "s1",
        "duration": "11:44"
      },
      {
        "id": "slgqeP8v9LM",
        "title": "BadersShow | الحلقة الثالثة عشر| راس جديد",
        "category": "s1",
        "duration": "12:27"
      },
      {
        "id": "dFTR6zvKyyI",
        "title": "BadersShow | الحلقة الرابعة عشر| ما أحارش أحد",
        "category": "s1",
        "duration": "13:39"
      },
      {
        "id": "VNxPZZ1uvDY",
        "title": "BadersShow | الحلقة الخامسة عشر- الدراما الرقمية",
        "category": "s1",
        "duration": "31:36"
      },
      {
        "id": "gr8q3tsaq1g",
        "title": "BadersShow |  الحلقة السابعة عشر- ملخص رمضان",
        "category": "s1",
        "duration": "17:07"
      },
      {
        "id": "WLL2dkRagCY",
        "title": "BadersShow |  الحلقة الثامنة عشر- تضامن غبي",
        "category": "s1",
        "duration": "13:02"
      },
      {
        "id": "Chy4Sk1iVHg",
        "title": "BadersShow |  الحلقة التاسعة عشر- التدفق الترفيهي",
        "category": "s1",
        "duration": "17:42"
      },
      {
        "id": "EPF74FvPSwY",
        "title": "BadersShow |  الحلقة العشرون - طلاق ترند",
        "category": "s1",
        "duration": "20:44"
      },
      {
        "id": "peJ4NvX1di0",
        "title": "BadersShow |  الحلقة الحادية والعشرون - الفن التجاري",
        "category": "s1",
        "duration": "36:53"
      },
      {
        "id": "GzWX-4sZNRA",
        "title": "BadersShow | الموسم الثاني | ٢٠١| كوميديا رمضانية",
        "category": "s2",
        "duration": "19:43"
      },
      {
        "id": "nFvIN0-MHV0",
        "title": "BadersShow | الموسم الثاني | ٢٠٢| كشكول ١",
        "category": "s2",
        "duration": "16:55"
      },
      {
        "id": "SKvGIipCV_Y",
        "title": "BadersShow | الموسم الثاني | ٢٠٣| كشكول ٢",
        "category": "s2",
        "duration": "17:26"
      },
      {
        "id": "S9HSBee_K_U",
        "title": "BadersShow | الموسم الثاني | ٢٠٤| كشكول ٣",
        "category": "s2",
        "duration": "21:00"
      },
      {
        "id": "R0SdERnu0Ug",
        "title": "!! بالله عليك تبطل رقص",
        "category": "s2",
        "duration": "27:16"
      },
      {
        "id": "kGmBR-0QYCU",
        "title": "BadersShow | الموسم الثاني | ٢٠٦| أسوأ١٠ أشياء في الانترنت",
        "category": "s2",
        "duration": "31:32"
      },
      {
        "id": "jx00jq5p7uM",
        "title": "BadersShow | كشكول ٥ l ذهبت مع الماء",
        "category": "s2",
        "duration": "20:22"
      },
      {
        "id": "RdkehPqBIRs",
        "title": "توكو تاكا | كشكول ٦",
        "category": "s2",
        "duration": "20:16"
      },
      {
        "id": "PMdp17uzmdM",
        "title": "أغرب  ١٠ شخصيات في تيك توك | حلقة ٢٠٨",
        "category": "s2",
        "duration": "34:48"
      },
      {
        "id": "IKeZo1ZxYvw",
        "title": "ما سأل سيف شاهين",
        "category": "layla",
        "duration": "2:26"
      },
      {
        "id": "mst2ZcC2u3w",
        "title": "بدر صالح يقوم بتحدي #مي_وملح ويتحدى نخبة من النجوم",
        "category": "layla",
        "duration": "6:03"
      },
      {
        "id": "_pUMleUZzLU",
        "title": "بدر صالح يضع نصير شمة فى تحدي صعب .. فماذا فعل !",
        "category": "layla",
        "duration": "6:31"
      },
      {
        "id": "Gn1Zd7kLqVY",
        "title": "#كلمة_راس من هو عازف العود العراقي نصير شمة !",
        "category": "layla",
        "duration": "1:00"
      },
      {
        "id": "lHSy-rjGbeU",
        "title": "باتمان يقتحم ستوديو الليلة مع بدر .. شاهد ماذا فعل بدر صالح",
        "category": "layla",
        "duration": "4:07"
      },
      {
        "id": "JXnpTrjZ65Q",
        "title": "نصير شمة - عالم بلا خوف",
        "category": "layla",
        "duration": "3:03"
      },
      {
        "id": "CKFLxCZbWkY",
        "title": "إضحك مع ديما وتايا في لعبة همسة",
        "category": "layla",
        "duration": "5:05"
      },
      {
        "id": "8bgnT3NL2u0",
        "title": "كيف يقيم أبو قحطن الطعام",
        "category": "layla",
        "duration": "4:10"
      },
      {
        "id": "-vCTaz6wAiE",
        "title": "بدر صالح يختبر حاسة التذوق لـ أبوقحطن صاحب اللسان الذهبي",
        "category": "layla",
        "duration": "3:33"
      },
      {
        "id": "tV58ZXWYi_Y",
        "title": "شاهد فرقة جيتاناي الموسيقية وأغنية فوق النخل",
        "category": "layla",
        "duration": "2:47"
      },
      {
        "id": "j7c_IDIOJFI",
        "title": "مقطع غنائي للمطربة حنان رضا من أغنية سمو عليه فى الليلة مع بدر",
        "category": "layla",
        "duration": "1:58"
      },
      {
        "id": "ameuL_gL87w",
        "title": "ساعد بدر صالح وخمن أسم الحركة التى يقوم بها فارس أحمدي",
        "category": "layla",
        "duration": "3:08"
      },
      {
        "id": "oXR_P8mmXW8",
        "title": "شاهد لقاء الفنانة البحرينية شيلاء سبت فى الليلة مع بدر",
        "category": "layla",
        "duration": "10:10"
      },
      {
        "id": "VPTMjfXmWVU",
        "title": "#اسأل_بدر هل يمكنك تحدي بدر صالح فى هذه الجملة",
        "category": "layla",
        "duration": "5:14"
      },
      {
        "id": "bSbf3aRJsB0",
        "title": "فاصل من الكوميديا بين ريماس منصور وزارا البلوشي فى هذه اللعبة",
        "category": "layla",
        "duration": "6:19"
      },
      {
        "id": "qqdvgu0Tz98",
        "title": "شاهد كوميديا لعبة أيوة / لا مع عصام كاريكا وبدر صالح",
        "category": "layla",
        "duration": "6:45"
      },
      {
        "id": "Y0ZxmcRkJ1Q",
        "title": "شاهد لقاء الفنانة الخليجية خفيفة الظل ريماس منصور فى الليلة مع بدر",
        "category": "layla",
        "duration": "5:12"
      },
      {
        "id": "uf3_WJB_BKw",
        "title": "شاهد لقاء الفنان المصري عصام كاريكا فى الليلة مع بدر",
        "category": "layla",
        "duration": "7:50"
      },
      {
        "id": "c1Zly0LcrvE",
        "title": "بدر صالح يتقمص دور الحكم فى الصلح بين ريماس منصور و زارا البلوشي",
        "category": "layla",
        "duration": "11:14"
      },
      {
        "id": "QNKjA7B_aS4",
        "title": "هتون قاضي تكشف لبدر الشريحة المستهدفة من برنامجها",
        "category": "layla",
        "duration": "6:58"
      },
      {
        "id": "dyG3s9gOCqg",
        "title": "بدر صالح يختبر قوة الحبال الصوتية لـ يعقوب شاهين \"نجم Arab idol\"!",
        "category": "layla",
        "duration": "11:07"
      },
      {
        "id": "eEQgjacpHyA",
        "title": "شاهد لقاء الشاعر خالد المريخي فى الليلة مع بدر",
        "category": "layla",
        "duration": "9:15"
      },
      {
        "id": "xbqBZnqbaVc",
        "title": "يعقوب شاهين وأغنية سلم عليها ياهوى للمطرب ملحم بركات",
        "category": "layla",
        "duration": "2:58"
      },
      {
        "id": "HGPPpbe2BOE",
        "title": "بدر صالح يقدم البرنامج بالبيجاما فما هو السبب !",
        "category": "layla",
        "duration": "1:52"
      },
      {
        "id": "iq3J-J1lZYA",
        "title": "شاهد لقاء يعقوب شاهين الفائز بلقب Arab idol فى الليلة مع بدر",
        "category": "layla",
        "duration": "7:51"
      },
      {
        "id": "7n0NlYju9sQ",
        "title": "أهداء خاص من يعقوب شاهين \"نجم Arab idol\" لكل أم",
        "category": "layla",
        "duration": "1:54"
      },
      {
        "id": "j6t3uL6Y4cI",
        "title": "يعقوب شاهين يغني لحسين الجسمي غرقان",
        "category": "layla",
        "duration": "1:26"
      },
      {
        "id": "ISKHCuUJ_Go",
        "title": "#كلمة_راس من هو يعقوب شاهين الحاصل على لقب أراب آيدول",
        "category": "layla",
        "duration": "1:29"
      },
      {
        "id": "g30qZwz365o",
        "title": "شاهد لقاء نجم الهيب هوب بيغ هاس فى الليلة مع بدر",
        "category": "layla",
        "duration": "11:42"
      },
      {
        "id": "KJh6Tk_KeLI",
        "title": "#كلمة_راس تعرف على نجم الهيب هوب بيغ هاس فى أقل من دقيقة",
        "category": "layla",
        "duration": "1:37"
      },
      {
        "id": "my5QR_qkD-I",
        "title": "EyshElly 12   #ايش اللي ١٢   خلف كواليس #اللهم اني صائم",
        "category": "eysh",
        "duration": "6:47"
      },
      {
        "id": "iBhHyPqNH2A",
        "title": "@EyshElly 11   #ايش اللي ١١   #اللهم اني صائم",
        "category": "eysh",
        "duration": "10:03"
      },
      {
        "id": "2T2PwP-NDrg",
        "title": "@EyshElly 10   #ايش اللي ١٠   #اللهم اني صائم",
        "category": "eysh",
        "duration": "12:27"
      },
      {
        "id": "6Sub4cSpJ2g",
        "title": "@EyshElly   #ايش اللي    #اللهم اني صائم ٩",
        "category": "eysh",
        "duration": "9:33"
      },
      {
        "id": "BQ9Fs3046SY",
        "title": "ايش اللي   اللهم اني صائم 7 Eysh Elly",
        "category": "eysh",
        "duration": "10:15"
      },
      {
        "id": "JJlGC3aPp9c",
        "title": "ايش اللي   اللهم اني صائم 6 Eysh Elly",
        "category": "eysh",
        "duration": "8:01"
      },
      {
        "id": "U_z4ypyluPM",
        "title": "Eysh Elly 5 ايش اللي   اللهم اني صائم",
        "category": "eysh",
        "duration": "7:58"
      },
      {
        "id": "B82esMIY_F0",
        "title": "#ايش اللي   #الأخيرة   @EyshElly",
        "category": "eysh",
        "duration": "9:26"
      },
      {
        "id": "1W7pS6nRdYE",
        "title": "#ايش اللي   #بحب اختك   505 @EyshElly",
        "category": "eysh",
        "duration": "11:26"
      },
      {
        "id": "fezPvwzZCAA",
        "title": "#ايش اللي   #جنو نطو   510 @EyshElly",
        "category": "eysh",
        "duration": "14:41"
      },
      {
        "id": "Wj_FMzqAd3Q",
        "title": "#ايش اللي   #رابطة الديوك   511 @EyshElly",
        "category": "eysh",
        "duration": "13:48"
      },
      {
        "id": "kIQUscc1tMk",
        "title": "#ايش اللي   #قاديها   509 @EyshElly",
        "category": "eysh",
        "duration": "17:36"
      },
      {
        "id": "3exm574dtio",
        "title": "#ايش اللي   #نينجا يا ولدي   508 @EyshElly",
        "category": "eysh",
        "duration": "15:41"
      },
      {
        "id": "3grpggFzneM",
        "title": "#ايش اللي   #انت كلب   504 @EyshElly",
        "category": "eysh",
        "duration": "12:08"
      },
      {
        "id": "rOoc9aRoz1o",
        "title": "#ايش اللي   #خورشيد   503 @EyshElly",
        "category": "eysh",
        "duration": "14:12"
      },
      {
        "id": "t8mfR3wEEsE",
        "title": "#ايش اللي  502 @EyshElly",
        "category": "eysh",
        "duration": "10:36"
      },
      {
        "id": "8aic-T2Jezc",
        "title": "#ايش اللي   #ببينو   501 @EyshElly",
        "category": "eysh",
        "duration": "10:06"
      },
      {
        "id": "qpN_GGg60LM",
        "title": "ايش اللي   تشويقة الموسم الخامس",
        "category": "eysh",
        "duration": "1:40"
      },
      {
        "id": "0e6wxja_zfI",
        "title": "@EyshElly 412   #ايش اللي   #الاخيرة",
        "category": "eysh",
        "duration": "11:17"
      },
      {
        "id": "1j543KqOAaM",
        "title": "@EyshElly 411   #ايش اللي   #الملغوص",
        "category": "eysh",
        "duration": "11:02"
      },
      {
        "id": "Npwl4t6KB8U",
        "title": "@EyshElly 410   #ايش اللي   #المزعج",
        "category": "eysh",
        "duration": "14:09"
      },
      {
        "id": "cVLRTImLFDw",
        "title": "@EyshElly 409   #ايش اللي   #حفر ومطبات",
        "category": "eysh",
        "duration": "11:00"
      },
      {
        "id": "vE5CVRqwzH4",
        "title": "@EyshElly 408   #ايش اللي   #التهيؤ",
        "category": "eysh",
        "duration": "11:50"
      },
      {
        "id": "Bkp7B7U1U-4",
        "title": "@EyshElly 407   #ايش اللي   #التسليك",
        "category": "eysh",
        "duration": "12:32"
      },
      {
        "id": "LgJR0QFPv4I",
        "title": "@EyshElly 406  #ايش اللي   #المشوق",
        "category": "eysh",
        "duration": "10:08"
      },
      {
        "id": "MFvPsYEK8Mg",
        "title": "@EyshElly 405   #ايش اللي   #النفسية",
        "category": "eysh",
        "duration": "7:16"
      },
      {
        "id": "JU3Nzib4J54",
        "title": "@EyshElly 404   #الأنا   #ايش اللي",
        "category": "eysh",
        "duration": "5:52"
      },
      {
        "id": "E0fLzS3j8z8",
        "title": "@EyshElly 402   #التصريف   #ايش اللي",
        "category": "eysh",
        "duration": "9:15"
      },
      {
        "id": "TgXTGqUTuLI",
        "title": "@EyshElly 403   #الفضيحة   #ايش اللي",
        "category": "eysh",
        "duration": "6:22"
      },
      {
        "id": "cKouNfXRmIY",
        "title": "@EyshElly 401   #الاتكاليين   #ايش اللي",
        "category": "eysh",
        "duration": "7:22"
      },
      {
        "id": "vbZERYp8IQI",
        "title": "كلام من القلب بس متأخر شوية ..",
        "category": "other",
        "duration": "9:26"
      },
      {
        "id": "ZlQs7XMyMbg",
        "title": "دراسة فوضى | الصحة في الإنترنت",
        "category": "other",
        "duration": "33:27"
      },
      {
        "id": "xzDtYdPHyrw",
        "title": "الرد على بعض الإشاعات (كلام من القلب)",
        "category": "other",
        "duration": "19:12"
      },
      {
        "id": "M5_tkZV5iuc",
        "title": "Top 5 | أكثر مقابلات أثارت الجدل",
        "category": "other",
        "duration": "35:14"
      },
      {
        "id": "PrtO-5Cd1A8",
        "title": "Top 5 | أهم لحظات رمضان ٢٠٢٦",
        "category": "other",
        "duration": "23:10"
      },
      {
        "id": "9jJPSvnIq0A",
        "title": "أغرب ١٠ شخصيات في الإنترنت",
        "category": "other",
        "duration": "33:41"
      },
      {
        "id": "HeKo5SSf66M",
        "title": "دراسة فوضى | ماذا يحدث في عالم الراب",
        "category": "other",
        "duration": "22:50"
      },
      {
        "id": "OJinDnUNO2w",
        "title": "أنا مريض اذاً أنا معذور (كلام من القلب)",
        "category": "other",
        "duration": "12:16"
      },
      {
        "id": "HD_7O7x6YRE",
        "title": "اكثر ١٠ ترندات ازعجت الشياب في ٢٠٢٥",
        "category": "other",
        "duration": "29:03"
      },
      {
        "id": "SYYfqrtEVkg",
        "title": "كلام من القلب الجزء الثاني",
        "category": "other",
        "duration": "11:13"
      },
      {
        "id": "bSZcWe8v5n4",
        "title": "كلام من القلب",
        "category": "other",
        "duration": "9:11"
      },
      {
        "id": "C0Z-IoW4gN8",
        "title": "عودة برامج تلفزيون الواقع",
        "category": "other",
        "duration": "37:22"
      },
      {
        "id": "zBdYAmLe78k",
        "title": "اهم لحظات رمضان TOP 10",
        "category": "other",
        "duration": "43:18"
      },
      {
        "id": "OGOmsfCNgjI",
        "title": "أغرب اعلانات في رمضان TOP 10",
        "category": "other",
        "duration": "28:52"
      },
      {
        "id": "-ObuSBVuBUE",
        "title": "عشرة اسباب ليش ماحب تيكتوك TOP 10",
        "category": "other",
        "duration": "33:00"
      },
      {
        "id": "BaZ0pPlSrfk",
        "title": "اكثر اشياء مانبغى نشوفها في رمضان ٢٠٢٥  TOP 10",
        "category": "other",
        "duration": "33:25"
      },
      {
        "id": "AI5czDAoz3s",
        "title": "BadersShow |  حلقة خاصة - PUBG Mobile",
        "category": "other",
        "duration": "22:26"
      }
    ]
  },
  "mashhoor-aldubayan": {
    "channelName": "مشهور الدبيان — dubayan",
    "channelHandle": "dubayan",
    "channelUrl": "https://www.youtube.com/@dubayan",
    "sectionTitle": "فيديوهاته على يوتيوب",
    "categories": [
      {
        "key": "show",
        "label": "برنامج مشهور ولقاءات (8)"
      }
    ],
    "videos": [
      {
        "id": "Zpkf5WTpf-o",
        "title": "وش أصعب عقد ممكن توقّعه في حياتك؟ #برنامج_مشهور",
        "category": "show",
        "duration": "2:30"
      },
      {
        "id": "n_jHbPPycOs",
        "title": "البرنامج الجديد … الجديد؟ 😁",
        "category": "show",
        "duration": "0:47"
      },
      {
        "id": "OiYG5n5tFFE",
        "title": "بدال ما تعتمد على الواسطات، كيف تصير انت الواسطة؟",
        "category": "show",
        "duration": "4:22"
      },
      {
        "id": "K01GqMR64PU",
        "title": "البرنامج الجديد",
        "category": "show",
        "duration": "2:19"
      },
      {
        "id": "thczeUaWdfE",
        "title": "ليش كملت بكالوريوس بعد اكثر من ١٠ سنوات دبلوم",
        "category": "show",
        "duration": "6:30"
      },
      {
        "id": "l3cB407o8-A",
        "title": "هل تطبيق كلوب هاوس يهدد مستقبل البودكاست؟",
        "category": "show",
        "duration": "4:52"
      },
      {
        "id": "cXetBCa3zBE",
        "title": "كيف نزلت وزني بدون تعب - #سناب",
        "category": "show",
        "duration": "5:55"
      },
      {
        "id": "WOgmL3wXQ8Y",
        "title": "كل شي تحتاج تعرفه عن السفر لجزر المالديف - #سناب_دبيان",
        "category": "show",
        "duration": "2:29"
      }
    ]
  },
  "khaled-almuneef": {
    "channelName": "د. خالد المنيف — وصفات إيجابية",
    "channelHandle": "قناةوصفاتإيجابيةمعخالدالمنيف",
    "channelUrl": "https://www.youtube.com/channel/UCSYEIxbGAX2xJjSQNVOq8Lg",
    "sectionTitle": "برامجه ومحاضراته على يوتيوب",
    "categories": [
      {
        "key": "booh",
        "label": "برنامج بوح البكور (26)"
      },
      {
        "key": "lectures",
        "label": "محاضرات (5)"
      },
      {
        "key": "meetings",
        "label": "لقاءات (4)"
      },
      {
        "key": "quotes",
        "label": "مقتطفات معرفية (5)"
      },
      {
        "key": "other",
        "label": "وصفات إيجابية (30)"
      }
    ],
    "videos": [
      {
        "id": "f141TUGNnME",
        "title": "بوح البكور -  أجمل قوانين الحياة",
        "category": "booh",
        "duration": "2:15"
      },
      {
        "id": "OfXMlDvfdRI",
        "title": "بوح البكور - كبرنا !",
        "category": "booh",
        "duration": "2:00"
      },
      {
        "id": "jXVPycrXOfg",
        "title": "بوح البكور  - 4 أشياء تجلب الفشل؟",
        "category": "booh",
        "duration": "2:13"
      },
      {
        "id": "r9EyKYmXLhU",
        "title": "بوح البكور - هل أنت ايجابي ؟",
        "category": "booh",
        "duration": "2:04"
      },
      {
        "id": "xrI4fcXWgxQ",
        "title": "بوح البكور - نصائح في اكتساب العادات الحسنة",
        "category": "booh",
        "duration": "2:30"
      },
      {
        "id": "3CPT521-DMM",
        "title": "بوح البكور -  9 عادات مهمة للأشخاص الناجحين",
        "category": "booh",
        "duration": "3:18"
      },
      {
        "id": "RewKlHuWjJs",
        "title": "بوح البكور - الاعتذار!",
        "category": "booh",
        "duration": "1:47"
      },
      {
        "id": "aJ34agkYYeo",
        "title": "بوح البكور - الانضباط الذاتي",
        "category": "booh",
        "duration": "2:05"
      },
      {
        "id": "L1_CYVqa2io",
        "title": "بوح البكور - توسيع الخيارات",
        "category": "booh",
        "duration": "3:38"
      },
      {
        "id": "OVVLMS33eis",
        "title": "بوح البكور  - أهمية التفائل",
        "category": "booh",
        "duration": "2:04"
      },
      {
        "id": "wYwZjTxRrXg",
        "title": "بوح البكور - ماذا تعرف عن العطاء ؟",
        "category": "booh",
        "duration": "1:45"
      },
      {
        "id": "WOMy8LWQjVY",
        "title": "بوح البكور - قانون يكفيك للسعادة",
        "category": "booh",
        "duration": "2:03"
      },
      {
        "id": "T0Yo1nuV6ew",
        "title": "بوح البكور - الانسحاب الناجح",
        "category": "booh",
        "duration": "2:46"
      },
      {
        "id": "Q-k7_8-tgHY",
        "title": "بوح البكور - 6 قواعد لحياة أجمل!",
        "category": "booh",
        "duration": "2:38"
      },
      {
        "id": "EcYxf47CCkg",
        "title": "بوح البكور - الانصاف",
        "category": "booh",
        "duration": "1:55"
      },
      {
        "id": "Wc1oXo0oi4o",
        "title": "بوح البكور - أقسام الناس في التفكير ؟",
        "category": "booh",
        "duration": "1:33"
      },
      {
        "id": "cR7YRWVfqRQ",
        "title": "بوح البكور - الناجحون وسماتهم؟",
        "category": "booh",
        "duration": "1:54"
      },
      {
        "id": "1Ud2CHNOGQg",
        "title": "بوح البكور - مسكنات الأرواح",
        "category": "booh",
        "duration": "2:13"
      },
      {
        "id": "n4F1whbq0H8",
        "title": "بوح البكور - جبر خواطر المنكسرين",
        "category": "booh",
        "duration": "1:57"
      },
      {
        "id": "cH1GjLg9d2s",
        "title": "بوح البكور - ماذا تعرف عن الحب؟",
        "category": "booh",
        "duration": "1:42"
      },
      {
        "id": "l4U95fJYuwY",
        "title": "بوح البكور - الفرق بين العيش والحياة؟",
        "category": "booh",
        "duration": "1:30"
      },
      {
        "id": "D9o114rlNdQ",
        "title": "بوح البكور - قوانين للبيت السعيد",
        "category": "booh",
        "duration": "4:17"
      },
      {
        "id": "WcZ_4K1Uqhw",
        "title": "بوح البكور - هل تعرف قصة هيلجا الفتاة الفيتنامية الثرية ؟",
        "category": "booh",
        "duration": "2:14"
      },
      {
        "id": "CMhznOCBXkg",
        "title": "بوح البكور - قانون الاستبدال",
        "category": "booh",
        "duration": "1:54"
      },
      {
        "id": "60DFpNhZ7K4",
        "title": "بوح البكور - 5 قوانين للسكينة و راحة البال",
        "category": "booh",
        "duration": "3:19"
      },
      {
        "id": "QJeIyaabqPg",
        "title": "بوح البكور -  الصبر ولطائفه",
        "category": "booh",
        "duration": "3:30"
      },
      {
        "id": "QF88dW9ufKk",
        "title": "الذكاء الإجتماعي - محاضرة مُلهمة للدكتور خالد المنيف",
        "category": "lectures",
        "duration": "26:07"
      },
      {
        "id": "07bA2zth5Yk",
        "title": "أمسية مُدهشة بعنوان \"أسلوب حل المشكلات الزوجية\" للدكتور خالد المنيف",
        "category": "lectures",
        "duration": "1:16:38"
      },
      {
        "id": "oEro_4kJPHg",
        "title": "إشراقات أسرية  مع د. خالد المنيف",
        "category": "lectures",
        "duration": "9:50"
      },
      {
        "id": "BskBkMJDr_w",
        "title": "التغيير لا يحدث مرة واحدة في الحياة ..! مع  د. خالد المنيف",
        "category": "lectures",
        "duration": "1:43:25"
      },
      {
        "id": "8cdXGEgsULg",
        "title": "أنت بعد ثمان سنوات؟ محاضرة ترفع الهمم - د. خالد المنيف",
        "category": "lectures",
        "duration": "54:29"
      },
      {
        "id": "7SR_byPO--o",
        "title": "هل السعادة مطلب انساني ؟ مع د. خالد المنيف",
        "category": "meetings",
        "duration": "1:01:14"
      },
      {
        "id": "EnNe6cbTVAE",
        "title": "\"الثقة بالنفس و الرهاب الاجتماعي \" حوار مفيد مع د. خالد المنيف",
        "category": "meetings",
        "duration": "53:23"
      },
      {
        "id": "WTurK0oqenw",
        "title": "أمسية جميلة مع خالد المنيف و أسامة العشماوي - برنامج أكثر من أسرة",
        "category": "meetings",
        "duration": "55:46"
      },
      {
        "id": "v-wv3qhlzHo",
        "title": "أهمية نشر ثقافة الفرح والايجابية في الحياة للدكتور خالد المنيف",
        "category": "meetings",
        "duration": "30:08"
      },
      {
        "id": "jM1ghtx5Ddk",
        "title": "الدكتور خالد المنيف يروي قصة فتى شجاع - جميلة",
        "category": "quotes",
        "duration": "1:10"
      },
      {
        "id": "JH1Ml2ksONM",
        "title": "أهمية الصورة الذهنية التي تحملها عن نفسك ؟ - د. خالد المنيف",
        "category": "quotes",
        "duration": "1:46"
      },
      {
        "id": "cT8wo_-O6Ac",
        "title": "استخدم فن المبادرة في استثمار حياتك .. مع د. خالد المنيف",
        "category": "quotes",
        "duration": "54:11"
      },
      {
        "id": "QA80PNeLusw",
        "title": "لمحة عن كتاب الدكتور خالد المنيف \" ولدت لتفوز \" ..",
        "category": "quotes",
        "duration": "1:02"
      },
      {
        "id": "cZM0FZ0VBFo",
        "title": "نبذة عن كتاب \"لون حياتك\" - تأليف د.خالد المنيف",
        "category": "quotes",
        "duration": "1:29"
      },
      {
        "id": "yhvTCYznh_0",
        "title": "صفات الشخصية الساذجة",
        "category": "other",
        "duration": "4:15"
      },
      {
        "id": "Vma1PnBNVbo",
        "title": "حتى تصبح شخص جيد .. ✨قاعدة من قواعد الحياة",
        "category": "other",
        "duration": "1:01"
      },
      {
        "id": "fUTL_G6j4HA",
        "title": "ما هي الهشاشة النفسية وطرق التغلب عليها",
        "category": "other",
        "duration": "4:24"
      },
      {
        "id": "snNRbKdcGGY",
        "title": "صباح الخير، يجب أن ترسم حدودا مع الاخرين و اعلم ان هذا يزيد من احترامك لذاتك   مهم جداً تستمعون لها",
        "category": "other",
        "duration": "3:28"
      },
      {
        "id": "2FlSTX3JauM",
        "title": "هل الايجابية تنافي الواقعية؟! #نصائح مهمة",
        "category": "other",
        "duration": "4:05"
      },
      {
        "id": "N64QK8F3vss",
        "title": "خالد المنيف 🌿اسلوب حياة🌿نصائح عن الحياة",
        "category": "other",
        "duration": "3:25"
      },
      {
        "id": "Q9ykrN_CufI",
        "title": "ذوقيات تصحيح الأخطاء",
        "category": "other",
        "duration": "2:02"
      },
      {
        "id": "b0XJxnBLbQo",
        "title": "قصة محمد ابن الزيات، للعظة والعبرة",
        "category": "other",
        "duration": "8:32"
      },
      {
        "id": "j1ATByFccWo",
        "title": "أنواع الأعمار! مقطع يهمك",
        "category": "other",
        "duration": "5:52"
      },
      {
        "id": "_df6h_bBkek",
        "title": "فن التجاهل",
        "category": "other",
        "duration": "5:32"
      },
      {
        "id": "Y9LCCBcTfS8",
        "title": "الحدود الشخصية !",
        "category": "other",
        "duration": "8:09"
      },
      {
        "id": "EdqGME8X8I4",
        "title": "لقاء مع الشيخ النابلسي، حيث الحكمة والفهم",
        "category": "other",
        "duration": "13:52"
      },
      {
        "id": "59p4uQnET5I",
        "title": "قانون الهدوء",
        "category": "other",
        "duration": "4:39"
      },
      {
        "id": "sR_Zw1D0DOU",
        "title": "الذكاء العاطفي  سر السعادة الزوجية",
        "category": "other",
        "duration": "4:19"
      },
      {
        "id": "um_kFXPj3dM",
        "title": "من رحلتي لزاكوباني#بولندا",
        "category": "other",
        "duration": "5:55"
      },
      {
        "id": "wqugGZRzka8",
        "title": "شخصية الغثيث",
        "category": "other",
        "duration": "2:24"
      },
      {
        "id": "Qj2dx-s6I9k",
        "title": "حال الأسر!",
        "category": "other",
        "duration": "2:38"
      },
      {
        "id": "JQKvQKaOzx0",
        "title": "الزعول !",
        "category": "other",
        "duration": "4:07"
      },
      {
        "id": "25ACk6FLob8",
        "title": "إتيكيت الخلافات الزوجية .. هام جدا للمتزوجين",
        "category": "other",
        "duration": "6:31"
      },
      {
        "id": "GhFy3dY8ftE",
        "title": "تنبيهات في فن إتخاذ القرار",
        "category": "other",
        "duration": "6:20"
      },
      {
        "id": "3NEMH38UD3w",
        "title": "خطوات مفيدة للسيطرة على الغضب",
        "category": "other",
        "duration": "4:24"
      },
      {
        "id": "P4Dh_-9mMzk",
        "title": "تنبيهات تربوية",
        "category": "other",
        "duration": "5:30"
      },
      {
        "id": "INd1F25vwqA",
        "title": "ماذا يريد الرجل من المرأة؟ نصائح تهم كل زوجة",
        "category": "other",
        "duration": "7:56"
      },
      {
        "id": "SNdUR-wppPQ",
        "title": "خمسة مصادر للمشاعر السلبية",
        "category": "other",
        "duration": "3:39"
      },
      {
        "id": "xDe6CGTrSWU",
        "title": "إتيكيت الحديث",
        "category": "other",
        "duration": "6:30"
      },
      {
        "id": "ulK8H42nI1M",
        "title": "هل تريدين أن تكوني قوية الشخصية؟",
        "category": "other",
        "duration": "6:53"
      },
      {
        "id": "xJrXqiJ12bI",
        "title": "ثلاث مسائل هامة في التعامل مع المشكلات",
        "category": "other",
        "duration": "2:38"
      },
      {
        "id": "g3Z9X34vEG0",
        "title": "قبل أن تقرر ؛ تأمل !",
        "category": "other",
        "duration": "3:38"
      },
      {
        "id": "rlYLt0lEfy0",
        "title": "لا تقف على خط التماس",
        "category": "other",
        "duration": "2:49"
      },
      {
        "id": "NK0RoW0k6ZM",
        "title": "متلازمة المربع الناقص",
        "category": "other",
        "duration": "4:22"
      }
    ]
  },
  "saja-aljulaud": {
    "channelName": "Saja | سجى الجلعود",
    "channelHandle": "SajaAljulaud",
    "channelUrl": "https://www.youtube.com/@SajaAljulaud",
    "sectionTitle": "دورة Security+ وحلقاتها على يوتيوب",
    "categories": [
      {
        "key": "secplus",
        "label": "Security+ باللغة العربية (6)"
      }
    ],
    "videos": [
      {
        "id": "0Z2ZT5b8r0U",
        "title": "(باللغة العربية (المقدمة Security+  كورس كامل",
        "category": "secplus",
        "duration": "2:12"
      },
      {
        "id": "00BkDsiYHk0",
        "title": "الجزء الثاني- الهندسة الاجتماعية - (Security+ باللغة العربية)",
        "category": "secplus",
        "duration": "3:13"
      },
      {
        "id": "mKrF2CpYBn4",
        "title": "الجزء الرابع- أنواع مؤشرات الهجوم - (Security+ باللغة العربية)",
        "category": "secplus",
        "duration": "8:01"
      },
      {
        "id": "KDRDEMuMEIw",
        "title": "الجزء الخامس- أنواع مؤشرات الهجوم - (Security+ باللغة العربية)",
        "category": "secplus",
        "duration": "5:09"
      },
      {
        "id": "dD3f8wp2vAQ",
        "title": "الجزء الثالث- الهندسة الاجتماعية - (Security+ باللغة العربية)",
        "category": "secplus",
        "duration": "3:25"
      },
      {
        "id": "sgreS1Zsohc",
        "title": "الجزء الأول- الهندسه الاجتماعية (Security+ باللغة العربية)",
        "category": "secplus",
        "duration": "3:15"
      }
    ]
  },
  "ahmed-abdelmoneim": {
    "channelName": "هدى للناس — د. أحمد عبد المنعم",
    "channelHandle": "huda_lennas",
    "channelUrl": "https://www.youtube.com/@huda_lennas",
    "sectionTitle": "حلقات برنامج هدى للناس على يوتيوب",
    "categories": [
      {
        "key": "huda",
        "label": "برنامج هدى للناس (61)"
      }
    ],
    "videos": [
      {
        "id": "U_BAOVorAnQ",
        "title": "01 فكرة برنامج هدى للناس | تبسيط القرآن لهداية الناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "12:43"
      },
      {
        "id": "rxg2d7ZUNR4",
        "title": "02 تفسير سورة الفاتحة | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "30:50"
      },
      {
        "id": "ezcR7kL-1SY",
        "title": "03 تفسير سورة الحجرات (1) | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "43:08"
      },
      {
        "id": "YND-3G_xNAc",
        "title": "04 تفسير سورة الحجرات (2) | برنامج هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "32:42"
      },
      {
        "id": "VGoX7TLwLRA",
        "title": "05 تفسير سورة ق (1) | تخاطب وتحاصر المعرضين حتى يتوبوا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:22"
      },
      {
        "id": "wOy7fmfAuPo",
        "title": "06 تفسير سورة ق (2) تخاطب وتحاصر المعرضين حتى يتوبوا | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "38:08"
      },
      {
        "id": "UB6yjJwHzxQ",
        "title": "07 تفسير سورة الذاريات (1) تعالج الشكوك بداخلك | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "39:23"
      },
      {
        "id": "yQYmFZW-oI4",
        "title": "08 تفسير سورة الذاريات (2) تعالج الشكوك بداخلك | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "36:44"
      },
      {
        "id": "f6rmeGrfal0",
        "title": "09 تفسير سورة الطور (1) كاد قلبي أن يطير | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "36:26"
      },
      {
        "id": "-0-AqhQKAPY",
        "title": "10 تفسير سورة الطور (2) كاد قلبي أن يطير | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:43"
      },
      {
        "id": "qVkhpVFULj4",
        "title": "11 تفسير سورة النجم (1) سجد المشركون لما سمعوها | هدى للناس مع  د  أحمد عبد المنعم",
        "category": "huda",
        "duration": "39:36"
      },
      {
        "id": "HCLJRBqu5xs",
        "title": "12 تفسير سورة النجم (2) سجد المشركون لما سمعوها | هدى للناس مع د أحمد عبد المنعم",
        "category": "huda",
        "duration": "33:00"
      },
      {
        "id": "NNDf9_9Twok",
        "title": "13 تفسير سورة القمر (1) فهل من مُدّكر | هدى للناس د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:56"
      },
      {
        "id": "hJ2XwmQUlLU",
        "title": "14 تفسير سورة القمر (2) فهل من مُدّكر | هدى للناس مع د أحمد عبد المنعم",
        "category": "huda",
        "duration": "32:29"
      },
      {
        "id": "GgcH6fwgQcY",
        "title": "15 تفسير سورة الرحمن (1) | فبأي آلاء ربكما تكذبان | د. احمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "41:18"
      },
      {
        "id": "P1tnJZZZm4M",
        "title": "16 تفسير سورة الرحمن (2) | فبأي آلاء ربكما تكذبان | د. احمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "35:22"
      },
      {
        "id": "wnCVuzRIOjQ",
        "title": "17 تفسير سورة الواقعة (1) خافضة رافعة | د. أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "41:02"
      },
      {
        "id": "Mbo2LvfssfQ",
        "title": "18 تفسير سورة الواقعة (2) خافضة رافعة | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "32:33"
      },
      {
        "id": "WrWJgHwhvls",
        "title": "19 استراحة 🍀 | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "21:20"
      },
      {
        "id": "QTLjAo0ZRMU",
        "title": "20 تفسير سورة الحديد (1) ألم يأنِ للذين آمنوا أن تخشع قلوبهم | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "42:41"
      },
      {
        "id": "ckoec8cPsbU",
        "title": "21 تفسير سورة الحديد (2) ألم يأنِ للذين آمنوا أن تخشع قلوبهم | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "33:10"
      },
      {
        "id": "C0js_7U93DA",
        "title": "22 تفسير سورة الحديد (3) ألم يأنِ للذين آمنوا أن تخشع قلوبهم | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "38:04"
      },
      {
        "id": "xMFQjnS8jvA",
        "title": "23 مقدمة عن السور المدنية | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "34:08"
      },
      {
        "id": "42aMGk2o2gk",
        "title": "24 تفسير سورة المجادلة (1) قد سمع الله | هدى للناس | د. أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:03"
      },
      {
        "id": "tpn2B0n9uwo",
        "title": "25 تفسير سورة المجادلة (2) قد سمع الله | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "37:40"
      },
      {
        "id": "OGy3hyZTVj4",
        "title": "26 تفسير سورة الحشر (1) سورة بني النضير | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:39"
      },
      {
        "id": "b_pa3xLGc9I",
        "title": "27 تفسير سورة الحشر (2) سورة بني النضير | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "43:18"
      },
      {
        "id": "rmWnwiYxkHY",
        "title": "28 تفسير سورة الحشر (3) سورة بني النضير | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "42:44"
      },
      {
        "id": "cZWDRnKm8N0",
        "title": "29 تفسير سورة الممتحنة (1) \"لا تتخذوا عدوي وعدوكم أولياء\" | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "34:42"
      },
      {
        "id": "P-EDNOzCvZg",
        "title": "30 تفسير سورة الممتحنة (2) لا تتخذوا عدوي وعدوكم أولياء | د. أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "40:49"
      },
      {
        "id": "F0wVat_yq7M",
        "title": "031 تفسير سورة الصف | أحب الأعمال إلى الله | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "40:03"
      },
      {
        "id": "nqPMNQvvKA0",
        "title": "032 تفسير سورة الجمعة | قل ما عند الله خير | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "35:48"
      },
      {
        "id": "GOek-i8CZ3c",
        "title": "033 تفسير سورة المنافقون | هم العدو فاحذرهم | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "35:12"
      },
      {
        "id": "SNDcliBPB0w",
        "title": "034 تفسير سورة التغابن (1) ذلك يوم التغابن | د أحمد عبد المنعم | هدى للناس",
        "category": "huda",
        "duration": "43:02"
      },
      {
        "id": "MOzVMtwN3Js",
        "title": "035 تفسير سورة التغابن (2) ذلك يوم التغابن | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "28:11"
      },
      {
        "id": "D2xGHF1MHbQ",
        "title": "036 تفسير سورة الطلاق (1) ذلك أمر الله | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "37:26"
      },
      {
        "id": "XoldCGLp8Xo",
        "title": "037 تفسير سورة الطلاق (2) ذلك أمر الله | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "24:40"
      },
      {
        "id": "Pauxy-U2kRk",
        "title": "038 تفسير سورة التحريم (1) | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "36:38"
      },
      {
        "id": "D7tTTDdy0Qw",
        "title": "039 تفسير سورة التحريم (2) هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "27:16"
      },
      {
        "id": "sR1npwSnxOU",
        "title": "040 تفسير سورة الملك (1) هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "38:53"
      },
      {
        "id": "HcCv6QhsKbo",
        "title": "041 تفسير سورة الملك (2) هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:23"
      },
      {
        "id": "HYLujpkHjOk",
        "title": "042 تفسير سورة القلم (1) ما أنت بنعمة ربك بمجنون | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "44:08"
      },
      {
        "id": "F7Gmu5Kt5aU",
        "title": "043 تفسير سورة القلم (2) ما أنت بنعمة ربك بمجنون | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "36:11"
      },
      {
        "id": "6q6ixZxlVYE",
        "title": "044 تفسير سورة القلم (3) ما أنت بنعمة ربك بمجنون | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "32:47"
      },
      {
        "id": "yweWLeEuRl4",
        "title": "045 تفسير سورة الحاقة (1) هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "31:24"
      },
      {
        "id": "0_Tgs_xMYe8",
        "title": "046 تفسير سورة الحاقة (2) هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "33:41"
      },
      {
        "id": "lVbGCE2W94Q",
        "title": "047 تفسير سورة المعارج (1) إن الإنسان خُلق هلوعا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "43:00"
      },
      {
        "id": "ZXID4xP4Tw8",
        "title": "048 تفسير سورة المعارج (2) إن الإنسان خُلق هلوعا | هدى للناس د أحمد عبد المنعم",
        "category": "huda",
        "duration": "33:42"
      },
      {
        "id": "wgVAyi0VJeA",
        "title": "049 تفسير سورة نوح (1) إني دعوت قومي ليلا ونهارا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "40:23"
      },
      {
        "id": "KWc4XUfgSUo",
        "title": "050 تفسير سورة نوح (2) إني دعوت قومي ليلا ونهارا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "36:02"
      },
      {
        "id": "HH5ciQZlEI0",
        "title": "051 تفسير سورة الجن (1) إنا سمعنا قرآنا عجبا | هدى للناس د أحمد عبد المنعم",
        "category": "huda",
        "duration": "43:26"
      },
      {
        "id": "PFnldlMafjs",
        "title": "052 تفسير سورة الجن (2) إنا سمعنا قرآنا عجبا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "31:56"
      },
      {
        "id": "da_0eYq3pho",
        "title": "053 تفسير سورة المزمل (1) إنا سنلقي عليك قولا ثقيلا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "42:24"
      },
      {
        "id": "V4wULu7CGyY",
        "title": "054 تفسير سورة المزمل (2) إنا سنلقي عليك قولا ثقيلا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "37:27"
      },
      {
        "id": "XhlF_DI8VVU",
        "title": "055 تفسير سورة المدثر (1) قم فأنذر | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "38:55"
      },
      {
        "id": "TjHrTtFk8Dk",
        "title": "056 تفسير سورة المدثر (2) قم فأنذر | هدى للناس |  د أحمد عبد المنعم",
        "category": "huda",
        "duration": "32:48"
      },
      {
        "id": "orKpuuOw6QE",
        "title": "057 تفسير سورة القيامة (1) بل يريد الإنسان ليفجر أمامه | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "38:07"
      },
      {
        "id": "u_b61BuvGdU",
        "title": "058 تفسير سورة القيامة (2) بل يريد الإنسان ليفجر أمامه | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "33:29"
      },
      {
        "id": "oqFTwgi1kFc",
        "title": "059 تفسير سورة الإنسان (1) وكان سعيكم مشكورا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "51:07"
      },
      {
        "id": "eSLlkgScGg8",
        "title": "060 تفسير سورة الإنسان (2) وكان سعيكم مشكورا | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "35:12"
      },
      {
        "id": "3eXn38CKMA8",
        "title": "061 تفسير سورة المرسلات | ويل يومئذ للمكذبين | هدى للناس | د أحمد عبد المنعم",
        "category": "huda",
        "duration": "39:41"
      }
    ]
  }
};
