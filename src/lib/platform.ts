/**
 * Single source of truth for "where is this build running?".
 *
 * The web app and the APK share the same domain logic (auth, catalog, progress,
 * missions) but they are different products: the APK is a native mobile player,
 * the website is a desktop-first listening platform. Feature gating must use
 * this module instead of user-agent sniffing so behaviour is predictable.
 */
import { Capacitor } from '@capacitor/core';

export type RuntimePlatform = 'web' | 'android' | 'ios';

const detected = Capacitor.getPlatform() as RuntimePlatform;

export const runtimePlatform: RuntimePlatform = detected;
export const isNativeApp = detected !== 'web';
export const isAndroidApp = detected === 'android';
export const isWebApp = detected === 'web';

/** True only for a real desktop-sized viewport, regardless of native/web. */
export function isDesktopViewport(): boolean {
  if (typeof window === 'undefined') return false;
  return window.matchMedia('(min-width: 1024px)').matches;
}

export function isTouchDevice(): boolean {
  if (typeof window === 'undefined') return false;
  return window.matchMedia('(hover: none), (pointer: coarse)').matches;
}
