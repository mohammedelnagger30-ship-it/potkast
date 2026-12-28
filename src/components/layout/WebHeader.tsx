import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Link, NavLink, useLocation, useNavigate } from 'react-router-dom';
import {
  Bell, ChevronDown, LogOut, Moon, Search, Settings2, ShieldCheck,
  Sun, UserRound,
} from 'lucide-react';
import { useTheme } from '@/context/ThemeContext';
import { useAuth } from '@/context/AuthContext';
import { useAdminStatus } from '@/lib/admin';
import { useUnreadNotifications } from '@/hooks/useUnreadNotifications';
import { BrandMark } from '@/components/BrandMark';
import { formatCount } from '@/lib/formatNumber';
import { webNavItems, webNavItemsSignedIn } from './navConfig';

/**
 * Website navigation. This is intentionally different from the APK shell:
 * horizontal top navigation, a real search box, and no bottom tab bar.
 */
export function WebHeader() {
  const { theme, toggleTheme } = useTheme();
  const { user, profile, signOut } = useAuth();
  const { isAdmin } = useAdminStatus();
  const unread = useUnreadNotifications();
  const navigate = useNavigate();
  const location = useLocation();
  const [query, setQuery] = useState('');
  const [accountOpen, setAccountOpen] = useState(false);
  const accountButtonRef = useRef<HTMLButtonElement>(null);
  const accountMenuRef = useRef<HTMLDivElement>(null);

  const displayName = profile?.name?.trim() || user?.email?.split('@')[0] || 'صدى';
  const headerNavItems = user ? webNavItemsSignedIn : webNavItems;
  const isCatalogPage = location.pathname.startsWith('/podcasts') || location.pathname.startsWith('/hosts');

  const submitSearch = (event: FormEvent) => {
    event.preventDefault();
    const q = query.trim();
    navigate(q ? `/podcasts?q=${encodeURIComponent(q)}` : '/podcasts');
  };

  const handleSignOut = () => {
    setAccountOpen(false);
    // Leave the protected shell first so its auth guard cannot win the race
    // and redirect to /auth after the public home page has already mounted.
    navigate('/', { replace: true });
    void signOut();
  };

  useEffect(() => {
    if (!accountOpen) return;
    const firstItem = accountMenuRef.current?.querySelector<HTMLElement>('a[role="menuitem"], button[role="menuitem"]');
    firstItem?.focus();

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        setAccountOpen(false);
        accountButtonRef.current?.focus();
        return;
      }
      if (event.key !== 'Tab' || !accountMenuRef.current) return;
      const items = Array.from(
        accountMenuRef.current.querySelectorAll<HTMLElement>('a[role="menuitem"], button[role="menuitem"]'),
      );
      if (items.length === 0) return;
      const first = items[0];
      const last = items[items.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };
    const handlePointerDown = (event: PointerEvent) => {
      const target = event.target as Node;
      if (accountMenuRef.current?.contains(target) || accountButtonRef.current?.contains(target)) return;
      setAccountOpen(false);
    };
    document.addEventListener('keydown', handleKeyDown);
    document.addEventListener('pointerdown', handlePointerDown);
    return () => {
      document.removeEventListener('keydown', handleKeyDown);
      document.removeEventListener('pointerdown', handlePointerDown);
    };
  }, [accountOpen]);

  // pt-[env(safe-area-inset-top)] clears the Android status bar / iOS notch (env is 0 on desktop web).
  return (
    <header className="sticky top-0 z-40 border-b border-neutral-200/80 bg-white/85 pt-[env(safe-area-inset-top)] backdrop-blur-xl dark:border-neutral-800/80 dark:bg-neutral-950/85">
      <div className="mx-auto flex h-[72px] w-full max-w-none items-center gap-4 px-4 sm:px-6 lg:px-8">
        <Link to="/" className="flex min-h-11 flex-shrink-0 items-center gap-2.5 rounded-xl">
          <BrandMark tagline />
        </Link>

        <nav aria-label="التنقل الرئيسي" className="hidden min-w-0 flex-1 items-center gap-1 xl:flex">
          {headerNavItems.map((item) => (
            <NavLink
              key={item.path}
              to={item.path}
              end={item.path === '/'}
              className={({ isActive }) =>
                `flex min-h-11 items-center whitespace-nowrap rounded-lg px-3 py-2 text-sm font-bold transition-colors ${
                  isActive
                    ? 'bg-primary-50 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300'
                    : 'text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900 dark:text-neutral-400 dark:hover:bg-neutral-800 dark:hover:text-white'
                }`
              }
            >
              {item.label}
            </NavLink>
          ))}
        </nav>

        {!isCatalogPage && <form onSubmit={submitSearch} role="search" className="mr-auto hidden w-56 xl:block">
          <label htmlFor="web-global-search" className="sr-only">ابحث في البودكاست</label>
          <div className="relative">
            <Search size={16} className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
            <input
              id="web-global-search"
              type="search"
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              placeholder="ابحث عن بودكاست..."
              className="h-11 w-full rounded-xl border border-neutral-200 bg-neutral-50 pr-9 pl-3 text-sm outline-none transition focus:border-primary-500 focus:bg-white focus:ring-2 focus:ring-primary-500/15 dark:border-neutral-800 dark:bg-neutral-900 dark:focus:bg-neutral-900"
            />
          </div>
        </form>}

        <div className="flex flex-shrink-0 items-center gap-1 sm:gap-2">
          <button
            onClick={toggleTheme}
            className="flex h-11 w-11 items-center justify-center rounded-xl text-neutral-500 transition hover:bg-neutral-100 hover:text-neutral-900 dark:text-neutral-400 dark:hover:bg-neutral-800 dark:hover:text-white"
            aria-label={theme === 'light' ? 'تفعيل الوضع الليلي' : 'تفعيل الوضع النهاري'}
          >
            {theme === 'light' ? <Moon size={19} /> : <Sun size={19} />}
          </button>
          {user && <Link
            to="/notifications"
            className="relative flex h-11 w-11 items-center justify-center rounded-xl text-neutral-500 transition hover:bg-neutral-100 hover:text-neutral-900 dark:text-neutral-400 dark:hover:bg-neutral-800 dark:hover:text-white"
            aria-label={unread > 0
              ? unread > 9
                ? `الإشعارات، أكثر من ${formatCount(9)} غير مقروءة`
                : `الإشعارات، ${formatCount(unread)} غير مقروءة`
              : 'الإشعارات'}
          >
            <Bell size={19} />
            {unread > 0 && (
              <span className="absolute -right-0.5 -top-0.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-accent-500 px-1 text-[10px] font-bold leading-none text-white ring-2 ring-white dark:ring-neutral-950">
                <bdi>{unread > 9 ? '9+' : formatCount(unread)}</bdi>
              </span>
            )}
          </Link>}
          {!user ? (
            <div className="flex items-center gap-2">
              <Link
                to="/auth?mode=login"
                className="hidden rounded-xl px-3 py-2 text-sm font-bold text-neutral-700 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800 sm:inline-flex"
              >
                تسجيل الدخول
              </Link>
              <Link
                to="/auth?mode=signup"
                className="inline-flex min-h-11 items-center rounded-xl bg-primary-600 px-4 py-2 text-sm font-bold text-white hover:bg-primary-700"
              >
                ابدأ مجاناً
              </Link>
            </div>
          ) : (
          <div className="relative">
            <button
              ref={accountButtonRef}
              onClick={() => setAccountOpen((open) => !open)}
              aria-expanded={accountOpen}
              aria-haspopup="menu"
              aria-controls="web-account-menu"
              aria-label="قائمة الحساب"
              className="flex h-11 items-center gap-2 rounded-xl border border-neutral-200 px-1.5 transition hover:border-primary-300 hover:bg-neutral-50 dark:border-neutral-800 dark:hover:border-primary-700 dark:hover:bg-neutral-900"
            >
              <span className="flex h-7 w-7 items-center justify-center overflow-hidden rounded-lg bg-gradient-to-br from-primary-500 to-primary-700 text-white">
                {profile?.avatar ? (
                  <img src={profile.avatar} alt="" className="h-full w-full object-cover" />
                ) : (
                  <UserRound size={16} />
                )}
              </span>
              <ChevronDown size={14} className={`hidden text-neutral-500 dark:text-neutral-400 transition-transform sm:block ${accountOpen ? 'rotate-180' : ''}`} />
            </button>
            {accountOpen && (
              <div
                ref={accountMenuRef}
                id="web-account-menu"
                role="menu"
                className="absolute left-0 top-[calc(100%+10px)] z-50 w-64 overflow-hidden rounded-2xl border border-neutral-200 bg-white p-2 shadow-2xl dark:border-neutral-800 dark:bg-neutral-900"
              >
                  <div className="border-b border-neutral-100 px-3 py-2.5 dark:border-neutral-800">
                    <p className="truncate text-sm font-extrabold text-neutral-900 dark:text-white" dir="auto">{displayName}</p>
                    <p className="truncate text-[11px] text-neutral-500 dark:text-neutral-400" dir="ltr">{user?.email}</p>
                  </div>
                  <NavLink role="menuitem" to="/profile" onClick={() => setAccountOpen(false)} className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-neutral-700 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800">
                    <UserRound size={17} /> الملف الشخصي
                  </NavLink>
                  <NavLink role="menuitem" to="/settings" onClick={() => setAccountOpen(false)} className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-neutral-700 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800">
                    <Settings2 size={17} /> الإعدادات
                  </NavLink>
                  {isAdmin && (
                    <NavLink role="menuitem" to="/admin" onClick={() => setAccountOpen(false)} className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-primary-700 hover:bg-primary-50 dark:text-primary-300 dark:hover:bg-primary-900/20">
                      <ShieldCheck size={17} /> لوحة الأدمن
                    </NavLink>
                  )}
                  <button role="menuitem" onClick={handleSignOut} className="flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-error-600 hover:bg-error-50 dark:text-error-400 dark:hover:bg-error-900/20">
                    <LogOut size={17} /> تسجيل الخروج
                  </button>
              </div>
            )}
          </div>
          )}
        </div>
      </div>

      {/* Website section navigation on small/medium screens; the APK uses a bottom bar instead. */}
      <nav aria-label="أقسام الموقع" className="no-scrollbar flex gap-1 overflow-x-auto border-t border-neutral-100 px-4 py-2 xl:hidden dark:border-neutral-800/70">
        {headerNavItems.map((item) => (
          <NavLink
            key={item.path}
            to={item.path}
            end={item.path === '/'}
            className={({ isActive }) =>
              `whitespace-nowrap rounded-lg px-3 py-1.5 text-xs font-bold transition-colors ${
                isActive
                  ? 'bg-primary-600 text-white'
                  : 'text-neutral-500 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800'
              }`
            }
          >
            {item.label}
          </NavLink>
        ))}
      </nav>
    </header>
  );
}
