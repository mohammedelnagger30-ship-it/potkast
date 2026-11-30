import { useMemo } from 'react';
import { ChevronDown } from 'lucide-react';
import { PublicInfoPage } from '@/components/marketing/PublicInfoPage';
import { useJsonLd } from '@/hooks/useJsonLd';
import { trackEvent } from '@/lib/analytics';
import { FAQ_ITEMS } from '@/lib/faqContent';

export default function FaqPage() {
  const jsonLd = useMemo(() => ({
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: FAQ_ITEMS.map((item) => ({
      '@type': 'Question',
      name: item.question,
      acceptedAnswer: { '@type': 'Answer', text: item.answer },
    })),
  }), []);
  useJsonLd('sada-faq-jsonld', jsonLd);

  return (
    <PublicInfoPage
      title="الأسئلة الشائعة"
      eyebrow="دليل صدى"
      description="إجابات واضحة عن التسجيل، واحتساب الاستماع، والخصوصية، والبدء على الجوال."
      lead="كل إجابة هنا مبنية على ما يفعله المنتج فعلاً. إن لم نكن متأكدين من شيء، نقول ذلك صراحة بدل أن نخمن."
    >
      <div className="space-y-3">
        {FAQ_ITEMS.map((item) => (
          <details
            key={item.question}
            className="group rounded-2xl border border-neutral-200 bg-white p-5 dark:border-neutral-800 dark:bg-neutral-900"
            onToggle={(event) => {
              if (event.currentTarget.open) trackEvent('faq_open', { question: item.question });
            }}
          >
            <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-display text-lg font-extrabold text-neutral-900 dark:text-white">
              {item.question}
              <ChevronDown size={20} className="flex-shrink-0 text-primary-600 transition-transform group-open:rotate-180 dark:text-primary-400" aria-hidden="true" />
            </summary>
            <p className="mt-4 text-base leading-arabic text-neutral-700 dark:text-neutral-300">{item.answer}</p>
            {item.note && (
              <p className="mt-3 rounded-xl bg-warning-50 px-4 py-3 text-sm font-semibold text-warning-800 dark:bg-warning-900/20 dark:text-warning-300">
                {item.note}
              </p>
            )}
          </details>
        ))}
      </div>
    </PublicInfoPage>
  );
}
