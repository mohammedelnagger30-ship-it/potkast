import type { ReactNode } from 'react';
import { PublicHeader } from './PublicHeader';
import { PublicFooter } from './PublicFooter';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { useHashScroll } from '@/hooks/useHashScroll';

interface PublicInfoPageProps {
  title: string;
  description: string;
  eyebrow: string;
  lead: string;
  children: ReactNode;
}

export function PublicInfoPage({ title, description, eyebrow, lead, children }: PublicInfoPageProps) {
  usePageMetadata(title, description);
  useHashScroll();

  return (
    <div className="flex min-h-screen flex-col bg-neutral-50 dark:bg-neutral-950">
      <a href="#info-main" className="sr-only focus:not-sr-only focus:fixed focus:top-4 focus:start-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white">
        تخطَّ إلى المحتوى
      </a>
      <PublicHeader />
      <main id="info-main" tabIndex={-1} className="mx-auto w-full max-w-[820px] flex-1 px-5 py-12 outline-none sm:px-8 sm:py-16">
        <p className="mb-4 text-sm font-extrabold text-primary-700 dark:text-primary-400">{eyebrow}</p>
        <h1 className="font-display text-4xl font-extrabold leading-tight tracking-tight text-neutral-900 dark:text-white sm:text-5xl">{title}</h1>
        <p className="mt-5 text-lg leading-arabic text-neutral-700 dark:text-neutral-300">{lead}</p>
        <div className="mt-10 space-y-10 text-base leading-arabic text-neutral-700 dark:text-neutral-300">{children}</div>
      </main>
      <PublicFooter />
    </div>
  );
}
