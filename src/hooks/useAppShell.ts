import { isNativeApp } from '@/lib/platform';
import { useIsDesktop } from './useMediaQuery';

export type AppShell = 'desktop' | 'mobile';

/**
 * The APK is always the mobile player. The website is desktop-first on a real
 * desktop viewport, but on a phone it uses the same mobile shell as the APK.
 * Product differences (no APK wording, no /updates, browser-notification copy)
 * stay gated by isWebApp — they do not depend on the shell.
 */
export function useAppShell(): AppShell {
  const isDesktop = useIsDesktop();
  if (isNativeApp || !isDesktop) return 'mobile';
  return 'desktop';
}
