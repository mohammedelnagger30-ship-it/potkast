import { Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { HostCard } from '@/components/HostCard';
import { FEATURED_HOSTS, type FeaturedPerson } from '@/lib/featuredHosts';
import { trackEvent } from '@/lib/analytics';
import type { Host } from '@/types/podcast';

/** Present the curated presenters without claiming an unverified host status. */
function toHost(person: FeaturedPerson): Host {
  return {
    id: person.slug,
    name_ar: person.name,
    slug: person.slug,
    photo_url: person.photo,
    cover_url: '',
    title_ar: person.title,
    specialty_ar: person.specialty,
    bio_ar: '',
    country: '',
    category_id: null,
    is_verified: false,
    followers_count: 0,
    social_links: {},
    created_at: new Date(0).toISOString(),
  };
}

export function CatalogSection() {
  return (
    <section id="catalog" className="mx-auto max-w-[1280px] scroll-mt-24 px-5 py-20 sm:px-8 sm:py-24">
      <div className="mb-9 flex flex-wrap items-end justify-between gap-4">
        <div className="max-w-2xl">
          <p className="mb-3 text-sm font-extrabold text-primary-700 dark:text-primary-400">الكتالوج والمقدمون</p>
          <h2 className="font-display text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">المقدمون</h2>
          <p className="mt-3 text-base leading-arabic text-neutral-700 dark:text-neutral-300">
            أصوات وتجارب من الكتالوج المتاح داخل صدى.
          </p>
        </div>
        <Link
          to="/hosts"
          onClick={() => trackEvent('catalog_link_click', { placement: 'section' })}
          className="inline-flex items-center gap-2 text-base font-bold text-primary-700 hover:underline dark:text-primary-400"
        >
          عرض كل المقدمين <ArrowLeft size={17} aria-hidden="true" />
        </Link>
      </div>

      <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {FEATURED_HOSTS.map((person) => (
          <HostCard
            key={person.slug}
            host={toHost(person)}
            showVerifiedBadge={false}
            className="h-full"
          />
        ))}
      </div>
    </section>
  );
}
