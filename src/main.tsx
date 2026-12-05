import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import App from './App.tsx';
import { ThemeProvider } from '@/context/ThemeContext';
import { TextScaleProvider } from '@/context/TextScaleContext';
import { AuthProvider } from '@/context/AuthContext';
import { AudioPlayerProvider } from '@/context/AudioPlayerContext';
import { VideoPlayerProvider } from '@/context/VideoPlayerContext';
import { DownloadProvider } from '@/context/DownloadContext';
import { ProgressProvider } from '@/context/ProgressContext';
import { UpdateProvider } from '@/context/UpdateContext';
import { warmQuickPlayFromCache } from '@/lib/quickPlay';
import { initializePushAutoResume } from '@/lib/notifications';
import { startSilentWebUpdates } from '@/lib/webUpdate';
import './index.css';

// The inline boot shell owns the very first paint. Hand over only after React
// has produced a frame so the user never sees an empty #root.
declare global {
  interface Window {
    __sadaBootReady?: boolean;
    __sadaBootFail?: () => void;
    Capacitor?: { isNativePlatform?: () => boolean };
  }
}

let bootFailed = false;

function reportBootFailure(error: unknown): void {
  console.error('Sada boot failed', error);
  bootFailed = true;
  window.__sadaBootFail?.();
}

function finishBoot() {
  if (bootFailed) return;
  window.__sadaBootReady = true;
  const diag = (window as Window & { __sadaBootDiag?: { ready?: boolean } }).__sadaBootDiag;
  if (diag) diag.ready = true;
  const shell = document.getElementById('boot-shell');
  if (!shell || shell.classList.contains('is-ready')) return;
  shell.classList.add('is-ready');
  const remove = () => shell.remove();
  shell.addEventListener('transitionend', remove, { once: true });
  window.setTimeout(remove, 260);
}

/**
 * Old Android builds registered a service worker unconditionally. If one
 * survives an APK update it can serve a stale shell/asset and leave the boot
 * animation on screen forever. Native builds load everything from the APK, so
 * no service worker is needed there — remove any leftover registration and
 * its cached shell in the background. The inline watchdog also does this
 * before this bundle is evaluated.
 */
function cleanNativeServiceWorker(): void {
  if (!('serviceWorker' in navigator) || !window.Capacitor?.isNativePlatform?.()) return;
  void navigator.serviceWorker.getRegistrations().then((registrations) => {
    void Promise.all(registrations.map((registration) => registration.unregister()));
  }).catch(() => undefined);
  if ('caches' in window) {
    void caches.keys().then((keys) => {
      void Promise.all(keys.filter((key) => key.startsWith('nammy-')).map((key) => caches.delete(key)));
    }).catch(() => undefined);
  }
}

try {
  // One entry point for SW registration, FCM listeners, auth-driven token
  // repair and subscription renewal. No notification wiring depends on load.
  initializePushAutoResume();
  // Attach the update listener before React renders so a fast SW activation
  // cannot be missed. Browser deploys apply silently on the same URL.
  startSilentWebUpdates();
  cleanNativeServiceWorker();
} catch (error) {
  reportBootFailure(error);
}

// Only seed the small cached copy after first paint. The 280KB network index
// is fetched lazily when the user actually browses/plays a podcast, so it no
// longer competes with the first screen and its images on cold starts.
const startIndexLoad = () => { warmQuickPlayFromCache(); };
const idleCallback = (window as Window & {
  requestIdleCallback?: (cb: () => void, opts?: { timeout: number }) => number;
}).requestIdleCallback;
if (typeof idleCallback === 'function') {
  idleCallback.call(window, startIndexLoad, { timeout: 1500 });
} else {
  window.setTimeout(startIndexLoad, 300);
}

try {
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <ThemeProvider>
        <TextScaleProvider>
          <AuthProvider>
            <UpdateProvider>
              <DownloadProvider>
                <ProgressProvider>
                  <AudioPlayerProvider>
                    <VideoPlayerProvider>
                        <BrowserRouter>
                          <App />
                        </BrowserRouter>
                    </VideoPlayerProvider>
                  </AudioPlayerProvider>
                </ProgressProvider>
              </DownloadProvider>
            </UpdateProvider>
          </AuthProvider>
        </TextScaleProvider>
      </ThemeProvider>
    </StrictMode>
  );
} catch (error) {
  reportBootFailure(error);
}

if (!bootFailed) {
  window.requestAnimationFrame(() => window.requestAnimationFrame(finishBoot));
  // A WebView that never paints (backgrounded at launch, throttled tab) may not
  // fire rAF. The timer guarantees the shell still hands over.
  window.setTimeout(finishBoot, 600);
}
