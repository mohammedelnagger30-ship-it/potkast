import { Home, Mic, Users, Target, Trophy, TrendingUp, Bell, User, Download, Settings2, Heart, type LucideIcon } from 'lucide-react';

export interface NavItem {
  label: string;
  path: string;
  icon: LucideIcon;
}

export const navItems: NavItem[] = [
  { label: 'الرئيسية', path: '/', icon: Home },
  { label: 'البودكاست', path: '/podcasts', icon: Mic },
  { label: 'المقدمون', path: '/hosts', icon: Users },
  { label: 'المهام', path: '/missions', icon: Target },
  { label: 'المتصدرون', path: '/leaderboard', icon: Trophy },
  { label: 'تقدّمي', path: '/progress', icon: TrendingUp },
  { label: 'التنزيلات', path: '/downloads', icon: Download },
  { label: 'المفضلة', path: '/favorites', icon: Heart },
  { label: 'الإشعارات', path: '/notifications', icon: Bell },
  { label: 'الملف الشخصي', path: '/profile', icon: User },
  { label: 'الإعدادات', path: '/settings', icon: Settings2 },
];

// Bottom nav fits ~5 items on small screens; the full list lives in the sidebar
const mobilePaths = new Set(['/', '/podcasts', '/hosts', '/missions', '/leaderboard', '/progress']);

export const mobileNavItems: NavItem[] = navItems.filter((i) => mobilePaths.has(i.path));

// The website is a browsing experience, not a phone app: its top bar carries
// the sections people actually visit on a desktop. Account tools stay in the menu.
export const webNavItems: NavItem[] = navItems.filter((item) => [
  '/', '/podcasts', '/hosts', '/missions', '/leaderboard', '/progress',
].includes(item.path));
