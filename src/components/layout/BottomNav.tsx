import { NavLink } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { mobileNavItems } from './navConfig';

export function BottomNav() {
  const { user } = useAuth();
  const items = user ? mobileNavItems : mobileNavItems.filter((item) => item.public);

  return (
    <nav className="lg:hidden fixed bottom-0 inset-x-0 z-50 glass-effect border-t border-neutral-200 dark:border-neutral-800 pb-[env(safe-area-inset-bottom)]">
      <div className="flex items-center justify-around h-[62px] px-1">
        {items.map((item) => (
          <NavLink
            key={item.path}
            to={item.path}
            end={item.path === '/'}
            className={({ isActive }) =>
              `flex flex-1 min-w-0 flex-col items-center justify-center gap-0.5 px-0.5 py-1 rounded-lg transition-all duration-200 ${
                isActive
                  ? 'text-primary-600 dark:text-primary-400'
                  : 'text-neutral-600 dark:text-neutral-400'
              }`
            }
          >
            {({ isActive }) => (
              <>
                <div
                  aria-hidden="true"
                  className={`flex items-center justify-center w-10 h-7 rounded-full transition-all duration-200 ${
                    isActive ? 'bg-primary-100 dark:bg-primary-900/40' : ''
                  }`}
                >
                  <item.icon size={20} />
                </div>
                <span className="w-full truncate px-0.5 text-center text-[11px] font-semibold leading-tight">{item.shortLabel ?? item.label}</span>
              </>
            )}
          </NavLink>
        ))}
      </div>
    </nav>
  );
}
