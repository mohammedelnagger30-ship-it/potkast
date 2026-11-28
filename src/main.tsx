import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import App from './App.tsx';
import { ThemeProvider } from '@/context/ThemeContext';
import { TextScaleProvider } from '@/context/TextScaleContext';
import { AuthProvider } from '@/context/AuthContext';
import { AudioPlayerProvider } from '@/context/AudioPlayerContext';
import { DownloadProvider } from '@/context/DownloadContext';
import { ProgressProvider } from '@/context/ProgressContext';
import { UpdateProvider } from '@/context/UpdateContext';
import { warmQuickPlayFromCache } from '@/lib/quickPlay';
import { initializePushAutoResume } from '@/lib/notifications';
import { startSilentWebUpdates } from '@/lib/webUpdate';
import './index.css';

// One entry point for SW registration, FCM listeners, auth-driven token repair
// and subscription renewal. No notification wiring depends on window.load.
initializePushAutoResume();
// Attach the update listener before React renders so a fast SW activation
// cannot be missed. Browser deploys apply silently on the same URL.
startSilentWebUpdates();

// The inline boot shell owns the very first paint. Hand over only after React
// has produced a frame so the user never sees an empty #root.
function finishBoot() {
  const shell = document.getElementById('boot-shell');
  if (!shell || shell.classList.contains('is-ready')) return;
  shell.classList.add('is-ready');
  const remove = () => shell.remove();
  shell.addEventListener('transitionend', remove, { once: true });
  window.setTimeout(remove, 260);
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

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <ThemeProvider>
      <TextScaleProvider>
        <AuthProvider>
          <UpdateProvider>
            <DownloadProvider>
              <ProgressProvider>
                <AudioPlayerProvider>
                  <BrowserRouter>
                    <App />
                  </BrowserRouter>
                </AudioPlayerProvider>
              </ProgressProvider>
            </DownloadProvider>
          </UpdateProvider>
        </AuthProvider>
      </TextScaleProvider>
    </ThemeProvider>
  </StrictMode>
);

window.requestAnimationFrame(() => window.requestAnimationFrame(finishBoot));
