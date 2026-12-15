/**
 * Privacy-friendly conversion measurement: no cookies, no third-party script,
 * no identifiers and no personal data. Events stay in this browser session
 * until a consented backend is connected.
 *
 * TODO(product): forward these events to an approved privacy-first endpoint
 * (or a self-hosted counter) once the data-retention decision is made.
 */
export type LandingEventName =
  | 'hero_view'
  | 'cta_primary_click'
  | 'cta_secondary_click'
  | 'signup_start'
  | 'signup_form_view'
  | 'demo_task_revealed'
  | 'catalog_link_click'
  | 'faq_open'
  | 'web_vital_lcp'
  | 'web_vital_cls'
  | 'web_vital_inp'
  | 'web_vital_fcp'
  | 'web_vital_ttfb';

export interface LandingEvent {
  name: LandingEventName;
  at: string;
  props?: Record<string, string | number | boolean>;
}

const STORAGE_KEY = 'sada:landing-events:v1';
const MAX_EVENTS = 50;

export function trackEvent(name: LandingEventName, props?: LandingEvent['props']): void {
  const event: LandingEvent = { name, at: new Date().toISOString(), ...(props ? { props } : {}) };

  try {
    const raw = sessionStorage.getItem(STORAGE_KEY);
    const events: LandingEvent[] = raw ? (JSON.parse(raw) as LandingEvent[]) : [];
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify([...events.slice(-(MAX_EVENTS - 1)), event]));
  } catch {
    // Private mode / quota: the event still exists for this render.
  }

  window.dispatchEvent(new CustomEvent<LandingEvent>('sada:analytics', { detail: event }));
}
