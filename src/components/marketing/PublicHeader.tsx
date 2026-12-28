import { useEffect, useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { ArrowLeft, Download, Menu, Moon, Search, Sun, X } from 'lucide-react';
import { useTheme } from '@/context/ThemeContext';
import { BrandMark } from '@/components/BrandMark';
import { trackEvent } from '@/lib/analytics';

const LINKS = [
  { label: 'البودكاست', to: '/podcasts' },
  { label: 'المقدمون', to: '/hosts' },
  { label: 'كيف تعمل', to: '/#how' },
  { label: 'المزايا', to: '/#features' },
  { label: 'الكتالوج', to: '/#catalog' },
  { label: 'الأسئلة', to: '/faq' },
];

/** Shared public navigation for the landing page and the information pages. */
export function PublicHeader() {
  const { theme, toggleTheme } = useTheme();
  const location = useLocation();
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    setMenuOpen(false);
  }, [location.pathname, location.hash]);

  useEffect(() => {
    if (!menuOpen) return;
    const closeOnEscape = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;
      setMenuOpen(false);
      document.querySelector<HTMLButtonElement>('button[aria-controls="public-mobile-menu"]')?.focus();
    };
    document.addEventListener('keydown', closeOnEscape);
    return () => document.removeEventListener('keydown', closeOnEscape);
  }, [menuOpen]);

  // NavLink only looks at the pathname, so every `/#section` item would look
  // active on the landing page. Compare the hash too and mark the real one only.
  const isLinkActive = (to: string) => {
    const [targetPath, targetHash] = to.split('#');
    if (location.pathname !== targetPath) return false;
    return targetHash ? location.hash === `#${targetHash}` : true;
  };

  return (
    <header className="sticky top-0 z-40 border-b border-neutral-200/80 bg-white/90 pt-[env(safe-area-inset-top)] backdrop-blur-xl dark:border-neutral-800/80 dark:bg-neutral-950/90">
      <div className="mx-auto flex h-[72px] max-w-[1280px] items-center justify-between gap-2 px-3 sm:gap-3 sm:px-8">
        <Link to="/" className="flex min-h-11 min-w-11 items-center gap-2.5 rounded-xl" aria-label="صدى — تطوير الذات بالبودكاست — الصفحة الرئيسية">
          <BrandMark />
        </Link>

        <nav aria-label="القائمة الرئيسية" className="hidden items-center gap-1 lg:flex">
          {LINKS.map((link) => {
            const active = isLinkActive(link.to);
            return (
              <Link
                key={link.to}
                to={link.to}
                aria-current={active ? 'page' : undefined}
                className={`min-h-11 rounded-xl px-3 py-2 text-sm font-bold transition ${
                  active
                    ? 'bg-primary-50 text-primary-700 dark:bg-primary-900/20 dark:text-primary-300'
                    : 'text-neutral-700 hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300'
                }`}
              >
                {link.label}
              </Link>
            );
          })}
        </nav>

        <div className="flex items-center gap-2">
          <a
            href="https://github.com/mohammedelnagger30-ship-it/potkast/releases/latest"
            target="_blank"
            rel="noopener noreferrer"
            className="hidden h-11 w-11 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 xl:flex dark:text-neutral-400 dark:hover:bg-neutral-800"
            aria-label="تحميل تطبيق أندرويد"
            title="تحميل تطبيق أندرويد"
          >
            <Download size={19} aria-hidden="true" />
          </a>
          <Link
            to="/podcasts"
            className="hidden h-11 w-11 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 md:flex dark:text-neutral-400 dark:hover:bg-neutral-800"
            aria-label="البحث في البودكاست"
            title="البحث في البودكاست"
          >
            <Search size={19} aria-hidden="true" />
          </Link>
          <button
            type="button"
            onClick={toggleTheme}
            className="flex h-11 w-11 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800"
            aria-label={theme === 'light' ? 'تفعيل الوضع الليلي' : 'تفعيل الوضع النهاري'}
            aria-pressed={theme === 'dark'}
          >
            {theme === 'light' ? <Moon size={19} aria-hidden="true" /> : <Sun size={19} aria-hidden="true" />}
          </button>
          <Link
            to="/auth"
            className="hidden rounded-xl px-3 py-2.5 text-sm font-bold text-neutral-700 transition hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800 sm:block"
          >
            تسجيل الدخول
          </Link>
          <Link
            to="/auth"
            onClick={() => trackEvent('cta_primary_click', { placement: 'header' })}
            className="inline-flex min-h-11 items-center gap-1.5 rounded-xl bg-primary-600 px-3 text-sm font-bold text-white shadow-glow transition hover:bg-primary-700 sm:px-4"
          >
            ابدأ مجاناً <ArrowLeft size={16} aria-hidden="true" />
          </Link>
          <button
            type="button"
            onClick={() => setMenuOpen((open) => !open)}
            className="flex h-11 w-11 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 lg:hidden"
            aria-label={menuOpen ? 'إغلاق القائمة' : 'فتح القائمة'}
            aria-expanded={menuOpen}
            aria-controls="public-mobile-menu"
          >
            {menuOpen ? <X size={20} aria-hidden="true" /> : <Menu size={20} aria-hidden="true" />}
          </button>
        </div>
      </div>

      {menuOpen && (
        <nav id="public-mobile-menu" aria-label="القائمة على الجوال" className="border-t border-neutral-200 bg-white px-5 py-3 dark:border-neutral-800 dark:bg-neutral-950 lg:hidden">
          <ul className="mx-auto flex max-w-[1280px] flex-col">
            {LINKS.map((link) => {
              const active = isLinkActive(link.to);
              return (
                <li key={link.to}>
                  <Link
                    to={link.to}
                    onClick={() => setMenuOpen(false)}
                    aria-current={active ? 'page' : undefined}
                    className={`block min-h-11 rounded-xl px-2 py-3 text-base font-bold transition ${
                      active
                        ? 'bg-primary-50 text-primary-700 dark:bg-primary-900/20 dark:text-primary-300'
                        : 'text-neutral-700 hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300'
                    }`}
                  >
                    {link.label}
                  </Link>
                </li>
              );
            })}
            <li>
              <a
                href="https://github.com/mohammedelnagger30-ship-it/potkast/releases/latest"
                target="_blank"
                rel="noopener noreferrer"
                onClick={() => setMenuOpen(false)}
                className="flex min-h-11 items-center gap-2 rounded-xl px-2 py-3 text-base font-bold text-neutral-700 transition hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300"
              >
                <Download size={18} aria-hidden="true" />
                تحميل تطبيق أندرويد
              </a>
            </li>
            <li className="sm:hidden">
              <Link
                to="/podcasts"
                onClick={() => setMenuOpen(false)}
                className="flex min-h-11 items-center gap-2 rounded-xl px-2 py-3 text-base font-bold text-neutral-700 transition hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300"
              >
                <Search size={18} aria-hidden="true" />
                البحث في البودكاست
              </Link>
            </li>
            <li className="border-t border-neutral-200 pt-2 dark:border-neutral-800 sm:hidden">
              <Link
                to="/auth"
                onClick={() => setMenuOpen(false)}
                className="block rounded-xl px-2 py-3 text-base font-bold text-neutral-700 dark:text-neutral-300"
              >
                تسجيل الدخول
              </Link>
            </li>
          </ul>
        </nav>
      )}
    </header>
  );
}
