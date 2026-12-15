import { trackEvent } from '@/lib/analytics';

interface LayoutShiftEntry extends PerformanceEntry {
  value: number;
  hadRecentInput: boolean;
}

interface EventTimingEntry extends PerformanceEntry {
  duration: number;
  interactionId?: number;
}

let started = false;
let clsValue = 0;
let clsSessionTracked = false;

function observeOnce(
  type: string,
  onEntry: (entry: PerformanceEntry) => void,
): void {
  if (!('PerformanceObserver' in window)) return;
  try {
    const observer = new PerformanceObserver((list) => {
      const entries = list.getEntries();
      entries.forEach(onEntry);
    });
    observer.observe({ type, buffered: true });
  } catch {
    // Unsupported metric or entry type; do not affect the page.
  }
}

export function startWebVitals(): void {
  if (started) return;
  started = true;

  observeOnce('largest-contentful-paint', (entry) => {
    trackEvent('web_vital_lcp', { valueMs: Math.round(entry.startTime) });
  });

  observeOnce('layout-shift', (entry) => {
    const shift = entry as LayoutShiftEntry;
    if (!shift.hadRecentInput) clsValue += shift.value;
    if (!clsSessionTracked && clsValue > 0) {
      clsSessionTracked = true;
      const idleWindow = window as Window & {
        requestIdleCallback?: (callback: () => void) => number;
      };
      idleWindow.requestIdleCallback?.(() => {
        trackEvent('web_vital_cls', { value: Number(clsValue.toFixed(4)) });
      });
    }
  });

  observeOnce('event', (entry) => {
    const eventEntry = entry as EventTimingEntry;
    if (typeof eventEntry.interactionId === 'number' && eventEntry.interactionId > 0) {
      trackEvent('web_vital_inp', { valueMs: Math.round(eventEntry.duration) });
    }
  });

  const navigation = performance.getEntriesByType('navigation')[0] as PerformanceNavigationTiming | undefined;
  if (navigation) {
    trackEvent('web_vital_ttfb', { valueMs: Math.round(navigation.responseStart) });
  }

  observeOnce('paint', (entry) => {
    if (entry.name === 'first-contentful-paint') {
      trackEvent('web_vital_fcp', { valueMs: Math.round(entry.startTime) });
    }
  });
}
