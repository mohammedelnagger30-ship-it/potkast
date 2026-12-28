import { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Headphones, ListChecks, TrendingUp } from 'lucide-react';
import { PublicHeader } from '@/components/marketing/PublicHeader';
import { PublicFooter } from '@/components/marketing/PublicFooter';
import { HeroDemo } from '@/components/marketing/HeroDemo';
import { TrustStrip } from '@/components/marketing/TrustStrip';
import { ProblemSection } from '@/components/marketing/ProblemSection';
import { HowItWorks } from '@/components/marketing/HowItWorks';
import { FeaturesBento } from '@/components/marketing/FeaturesBento';
import { MeasuredListening } from '@/components/marketing/MeasuredListening';
import { CatalogSection } from '@/components/marketing/CatalogSection';
import { FaqSection } from '@/components/marketing/FaqSection';
import { SocialProofSection } from '@/components/marketing/SocialProofSection';
import { ClosingCta } from '@/components/marketing/ClosingCta';
import { ReelsSpotlight } from '@/components/ReelsSpotlight';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { useHashScroll } from '@/hooks/useHashScroll';
import { useJsonLd } from '@/hooks/useJsonLd';
import { FAQ_ITEMS } from '@/lib/faqContent';
import { trackEvent } from '@/lib/analytics';

export default function LandingPage() {
  usePageMetadata('استماع يُحسب، وتقدّم يُقاس', 'منصة عربية للتطوير الذاتي عبر البودكاست؛ استماع يُحسب فعلياً ومهام تحوّل ما تسمعه إلى تطبيق.');
  useHashScroll();

  const jsonLd = useMemo(() => ({
    '@context': 'https://schema.org',
    '@graph': [
      {
        '@type': 'SoftwareApplication',
        name: 'صدى',
        alternateName: 'Sada',
        applicationCategory: 'HealthApplication',
        operatingSystem: 'Web',
        inLanguage: 'ar',
        description: 'منصة عربية للتطوير الذاتي عبر البودكاست؛ استماع يُحسب فعلياً ومهام تحوّل ما تسمعه إلى تطبيق.',
      },
      {
        '@type': 'FAQPage',
        mainEntity: FAQ_ITEMS.map((item) => ({
          '@type': 'Question',
          name: item.question,
          acceptedAnswer: { '@type': 'Answer', text: item.answer },
        })),
      },
    ],
  }), []);
  useJsonLd('sada-landing-jsonld', jsonLd);

  return (
    <div className="flex min-h-screen flex-col bg-neutral-50 dark:bg-neutral-950">
      <a href="#landing-main" className="sr-only focus:not-sr-only focus:fixed focus:top-4 focus:start-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white">
        تخطَّ إلى المحتوى
      </a>
      <PublicHeader />

      <main id="landing-main" tabIndex={-1} className="outline-none">
        {/* Hero */}
        <section className="relative overflow-hidden">
          <div className="pointer-events-none absolute inset-0 opacity-[0.32] [background-image:linear-gradient(to_right,rgb(var(--primary-600)/0.055)_1px,transparent_1px),linear-gradient(to_bottom,rgb(var(--primary-600)/0.055)_1px,transparent_1px)] [background-size:48px_48px] dark:opacity-[0.16]" />
          <div className="pointer-events-none absolute -start-40 -top-40 h-[520px] w-[520px] rounded-full bg-primary-500/15 blur-3xl" />
          <div className="pointer-events-none absolute -bottom-52 -end-40 h-[520px] w-[520px] rounded-full bg-accent-500/10 blur-3xl" />
          <div className="relative mx-auto grid max-w-[1280px] items-center gap-8 px-5 py-12 sm:px-8 sm:py-16 xl:grid-cols-[1.02fr_0.98fr] xl:gap-14">
            <div className="max-w-2xl">
              <p className="mb-5 inline-flex items-center gap-2 rounded-full border border-primary-200 bg-white/80 px-3.5 py-1.5 text-sm font-bold text-primary-700 shadow-sm dark:border-primary-800 dark:bg-neutral-900/80 dark:text-primary-300">
                <Headphones size={15} aria-hidden="true" />
                من البودكاست إلى التطبيق
              </p>
              <h1 className="text-balance font-display text-4xl font-bold leading-[1.25] tracking-tight text-neutral-900 dark:text-white sm:text-5xl lg:text-[44px] lg:leading-[1.25] xl:text-[60px] xl:leading-[1.25]">
                استمع لما يلهمك،
                <span className="mt-1 block pb-1 bg-gradient-to-l from-primary-700 via-primary-600 to-accent-700 bg-clip-text text-transparent dark:from-primary-200 dark:via-primary-300 dark:to-accent-200">
                  وحوّله إلى فعل.
                </span>
              </h1>
              <p className="mt-6 max-w-xl text-lg leading-[1.9] text-neutral-700 dark:text-neutral-300 sm:text-xl">
                صدى يربط حلقات البودكاست المختارة بخطوات عملية، ويتابع تقدّمك من وقت استماعك الفعلي.
              </p>
              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Link
                  to="/auth"
                  onClick={() => trackEvent('cta_primary_click', { placement: 'hero' })}
                  className="inline-flex min-h-12 items-center gap-2 rounded-xl bg-primary-600 px-6 py-3 text-base font-bold text-white shadow-lg shadow-primary-600/25 transition duration-200 hover:-translate-y-0.5 hover:bg-primary-700 hover:shadow-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2 dark:focus-visible:ring-offset-neutral-950"
                >
                  ابدأ مجاناً <ArrowLeft size={18} aria-hidden="true" />
                </Link>
                <Link
                  to="/#how"
                  onClick={() => trackEvent('cta_secondary_click', { placement: 'hero' })}
                  className="inline-flex min-h-12 items-center gap-2 rounded-xl border border-neutral-300 bg-white/70 px-5 py-3 text-base font-bold text-neutral-800 transition hover:border-primary-400 hover:bg-white hover:text-primary-700 dark:border-neutral-700 dark:bg-neutral-900/60 dark:text-neutral-200 dark:hover:border-primary-600 dark:hover:bg-neutral-900 dark:hover:text-primary-300"
                >
                  اكتشف كيف يعمل
                </Link>
              </div>
              <ul className="mt-7 flex flex-wrap gap-x-5 gap-y-3 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
                <li className="inline-flex items-center gap-2">
                  <Headphones size={16} className="text-primary-600 dark:text-primary-400" aria-hidden="true" />
                  استماع فعلي محسوب
                </li>
                <li className="inline-flex items-center gap-2">
                  <ListChecks size={16} className="text-primary-600 dark:text-primary-400" aria-hidden="true" />
                  مهام قابلة للتطبيق
                </li>
                <li className="inline-flex items-center gap-2">
                  <TrendingUp size={16} className="text-primary-600 dark:text-primary-400" aria-hidden="true" />
                  تقدّم تراه بوضوح
                </li>
              </ul>
            </div>
            <HeroDemo />
          </div>
        </section>

        <TrustStrip />
        <ProblemSection />

        <div className="mx-auto max-w-[1280px] px-5 pb-4 sm:px-8">
          <ReelsSpotlight />
        </div>

        <HowItWorks />
        <FeaturesBento />
        <MeasuredListening />

        <CatalogSection />
        <SocialProofSection />
        <FaqSection />
        <ClosingCta />
      </main>

      <PublicFooter />
    </div>
  );
}
