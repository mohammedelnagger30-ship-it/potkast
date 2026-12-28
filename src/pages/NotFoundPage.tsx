import { Link } from 'react-router-dom';
import { Home, Search } from 'lucide-react';
import { usePageMetadata } from '@/hooks/usePageMetadata';

export default function NotFoundPage() {
  usePageMetadata('الصفحة غير موجودة', 'الصفحة التي تبحث عنها غير موجودة في صدى.');

  return (
    <div className="flex min-h-screen items-center justify-center bg-neutral-50 px-4 py-16 dark:bg-neutral-950">
      <div className="w-full max-w-lg text-center">
        <p className="text-sm font-extrabold tracking-wide text-primary-600 dark:text-primary-400">404</p>
        <h1 className="mt-3 text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">
          الصفحة غير موجودة
        </h1>
        <p className="mt-4 text-base leading-relaxed text-neutral-600 dark:text-neutral-400">
          الرابط اللي فتحته مش موجود أو اتنقل. جرّب ترجع للرئيسية أو تفتش في البودكاست.
        </p>
        <div className="mt-8 flex flex-col items-center justify-center gap-3 sm:flex-row">
          <Link
            to="/"
            className="inline-flex min-h-11 items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-bold text-white transition hover:bg-primary-700"
          >
            <Home size={18} />
            الرئيسية
          </Link>
          <Link
            to="/podcasts"
            className="inline-flex min-h-11 items-center gap-2 rounded-xl border border-neutral-200 bg-white px-5 py-3 text-sm font-bold text-neutral-700 transition hover:border-primary-300 hover:text-primary-700 dark:border-neutral-800 dark:bg-neutral-900 dark:text-neutral-200"
          >
            <Search size={18} />
            تصفّح البودكاست
          </Link>
        </div>
      </div>
    </div>
  );
}
