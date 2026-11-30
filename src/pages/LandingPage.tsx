import { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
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
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { useHashScroll } from '@/hooks/useHashScroll';
import { useJsonLd } from '@/hooks/useJsonLd';
import { Percent } from '@/components/ui';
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
          <div className="pointer-events-none absolute -start-40 -top-40 h-[520px] w-[520px] rounded-full bg-primary-500/15 blur-3xl" />
          <div className="pointer-events-none absolute -bottom-52 -end-40 h-[520px] w-[520px] rounded-full bg-accent-500/10 blur-3xl" />
          <div className="relative mx-auto grid max-w-[1280px] items-center gap-12 px-5 py-16 sm:px-8 sm:py-20 lg:grid-cols-[1.02fr_0.98fr] lg:gap-14">
            <div>
              <p className="mb-5 inline-flex items-center gap-2 rounded-full border border-primary-200 bg-primary-50 px-3 py-1.5 text-sm font-bold text-primary-700 dark:border-primary-800 dark:bg-primary-900/20 dark:text-primary-300">
                <span className="h-1.5 w-1.5 rounded-full bg-primary-600" aria-hidden="true" />
                منصة عربية للتطوير الذاتي
              </p>
              <h1 className="text-balance font-display text-4xl font-extrabold leading-[1.18] tracking-tight text-neutral-900 dark:text-white sm:text-5xl lg:text-[56px]">
                استماع حقيقي،
                <span className="mt-1 block bg-gradient-to-l from-primary-700 via-primary-600 to-accent-700 bg-clip-text text-transparent dark:from-primary-200 dark:via-primary-300 dark:to-accent-200">
                  وتقدّم يُقاس.
                </span>
              </h1>
              <p className="mt-6 max-w-xl text-lg leading-arabic text-neutral-700 dark:text-neutral-300">
                صدى تحوّل ما تسمعه في البودكاست إلى مهام قابلة للتطبيق، وتحسب تقدّمك من وقت استماع فعلي.
              </p>
              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Link
                  to="/auth"
                  onClick={() => trackEvent('cta_primary_click', { placement: 'hero' })}
                  className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-base font-bold text-white shadow-lg shadow-primary-600/20 transition hover:bg-primary-700"
                >
                  ابدأ مجاناً <ArrowLeft size={18} aria-hidden="true" />
                </Link>
                <Link
                  to="/#how"
                  onClick={() => trackEvent('cta_secondary_click', { placement: 'hero' })}
                  className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-5 py-3 text-base font-bold text-neutral-800 transition hover:border-primary-400 hover:text-primary-700 dark:border-neutral-700 dark:text-neutral-200 dark:hover:border-primary-600 dark:hover:text-primary-300"
                >
                  شاهد كيف يعمل
                </Link>
              </div>
              <p className="mt-6 flex items-start gap-2 text-sm leading-relaxed text-neutral-700 dark:text-neutral-300">
                <span className="mt-1.5 h-1.5 w-1.5 flex-shrink-0 rounded-full bg-success-600" aria-hidden="true" />
                المثال توضيحي، وحده الرقم <Percent value={90} /> هو عتبة الاكتمال الحقيقية في محرك الاستماع بصدى.
              </p>
            </div>
            <HeroDemo />
          </div>
        </section>

        <TrustStrip />
        <ProblemSection />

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
