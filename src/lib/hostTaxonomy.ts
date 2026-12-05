import { normalizeArabicSearch } from './arabicSearch';

/**
 * Host taxonomy derived only from facts already stored for each presenter:
 * profile title/specialty/bio, the real categories of their shows, and the
 * platform category. Nothing here guesses a profession from a person's name,
 * and nothing changes the underlying podcast/host rows.
 */
const TOPIC_DEFINITIONS = [
  {
    id: 'security',
    label: 'الأمن السيبراني',
    description: 'أمن المعلومات والثغرات وحماية الأنظمة',
    tone: 'bg-rose-500',
  },
  {
    id: 'health',
    label: 'الصحة والطب',
    description: 'أطباء وصحة عامة وتغذية ولياقة',
    tone: 'bg-emerald-500',
  },
  {
    id: 'mind',
    label: 'الصحة النفسية والتنمية',
    description: 'السلوك والتنمية الذاتية والنمو الشخصي',
    tone: 'bg-violet-500',
  },
  {
    id: 'faith',
    label: 'الدين والروحانيات',
    description: 'الدعوة والعلوم الإسلامية والتلاوات',
    tone: 'bg-teal-600',
  },
  {
    id: 'science',
    label: 'العلوم والمعرفة',
    description: 'تبسيط العلوم والفكر والاكتشافات',
    tone: 'bg-sky-500',
  },
  {
    id: 'business',
    label: 'المال والقيادة',
    description: 'ريادة الأعمال والاستثمار والإدارة',
    tone: 'bg-amber-500',
  },
  {
    id: 'education',
    label: 'التعليم واللغات',
    description: 'التعلم واللغات والمراجعات التعليمية',
    tone: 'bg-indigo-500',
  },
  {
    id: 'history',
    label: 'التاريخ والفلسفة',
    description: 'التاريخ والحضارة والفكر الفلسفي',
    tone: 'bg-orange-500',
  },
  {
    id: 'comedy',
    label: 'الكوميديا والترفيه',
    description: 'الستاند أب والارتجال والحوارات الخفيفة',
    tone: 'bg-pink-500',
  },
  {
    id: 'sport',
    label: 'الرياضة',
    description: 'التحليل الرياضي وكرة القدم',
    tone: 'bg-lime-600',
  },
  {
    id: 'family',
    label: 'العلاقات والأسرة',
    description: 'العلاقات الإنسانية والتربية الأسرية',
    tone: 'bg-fuchsia-500',
  },
  {
    id: 'media',
    label: 'الإعلام والحوارات',
    description: 'الصحافة والشبكات والبرامج الحوارية',
    tone: 'bg-cyan-600',
  },
  {
    id: 'technology',
    label: 'التقنية',
    description: 'البرمجة والهندسة والتقنية العامة',
    tone: 'bg-blue-600',
  },
  {
    id: 'culture',
    label: 'الثقافة والأدب',
    description: 'الكتب والقصص والفنون والسفر',
    tone: 'bg-stone-500',
  },
] as const;

export type HostTopicId = (typeof TOPIC_DEFINITIONS)[number]['id'];
export type HostFacetId = 'all' | HostTopicId;

export type HostTopic = {
  id: HostTopicId;
  label: string;
  description: string;
  tone: string;
};

export const HOST_TOPICS: readonly HostTopic[] = TOPIC_DEFINITIONS;

export const HOST_FACETS: ReadonlyArray<{
  id: HostFacetId;
  label: string;
  description: string;
  tone: string;
}> = [
  {
    id: 'all',
    label: 'الكل',
    description: 'كل المقدمين والخبراء في صدى',
    tone: 'bg-primary-600',
  },
  ...TOPIC_DEFINITIONS,
];

export function facetLabel(id: HostFacetId): string {
  return HOST_FACETS.find((facet) => facet.id === id)?.label || 'الكل';
}

/** Specific topics win over broad ones when choosing a single grouped section. */
const PRIMARY_PRIORITY: HostTopicId[] = [
  'security', 'health', 'mind', 'faith', 'science', 'business',
  'education', 'history', 'comedy', 'sport', 'family', 'media',
  'technology', 'culture',
];

export interface HostTaxonomyInput {
  name_ar: string;
  title_ar?: string | null;
  specialty_ar?: string | null;
  bio_ar?: string | null;
  country?: string | null;
  categories?: Array<string | null | undefined>;
}

export interface HostTaxonomy {
  topics: HostTopicId[];
  primary: HostTopicId;
}

export function classifyHost(host: HostTaxonomyInput): HostTaxonomy {
  const haystack = normalizeArabicSearch([
    host.name_ar,
    host.title_ar,
    host.specialty_ar,
    host.bio_ar,
    host.country,
    ...(host.categories || []),
  ].filter(Boolean).join(' | '));

  const has = (...needles: string[]) =>
    needles.some((needle) => haystack.includes(normalizeArabicSearch(needle)));

  const isMental = has(
    'صحة نفسية', 'نفسية', 'سلوك وصحة نفسية', 'تنمية ذات', 'تنمية بشرية',
    'تطوير ذات', 'نمو شخصي', 'وعي ونمو شخصي', 'عقل باطن', 'سلوك',
  );
  const isFaith = has(
    'روحاني', 'ديني', 'إسلامي', 'داعية', 'تلاوة', 'قرآن', 'تزكية',
    'سيرة نبوية', 'علوم إسلامية', 'فقه', 'تربية إيمانية', 'عبادات',
    'الدروس الدعوية', 'قصص ووقائع', 'محاضرات إسلامية',
  );

  const rules: Array<[HostTopicId, boolean]> = [
    [
      'security',
      has('أمن سيبراني', 'الأمن السيبراني', 'سيبر', 'أمن المعلومات', 'أمن معلومات', 'ثغرات', 'هاكرز', 'اختراق', 'darkentry'),
    ],
    [
      'health',
      !isMental && (
        has('صحة وغذاء', 'صحة', 'طبيب', 'الطبيب', 'طب', 'أسنان', 'غذاء', 'تغذية', 'لياقة')
      ),
    ],
    [
      'mind',
      isMental || has('إدمان إيجابي', 'علوم مبسطة وتنمية', 'تحفيزي', 'إدارة وقت'),
    ],
    ['faith', isFaith],
    [
      'science',
      !isFaith && has(
        'العلوم', 'علوم مبسطة', 'تبسيط العلوم', 'علوم وتقنية', 'محتوى معرفي',
        'علمي', 'فضاء', 'فيزياء', 'كيمياء', 'أحياء', 'حيوية', 'دوبامين',
      ),
    ],
    [
      'business',
      has(
        'المال والاستثمار', 'القيادة', 'المسيرة المهنية', 'ريادة', 'أعمال', 'مال',
        'استثمار', 'اقتصاد', 'قيادة', 'إدارة', 'تواصل', 'خطابة', 'مهارات',
      ),
    ],
    [
      'education',
      has('تعليم لغات', 'تعليم ومراجعات', 'تعليم', 'لغات', 'أيلتس', 'مراجعات', 'تعلّم'),
    ],
    ['history', has('تاريخ', 'حضارة', 'سيرة', 'فلسفة', 'فكر')],
    ['comedy', has('كوميديا', 'كوميديان', 'ستاند أب', 'ارتجال')],
    ['sport', has('رياضة', 'كرة قدم', 'تحليل رياضي', 'كروي', 'إعلام رياضي')],
    ['family', has('العلاقات والأسرة', 'علاقات', 'أسرة', 'زواج', 'خطوبة', 'تربية أسرية', 'أطفال')],
    ['media', has('إعلام', 'صحفي', 'أخبار', 'اخبار', 'سياسة', 'سياسي', 'انتخابات', 'حوارات', 'بودكاست عربي', 'شبكة', 'صانع محتوى', 'مشاهير')],
    ['technology', has('التقنية', 'تقنية', 'برمجة', 'هندسة', 'مهندس', 'ذكاء اصطناعي', 'معلومات')],
    ['culture', has('ثقافة', 'أدب', 'كتب', 'قصص', 'فن', 'سفر', 'طرح حياتي', 'كرتون', 'رسوم متحركة')],
  ];

  const topics = rules.filter(([, matched]) => matched).map(([id]) => id);
  if (topics.length === 0) topics.push('culture');
  const primary = PRIMARY_PRIORITY.find((id) => topics.includes(id)) || 'culture';
  return { topics, primary };
}
