import { useEffect, useRef, useState } from 'react';
import { Moon, Sun, Bell, Download, Settings2, UserRound, ShieldCheck, Menu, X, LogOut } from 'lucide-react';
import { Link, NavLink, useNavigate } from 'react-router-dom';
import { useTheme } from '@/context/ThemeContext';
import { useAuth } from '@/context/AuthContext';
import { useAdminStatus } from '@/lib/admin';
import { useUnreadNotifications } from '@/hooks/useUnreadNotifications';
import { groupedNavItems } from './navConfig';
import { levelFromXp } from '@/lib/gamification';
import { formatCount } from '@/lib/formatNumber';

export function Header({ title }: { title: string }) {
  const { theme, toggleTheme } = useTheme();
  const { user, profile, signOut } = useAuth();
  const { isAdmin } = useAdminStatus();
  const unreadNotifications = useUnreadNotifications();
  const navigate = useNavigate();
  const [menuOpen, setMenuOpen] = useState(false);
  const menuCloseRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!menuOpen) return undefined;
    const onBack = (event: Event) => {
      event.preventDefault();
      setMenuOpen(false);
    };
    const onEscape = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;
      setMenuOpen(false);
      document.querySelector<HTMLButtonElement>('button[aria-label="فتح القائمة"]')?.focus();
    };
    window.addEventListener('sada:back-button', onBack);
    document.addEventListener('keydown', onEscape);
    menuCloseRef.current?.focus();
    return () => {
      window.removeEventListener('sada:back-button', onBack);
      document.removeEventListener('keydown', onEscape);
    };
  }, [menuOpen]);
  const xp = profile?.xp ?? 0;
  const level = levelFromXp(xp);
  const displayName = user
    ? profile?.name?.trim() || user.email?.split('@')[0] || 'صدى'
    : 'مرحباً بك في صدى';
  const navGroups = groupedNavItems(Boolean(user));
  const handleSignOut = async () => {
    setMenuOpen(false);
    await signOut();
    navigate('/auth', { replace: true });
  };

  return (
    <>
    <header className="sticky top-0 z-40 glass-effect border-b border-neutral-200 pt-[env(safe-area-inset-top)] dark:border-neutral-800">
      <div className="flex items-center justify-between h-16 px-4 lg:px-8 gap-2">
        <h1 className="min-w-0 flex-1 truncate text-lg font-bold text-neutral-900 dark:text-neutral-100">{title}</h1>

        <div className="flex shrink-0 items-center gap-1 sm:gap-2">
          {user ? (
            <>
              <Link
                to="/downloads"
                className="flex items-center justify-center w-9 h-9 sm:w-10 sm:h-10 rounded-xl text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all duration-200"
                aria-label="المحفوظات والتنزيلات"
                title="المحفوظات والتنزيلات"
              >
                <Download size={20} />
              </Link>
              <Link
                to="/notifications"
                className="relative flex items-center justify-center w-9 h-9 sm:w-10 sm:h-10 rounded-xl text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all duration-200"
                aria-label={unreadNotifications > 0
                  ? unreadNotifications > 9
                    ? `الإشعارات، أكثر من ${formatCount(9)} غير مقروءة`
                    : `الإشعارات، ${formatCount(unreadNotifications)} غير مقروءة`
                  : 'الإشعارات'}
              >
                <Bell size={20} />
                {unreadNotifications > 0 && (
                  <span className="absolute -top-1 -right-1 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-accent-500 px-1 text-[10px] font-bold leading-none text-accent-contrast ring-2 ring-white dark:ring-neutral-900">
                    <bdi>{unreadNotifications > 9 ? '9+' : formatCount(unreadNotifications)}</bdi>
                  </span>
                )}
              </Link>
              {/* Profile lives in BottomNav on phones and Sidebar on wide screens.
                  Settings stays visible on sm+ tablets and in the drawer on phones. */}
              <Link
                to="/settings"
                className="hidden sm:flex items-center justify-center w-9 h-9 sm:w-10 sm:h-10 rounded-xl text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all duration-200"
                aria-label="الإعدادات"
              >
                <Settings2 size={20} />
              </Link>
              {isAdmin && (
                <Link
                  to="/admin"
                  className="flex items-center justify-center w-9 h-9 sm:w-10 sm:h-10 rounded-xl text-primary-600 hover:bg-primary-50 dark:text-primary-300 dark:hover:bg-primary-900/20 transition-all duration-200"
                  aria-label="لوحة الأدمن"
                  title="لوحة الأدمن"
                >
                  <ShieldCheck size={20} />
                </Link>
              )}
            </>
          ) : (
            <div className="flex items-center gap-1 sm:gap-2">
              <Link
                to="/auth?mode=login"
                className="hidden sm:inline-flex rounded-xl px-3 py-2 text-sm font-bold text-neutral-700 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800"
              >
                تسجيل الدخول
              </Link>
              <Link
                to="/auth?mode=signup"
                className="inline-flex rounded-xl bg-primary-600 px-3 py-2 text-sm font-bold text-white hover:bg-primary-700 sm:px-4"
              >
                ابدأ مجاناً
              </Link>
            </div>
          )}
          {/* The drawer carries the theme switch too; hiding it on phones keeps
              the sticky header from crowding out the page title. */}
          <button
            onClick={toggleTheme}
            className="hidden sm:flex items-center justify-center w-9 h-9 sm:w-10 sm:h-10 rounded-xl text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all duration-200"
            aria-label="تبديل الوضع"
          >
            {theme === 'light' ? <Moon size={20} /> : <Sun size={20} />}
          </button>
          <button
            onClick={() => setMenuOpen(true)}
            className="lg:hidden flex items-center justify-center w-11 h-11 rounded-xl text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all duration-200"
            aria-label="فتح القائمة"
            title="القائمة"
          >
            <Menu size={20} />
          </button>
        </div>
      </div>
    </header>

      {/* Mobile drawer — rendered outside the blurred header so it is not clipped */}
      {menuOpen && (
        <div className="fixed inset-0 z-[60] lg:hidden" onClick={() => setMenuOpen(false)}>
          <div className="absolute inset-0 bg-black/50" />
          <div
            className="absolute inset-y-0 right-0 w-72 max-w-[85vw] bg-white dark:bg-neutral-900 shadow-2xl flex flex-col animate-slide-in-right pt-[env(safe-area-inset-top)] pb-[env(safe-area-inset-bottom)]"
            onClick={(event) => event.stopPropagation()}
            role="dialog"
            aria-modal="true"
            aria-label="قائمة التنقل"
          >
            <div className="flex items-center justify-between px-5 h-16 border-b border-neutral-200 dark:border-neutral-800">
              <div className="flex min-w-0 items-center gap-2">
                {user && profile?.avatar ? (
                  <img
                    src={profile.avatar}
                    alt="صورتك الشخصية"
                    className="w-9 h-9 flex-shrink-0 rounded-xl object-cover"
                  />
                ) : (
                  <span className="w-9 h-9 flex-shrink-0 rounded-xl bg-primary-600 text-white flex items-center justify-center font-extrabold">
                    {user ? displayName.charAt(0) : <UserRound size={18} />}
                  </span>
                )}
                <div className="min-w-0">
                  <p className="truncate font-extrabold text-neutral-900 dark:text-white" dir="auto">{displayName}</p>
                  {user ? (
                    <p className="truncate text-[11px] text-neutral-500 dark:text-neutral-400">
                      المستوى <bdi>{formatCount(level)}</bdi> · <bdi>{formatCount(xp)}</bdi> نقطة
                    </p>
                  ) : <p className="truncate text-[11px] text-neutral-500 dark:text-neutral-400">تصفّح واستمع مجاناً</p>}
                </div>
              </div>
              <button
                ref={menuCloseRef}
                onClick={() => setMenuOpen(false)}
                className="p-2 rounded-lg text-neutral-600 dark:text-neutral-400 hover:bg-neutral-100 dark:hover:bg-neutral-800"
                aria-label="إغلاق القائمة"
              >
                <X size={20} />
              </button>
            </div>

            <nav aria-label="قائمة التنقل" className="flex-1 min-h-0 overflow-y-auto no-scrollbar px-3 py-4 space-y-4">
              {navGroups.map((group) => (
                <div key={group.id} className="space-y-1">
                  <p className="px-4 pb-1 text-[11px] font-bold text-neutral-400 dark:text-neutral-500">
                    {group.label}
                  </p>
                  {group.items.map((item) => (
                    <NavLink
                      key={item.path}
                      to={item.path}
                      end={item.path === '/'}
                      onClick={() => setMenuOpen(false)}
                      className={({ isActive }) =>
                        `flex items-center gap-3 px-4 py-2.5 rounded-xl font-semibold text-sm transition-all ${
                          isActive
                            ? 'bg-primary-600 text-primary-contrast'
                            : 'text-neutral-600 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800'
                        }`
                      }
                    >
                      <item.icon size={19} className="flex-shrink-0" />
                      <span className="min-w-0 truncate">{item.label}</span>
                    </NavLink>
                  ))}
                </div>
              ))}
              {user && isAdmin && (
                <NavLink
                  to="/admin"
                  onClick={() => setMenuOpen(false)}
                  className={({ isActive }) =>
                    `flex items-center gap-3 px-4 py-3 rounded-xl font-semibold text-sm transition-all ${
                      isActive
                        ? 'bg-primary-600 text-white'
                        : 'text-primary-600 hover:bg-primary-50 dark:text-primary-300 dark:hover:bg-primary-900/20'
                    }`
                  }
                >
                  <ShieldCheck size={20} className="flex-shrink-0" />
                  لوحة الأدمن
                </NavLink>
              )}
            </nav>

            <div className="border-t border-neutral-200 dark:border-neutral-800 p-3 space-y-1">
              {user && (
                <p className="px-4 py-1 text-xs text-neutral-500 dark:text-neutral-400 truncate" dir="ltr">{user.email}</p>
              )}
              <button
                onClick={toggleTheme}
                className="w-full flex items-center gap-3 px-4 py-3 rounded-xl font-semibold text-sm text-neutral-600 hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800"
              >
                {theme === 'light' ? <Moon size={20} /> : <Sun size={20} />}
                {theme === 'light' ? 'الوضع الليلي' : 'الوضع النهاري'}
              </button>
              {user ? (
                <button
                  onClick={() => void handleSignOut()}
                  className="w-full flex items-center gap-3 px-4 py-3 rounded-xl font-semibold text-sm text-error-600 hover:bg-error-50 dark:hover:bg-error-900/20"
                >
                  <LogOut size={20} />
                  تسجيل الخروج
                </button>
              ) : (
                <div className="grid gap-2 px-2 pt-2">
                  <Link
                    to="/auth?mode=login"
                    onClick={() => setMenuOpen(false)}
                    className="rounded-xl border border-neutral-200 px-4 py-3 text-center text-sm font-bold text-neutral-700 dark:border-neutral-700 dark:text-neutral-200"
                  >
                    تسجيل الدخول
                  </Link>
                  <Link
                    to="/auth?mode=signup"
                    onClick={() => setMenuOpen(false)}
                    className="rounded-xl bg-primary-600 px-4 py-3 text-center text-sm font-bold text-white"
                  >
                    ابدأ مجاناً
                  </Link>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </>
  );
}
