import { Home, Mic, Users, Target, Trophy, TrendingUp, Bell, User, Download, Settings2, Heart, Route, CircleGauge, NotebookPen, type LucideIcon } from 'lucide-react';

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
  { label: 'مسارات التعلّم', path: '/learning-paths', icon: Route },
  { label: 'عجلة الحياة', path: '/life-wheel', icon: CircleGauge },
  { label: 'مذكراتي', path: '/journal', icon: NotebookPen },
  { label: 'التنزيلات', path: '/downloads', icon: Download },
  { label: 'المفضلة', path: '/favorites', icon: Heart },
  { label: 'الإشعارات', path: '/notifications', icon: Bell },
  { label: 'الملف الشخصي', path: '/profile', icon: User },
  { label: 'الإعدادات', path: '/settings', icon: Settings2 },
];

// Bottom nav fits 5 comfortable thumb targets on small screens.
const mobilePaths = new Set(['/', '/podcasts', '/missions', '/learning-paths', '/profile']);

export const mobileNavItems: NavItem[] = navItems.filter((i) => mobilePaths.has(i.path));

// The website is a browsing experience, not a phone app: its top bar carries
// the sections people actually visit on a desktop. Account tools stay in the menu.
export const webNavItems: NavItem[] = navItems.filter((item) => [
  '/', '/podcasts', '/hosts', '/learning-paths', '/life-wheel', '/progress',
].includes(item.path));
