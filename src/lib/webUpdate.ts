/**
 * Silent browser updates.
 *
 * Every Vercel deploy stamps a new id into sw.js. The browser picks it up on
 * navigation (and whenever the tab is focused), installs it, activates it
 * immediately, and this module reloads the open tab once so the user sees the
 * new build on the same URL. No dialog, no APK, no new link.
 */

import { registerServiceWorker } from '@/lib/notifications';

let started = false;
let reloading = false;
// First-ever install must not reload; only a real update of an existing page does.
let hadController = false;

function reloadOnce(): void {
  if (reloading) return;
  reloading = true;
  window.location.reload();
}

export function startSilentWebUpdates(): void {
  if (started || !('serviceWorker' in navigator)) return;
  started = true;
  hadController = !!navigator.serviceWorker.controller;

  void registerServiceWorker().then((reg) => {
    if (!reg) return;
    // Keep the registration fresh when the user comes back to the tab.
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState !== 'visible') return;
      void reg.update().catch(() => undefined);
    });
  });

  navigator.serviceWorker.addEventListener('controllerchange', () => {
    if (hadController) {
      reloadOnce();
      return;
    }
    hadController = !!navigator.serviceWorker.controller;
  });
}
