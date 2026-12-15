import { ChevronLeft } from 'lucide-react';
import { Link, useLocation } from 'react-router-dom';

interface BreadcrumbProps {
  title: string;
}

const routeLabels: Array<{ prefix: string; parentPath: string; parentLabel: string }> = [
  { prefix: '/podcasts/', parentPath: '/podcasts', parentLabel: 'البودكاست' },
  { prefix: '/hosts/', parentPath: '/hosts', parentLabel: 'المقدمون' },
  { prefix: '/learning-paths/', parentPath: '/learning-paths', parentLabel: 'مسارات التعلّم' },
];

export function Breadcrumb({ title }: BreadcrumbProps) {
  const location = useLocation();
  const match = routeLabels.find((route) => location.pathname.startsWith(route.prefix));

  if (!match) return null;

  return (
    <nav aria-label="مسار الصفحة" className="mb-5">
      <ol className="flex min-h-11 items-center gap-2 overflow-x-auto text-sm font-semibold">
        <li className="shrink-0">
          <Link
            to="/"
            className="rounded-lg px-1 py-2 text-neutral-500 transition hover:text-primary-700 dark:text-neutral-400 dark:hover:text-primary-300"
          >
            الرئيسية
          </Link>
        </li>
        <li aria-hidden="true" className="shrink-0 text-neutral-300 dark:text-neutral-600">
          <ChevronLeft size={15} />
        </li>
        <li className="shrink-0">
          <Link
            to={match.parentPath}
            className="rounded-lg px-1 py-2 text-neutral-500 transition hover:text-primary-700 dark:text-neutral-400 dark:hover:text-primary-300"
          >
            {match.parentLabel}
          </Link>
        </li>
        <li aria-hidden="true" className="shrink-0 text-neutral-300 dark:text-neutral-600">
          <ChevronLeft size={15} />
        </li>
        <li aria-current="page" className="max-w-[220px] truncate text-neutral-900 dark:text-white sm:max-w-none">
          {title}
        </li>
      </ol>
    </nav>
  );
}
