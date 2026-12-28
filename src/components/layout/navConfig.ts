import { Home, Mic, Users, UsersRound, Target, Trophy, TrendingUp, Bell, User, Download, Settings2, Heart, Route, CircleGauge, NotebookPen, Clapperboard, type LucideIcon } from 'lucide-react';

export type NavGroupId = 'listen' | 'grow' | 'account';

export interface NavItem {
  label: string;
  /** Shorter label for the 5-slot mobile bottom bar. */
  shortLabel?: string;
  path: string;
  icon: LucideIcon;
  group: NavGroupId;
  /** Public pages can be shown to signed-out visitors. */
  public?: boolean;
}

export const navGroupLabels: Record<NavGroupId, string> = {
  listen: 'الاستماع والاستكشاف',
  grow: 'النمو والمهام',
  account: 'حسابك',
};

export const navItems: NavItem[] = [
  { label: 'الرئيسية', path: '/', icon: Home, group: 'listen', public: true },
  { label: 'البودكاست', path: '/podcasts', icon: Mic, group: 'listen', public: true },
  { label: 'ريلز صدى', path: '/reels', icon: Clapperboard, group: 'listen', public: true },
  { label: 'المقدمون', path: '/hosts', icon: Users, group: 'listen', public: true },
  { label: 'المهام', path: '/missions', icon: Target, group: 'grow' },
  { label: 'مسارات التعلّم', path: '/learning-paths', icon: Route, group: 'grow' },
  { label: 'مذكراتي', path: '/journal', icon: NotebookPen, group: 'grow' },
  { label: 'عجلة الحياة', path: '/life-wheel', icon: CircleGauge, group: 'grow' },
  { label: 'تقدّمي', path: '/progress', icon: TrendingUp, group: 'grow' },
  { label: 'تحديات الأصدقاء', path: '/challenges', icon: UsersRound, group: 'grow' },
  { label: 'المتصدرون', path: '/leaderboard', icon: Trophy, group: 'grow' },
  { label: 'التنزيلات', path: '/downloads', icon: Download, group: 'account' },
  { label: 'المفضلة', path: '/favorites', icon: Heart, group: 'account' },
  { label: 'الإشعارات', path: '/notifications', icon: Bell, group: 'account' },
  { label: 'الملف الشخصي', shortLabel: 'حسابي', path: '/profile', icon: User, group: 'account' },
  { label: 'الإعدادات', path: '/settings', icon: Settings2, group: 'account' },
];

// Bottom nav fits 5 comfortable thumb targets on small screens. Reels replaces
// the missions slot as the third target: it is the most-used media surface.
const mobilePaths = new Set(['/', '/podcasts', '/reels', '/missions', '/profile']);

export const mobileNavItems: NavItem[] = navItems.filter((i) => mobilePaths.has(i.path));

// Website top navigation: keep it focused and public-safe. Account/personal
// sections stay in the account menu to avoid dead-end auth redirects for visitors.
export const webNavItems: NavItem[] = navItems.filter((item) => [
  '/', '/podcasts', '/reels', '/hosts',
].includes(item.path));

export const webNavItemsSignedIn: NavItem[] = navItems.filter((item) => [
  '/', '/podcasts', '/reels', '/hosts', '/leaderboard', '/progress',
].includes(item.path));

export function visibleNavItems(isSignedIn: boolean): NavItem[] {
  return isSignedIn ? navItems : navItems.filter((item) => item.public);
}

export function groupedNavItems(isSignedIn: boolean): Array<{
  id: NavGroupId;
  label: string;
  items: NavItem[];
}> {
  const visible = visibleNavItems(isSignedIn);
  const order: NavGroupId[] = ['listen', 'grow', 'account'];
  return order
    .map((id) => ({
      id,
      label: navGroupLabels[id],
      items: visible.filter((item) => item.group === id),
    }))
    .filter((group) => group.items.length > 0);
}
