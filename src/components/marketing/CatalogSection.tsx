import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, ExternalLink } from 'lucide-react';
import { supabase } from '@/lib/supabase';
import { formatCount } from '@/lib/formatNumber';
import { trackEvent } from '@/lib/analytics';

interface PublicPresenter {
  id: string;
  name_ar: string;
  slug: string;
  title_ar: string | null;
  specialty_ar: string | null;
  podcasts_count: number;
  is_verified: boolean;
  social_links: Record<string, unknown> | null;
  followers_source_url: string | null;
  followers_source_label: string | null;
}

function httpsUrl(value: unknown): string | null {
  return typeof value === 'string' && /^https:\/\//i.test(value) ? value : null;
}

function officialLink(host: PublicPresenter): string | null {
  const links = host.social_links || {};
  return httpsUrl(links.website)
    || httpsUrl(links.youtube)
    || httpsUrl(links.twitter)
    || httpsUrl(links.instagram)
    || httpsUrl(host.followers_source_url);
}

/** Equal-size, text-first presenter cards. No portrait appears without rights. */
export function CatalogSection() {
  const [hosts, setHosts] = useState<PublicPresenter[]>([]);

  useEffect(() => {
    let active = true;
    void supabase.rpc('host_catalog').then(({ data, error }) => {
      if (!active || error || !Array.isArray(data)) return;
      const verified = (data as PublicPresenter[])
        .filter((host) => host.is_verified === true && !!host.name_ar)
        .sort((a, b) => (b.podcasts_count || 0) - (a.podcasts_count || 0))
        .slice(0, 6);
      setHosts(verified);
    });
    return () => { active = false; };
  }, []);

  return (
    <section id="catalog" className="mx-auto max-w-[1280px] scroll-mt-24 px-5 py-20 sm:px-8 sm:py-24">
      <div className="mb-9 flex flex-wrap items-end justify-between gap-4">
        <div className="max-w-2xl">
          <p className="mb-3 text-sm font-extrabold text-primary-700 dark:text-primary-400">الكتالوج والمقدمون</p>
          <h2 className="font-display text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">أصوات حقيقية من مصادرها العامة</h2>
          <p className="mt-3 text-base leading-arabic text-neutral-700 dark:text-neutral-300">
            نعرض تعريفات المقدمين كما وردت في السجل العام، ونفضّل روابط منصاتهم الرسمية على الصور التي لا نملك حق استخدامها.
          </p>
        </div>
        <Link
          to="/faq"
          onClick={() => trackEvent('catalog_link_click', { placement: 'section' })}
          className="inline-flex items-center gap-2 text-base font-bold text-primary-700 hover:underline dark:text-primary-400"
        >
         سياسة عرض المقدمين <ArrowLeft size={17} aria-hidden="true" />
        </Link>
      </div>

      {hosts.length > 0 ? (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {hosts.map((host) => {
            const link = officialLink(host);
            return (
              <article key={host.id} className="flex h-full flex-col rounded-3xl border border-neutral-200 bg-white p-5 shadow-card transition hover:border-primary-300 dark:border-neutral-800 dark:bg-neutral-900 dark:hover:border-primary-700">
                <div className="flex items-start gap-4">
                  <span className="flex h-14 w-14 flex-shrink-0 items-center justify-center rounded-2xl bg-primary-100 font-display text-xl font-extrabold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300" aria-hidden="true">
                    {host.name_ar.charAt(0)}
                  </span>
                  <div className="min-w-0">
                    <h3 className="truncate font-display text-lg font-extrabold text-neutral-900 dark:text-white">{host.name_ar}</h3>
                    <p className="mt-1 truncate text-sm text-neutral-600 dark:text-neutral-400">{host.title_ar || host.specialty_ar || 'مقدم بودكاست'}</p>
                  </div>
                </div>
                <p className="mt-4 text-sm font-bold text-neutral-700 dark:text-neutral-300">
                  <span className="tabular-nums" dir="ltr">{formatCount(host.podcasts_count)}</span> بودكاست متاح
                </p>
                <div className="mt-auto pt-4">
                  {link ? (
                    <a
                      href={link}
                      target="_blank"
                      rel="noopener noreferrer nofollow"
                      onClick={() => trackEvent('catalog_link_click', { placement: 'presenter' })}
                      className="inline-flex items-center gap-1.5 text-sm font-bold text-primary-700 hover:underline dark:text-primary-400"
                    >
                      المنصة الرسمية <ExternalLink size={15} aria-hidden="true" />
                      <span className="sr-only">لـ {host.name_ar}</span>
                    </a>
                  ) : (
                    <span className="text-sm text-neutral-600 dark:text-neutral-400">رابط المصدر: TODO</span>
                  )}
                </div>
              </article>
            );
          })}
        </div>
      ) : (
        <p className="rounded-2xl border border-neutral-200 bg-white p-6 text-base text-neutral-700 dark:border-neutral-800 dark:bg-neutral-900 dark:text-neutral-300">
          تعذّر قراءة سجل المقدمين الآن. لا نعرض تعريفات غير مؤكدة.
        </p>
      )}

      <p className="mt-6 text-sm leading-relaxed text-neutral-600 dark:text-neutral-400">
        حقوق الأسماء والتعريفات والروابط لأصحابها الأصليين. لا تُعرض أي صورة شخصية في هذا القسم قبل التأكد من مصدرها الرسمي وإذن استخدامها.
      </p>
    </section>
  );
}
