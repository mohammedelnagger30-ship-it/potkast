import { Link } from 'react-router-dom';
import { ArrowLeft, ChevronDown } from 'lucide-react';
import { FAQ_ITEMS } from '@/lib/faqContent';
import { trackEvent } from '@/lib/analytics';

export function FaqSection() {
  return (
    <section id="faq" className="mx-auto max-w-[1280px] scroll-mt-24 px-5 py-20 sm:px-8 sm:py-24">
      <div className="mx-auto max-w-[820px]">
        <div className="mb-9 text-center">
          <p className="mb-3 text-sm font-extrabold text-primary-700 dark:text-primary-400">أسئلة قبل أن تبدأ</p>
          <h2 className="font-display text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">ما الذي قد تريد معرفته؟</h2>
          <p className="mt-3 text-base leading-arabic text-neutral-700 dark:text-neutral-300">إجابات قصيرة وصادقة عن المنتج وبياناتك.</p>
        </div>

        <div className="space-y-3">
          {FAQ_ITEMS.slice(0, 6).map((item, index) => (
            <details
              key={item.question}
              open={index === 0}
              className="group rounded-2xl border border-neutral-200 bg-white p-5 dark:border-neutral-800 dark:bg-neutral-900"
              onToggle={(event) => {
                if (event.currentTarget.open) trackEvent('faq_open', { question: item.question });
              }}
            >
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-display text-lg font-extrabold text-neutral-900 dark:text-white">
                {item.question}
                <ChevronDown size={20} className="flex-shrink-0 text-primary-700 transition-transform group-open:rotate-180 dark:text-primary-400" aria-hidden="true" />
              </summary>
              <p className="mt-4 text-base leading-arabic text-neutral-700 dark:text-neutral-300">{item.answer}</p>
            </details>
          ))}
        </div>

        <p className="mt-7 text-center text-base text-neutral-700 dark:text-neutral-300">
          <Link to="/faq" className="inline-flex items-center gap-2 font-bold text-primary-700 hover:underline dark:text-primary-400">
            اقرأ كل الأسئلة <ArrowLeft size={17} aria-hidden="true" />
          </Link>
        </p>
      </div>
    </section>
  );
}
