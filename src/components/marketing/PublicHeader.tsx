import { useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Menu, Moon, Sun, X } from 'lucide-react';
import { useTheme } from '@/context/ThemeContext';
import { trackEvent } from '@/lib/analytics';

const LINKS = [
  { label: 'كيف تعمل', to: '/#how' },
  { label: 'المزايا', to: '/#features' },
  { label: 'الكتالوج', to: '/#catalog' },
  { label: 'الأسئلة', to: '/faq' },
];

/** Shared public navigation for the landing page and the information pages. */
export function PublicHeader() {
  const { theme, toggleTheme } = useTheme();
  const [menuOpen, setMenuOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 border-b border-neutral-200/80 bg-white/90 backdrop-blur-xl dark:border-neutral-800/80 dark:bg-neutral-950/90">
      <div className="mx-auto flex h-[72px] max-w-[1280px] items-center justify-between gap-3 px-5 sm:px-8">
        <Link to="/" className="flex items-center gap-2.5 rounded-xl" aria-label="صدى — الصفحة الرئيسية">
          <img src="/brand/sada-icon.svg" alt="" width={40} height={40} className="h-10 w-10 flex-shrink-0" />
          <span className="leading-tight">
            <span className="block font-display text-lg font-extrabold text-neutral-900 dark:text-white">صدى</span>
            <span className="block text-xs font-semibold text-neutral-600 dark:text-neutral-400" dir="ltr">Sada</span>
          </span>
        </Link>

        <nav aria-label="القائمة الرئيسية" className="hidden items-center gap-1 lg:flex">
          {LINKS.map((link) => (
            <Link
              key={link.to}
              to={link.to}
              className="rounded-xl px-3 py-2 text-sm font-bold text-neutral-700 transition hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300"
            >
              {link.label}
            </Link>
          ))}
        </nav>

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={toggleTheme}
            className="flex h-10 w-10 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800"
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
            className="inline-flex items-center gap-1.5 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white shadow-glow transition hover:bg-primary-700"
          >
            ابدأ مجاناً <ArrowLeft size={16} aria-hidden="true" />
          </Link>
          <button
            type="button"
            onClick={() => setMenuOpen((open) => !open)}
            className="flex h-10 w-10 items-center justify-center rounded-xl text-neutral-600 transition hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 lg:hidden"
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
            {LINKS.map((link) => (
              <li key={link.to}>
                <Link
                  to={link.to}
                  onClick={() => setMenuOpen(false)}
                  className="block rounded-xl px-2 py-3 text-base font-bold text-neutral-700 transition hover:bg-primary-50 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-primary-900/20 dark:hover:text-primary-300"
                >
                  {link.label}
                </Link>
              </li>
            ))}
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
