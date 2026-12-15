import { Capacitor } from '@capacitor/core';
import { PushNotifications } from '@capacitor/push-notifications';
import type { PluginListenerHandle } from '@capacitor/core';
import { supabase } from '@/lib/supabase';
import { localDateKey } from '@/lib/appDate';
import { interestToCategoryMap } from '@/types/podcast';
import type { User } from '@supabase/supabase-js';

export interface Tip {
  id: string;
  text_ar: string;
  author_or_source: string;
  category_id: string | null;
  type: 'advice' | 'quote' | 'verse' | 'hadith' | 'fact';
}

export const NOTIFICATION_TYPE_OPTIONS = [
  { key: 'tip', label: 'النصيحة اليومية' },
  { key: 'reminder', label: 'تذكير المهام' },
  { key: 'streak_lost', label: 'تذكير السلسلة' },
  { key: 'mission_assigned', label: 'مهام جديدة' },
  { key: 'mission_completed', label: 'إكمال المهام' },
  { key: 'achievement', label: 'الإنجازات' },
  { key: 'new_episode', label: 'حلقات جديدة' },
  { key: 'app_update', label: 'تحديثات التطبيق' },
  { key: 'admin', label: 'إشعارات صدى' },
] as const;

export type NotificationType = (typeof NOTIFICATION_TYPE_OPTIONS)[number]['key'];

export interface NotificationSettings {
  user_id: string;
  daily_tip_enabled: boolean;
  reminder_enabled: boolean;
  reminder_time: string;
  categories: string[];
  push_enabled: boolean;
  types_enabled?: NotificationType[] | null;
  timezone?: string | null;
  device_token?: string | null;
  push_platform?: string | null;
  push_subscription?: unknown | null;
  paused_until?: string | null;
  snooze_until?: string | null;
  flexible_reminders?: boolean | null;
  flexible_window_minutes?: number | null;
}

const DAILY_TIP_CACHE_KEY = 'sada:daily-tip';
const VAPID_PUBLIC_KEY =
  'BIij6eq0bU5E9F5lYd7p7p0GPTdxMoJ2kQmaHhTlooV7j3AoK9DfEaRUr039F2hBD83jhLi31laZRgCdrjWbMe4';
const FCM_CHANNEL_ID = 'sada-notifications';
const RESUME_THROTTLE_MS = 60_000;

function urlBase64ToUint8Array(base64String: string): Uint8Array {
  const padding = '='.repeat((4 - (base64String.length % 4)) % 4);
  const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(base64);
  return Uint8Array.from(raw, (char) => char.charCodeAt(0));
}

async function getCurrentWebPushSubscription(
  registration: ServiceWorkerRegistration,
): Promise<PushSubscription> {
  let subscription = await registration.pushManager.getSubscription();
  if (subscription) {
    const applicationServerKey = subscription.options.applicationServerKey;
    const expectedKey = urlBase64ToUint8Array(VAPID_PUBLIC_KEY);
    const actualKey = applicationServerKey ? new Uint8Array(applicationServerKey) : null;
    const matches = actualKey
      && actualKey.length === expectedKey.length
      && actualKey.every((byte, index) => byte === expectedKey[index]);
    if (!matches) {
      await subscription.unsubscribe();
      subscription = null;
    }
  }
  if (!subscription) {
    subscription = await registration.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY),
    });
  }
  return subscription;
}

function withTimeout<T>(promise: Promise<T>, ms: number, fallback: T): Promise<T> {
  return new Promise((resolve, reject) => {
    const timer = window.setTimeout(() => resolve(fallback), ms);
    promise.then(
      (value) => { window.clearTimeout(timer); resolve(value); },
      (error) => { window.clearTimeout(timer); reject(error); },
    );
  });
}

export async function getDailyTip(user: User, interests: string[]): Promise<Tip | null> {
  // Use a deterministic seed based on the date so the tip is consistent for the day.
  const today = localDateKey();
  const dayHash = today.split('-').reduce((acc, part) => acc + parseInt(part, 10), 0);
  const cacheKey = `${DAILY_TIP_CACHE_KEY}:${today}:${[...interests].sort().join(',')}`;

  try {
    const cached = localStorage.getItem(cacheKey);
    if (cached) return JSON.parse(cached) as Tip;
  } catch {
    // Cache is optional — fall through to the network.
  }

  const interestCategoryNames = interests.map((i) => interestToCategoryName(i)).filter(Boolean);

  // Categories and tips are independent. Fetch them together instead of making
  // three sequential round trips on every cold start.
  const [categoriesRes, tipsRes] = await Promise.all([
    supabase
      .from('categories')
      .select('id')
      .in('name_ar', interestCategoryNames.length > 0 ? interestCategoryNames : ['__none__']),
    supabase.from('tips').select('id, text_ar, author_or_source, category_id, type'),
  ]);

  const allTips = (tipsRes.data || []) as Tip[];
  if (allTips.length === 0) return null;

  const catIds = (categoriesRes.data || []).map((c) => c.id);
  const interestTips = catIds.length > 0
    ? allTips.filter((tip) => tip.category_id && catIds.includes(tip.category_id))
    : [];
  const pool = interestTips.length > 0 ? interestTips : allTips;
  const tip = pool[dayHash % pool.length];

  try {
    localStorage.setItem(cacheKey, JSON.stringify(tip));
  } catch {
    // Storage may be disabled — the tip still works for this session.
  }
  return tip;
}

function interestToCategoryName(interest: string): string | null {
  return interestToCategoryMap[interest] || null;
}

export async function getNotificationSettings(userId: string): Promise<NotificationSettings | null> {
  const { data } = await supabase
    .from('notification_settings')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();
  return data as NotificationSettings | null;
}

export async function ensureNotificationSettings(userId: string): Promise<NotificationSettings> {
  // Upsert instead of insert: two tabs (or a first login and the auth trigger)
  // can create the row at the same time without throwing a duplicate-key error.
  const { error } = await supabase
    .from('notification_settings')
    .upsert({ user_id: userId }, { onConflict: 'user_id', ignoreDuplicates: true });
  if (error) console.error('Ensuring notification settings failed', error.message);
  const settings = await getNotificationSettings(userId);
  return settings as NotificationSettings;
}

export async function updateNotificationSettings(
  userId: string,
  updates: Partial<NotificationSettings>
): Promise<void> {
  const { error } = await supabase
    .from('notification_settings')
    .update({ ...updates, updated_at: new Date().toISOString() })
    .eq('user_id', userId);
  if (error) console.error('Saving notification settings failed', error.message);
}

/**
 * Client-side events (currently app updates) go through the same owner-checked
 * RPC as server events, so the user's per-type switches are always respected.
 * Wording and destination come from `notificationCopy.ts`.
 */
export async function createNotification(
  userId: string,
  type: string,
  title: string,
  body: string,
  link: string | null = null
): Promise<void> {
  const { error } = await supabase.rpc('create_notification_event', {
    p_user_id: userId,
    p_type: type,
    p_title: title,
    p_body: body,
    p_link: link,
  });
  if (error) throw new Error(error.message);
}

export async function getUnreadNotificationCount(userId: string): Promise<number> {
  const { count } = await supabase
    .from('notifications')
    .select('*', { count: 'exact', head: true })
    .eq('user_id', userId)
    .eq('read', false);
  return count || 0;
}

// --- Web Push + Android FCM -------------------------------------------------

export function isNativePush(): boolean {
  return Capacitor.isNativePlatform();
}

let webRegistrationPromise: Promise<ServiceWorkerRegistration | null> | null = null;

/** Register once and reuse the promise so subscribing never races boot. */
export function registerServiceWorker(): Promise<ServiceWorkerRegistration | null> {
  if (isNativePush() || !('serviceWorker' in navigator)) return Promise.resolve(null);
  if (!webRegistrationPromise) {
    webRegistrationPromise = (async () => {
      try {
        const existing = await navigator.serviceWorker.getRegistration('/');
        // updateViaCache: none makes the browser revalidate sw.js itself on each
        // navigation, which is how a new Vercel deploy becomes visible.
        const registration = existing || await navigator.serviceWorker.register('/sw.js', {
          scope: '/',
          updateViaCache: 'none',
        });
        return await withTimeout(navigator.serviceWorker.ready, 10_000, registration);
      } catch (error) {
        console.error('Service worker registration failed', error);
        webRegistrationPromise = null; // allow a retry on the next action
        return null;
      }
    })();
  }
  return webRegistrationPromise;
}

let latestNativeToken: string | null = null;
let nativeInitPromise: Promise<void> | null = null;
let autoResumeStarted = false;
const lastResumeAt = new Map<string, number>();

async function saveNativeToken(userId: string, token: string): Promise<boolean> {
  const { error } = await supabase
    .from('notification_settings')
    .update({
      push_enabled: true,
      push_platform: 'android',
      device_token: token,
      push_subscription: null,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', userId);
  if (error) {
    console.error('Saving FCM token failed', error.message);
    return false;
  }
  return true;
}

async function saveWebSubscription(userId: string, subscription: unknown): Promise<boolean> {
  const { error } = await supabase
    .from('notification_settings')
    .update({
      push_enabled: true,
      push_platform: 'web',
      push_subscription: subscription,
      device_token: null,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', userId);
  if (error) {
    console.error('Saving push subscription failed', error.message);
    return false;
  }
  return true;
}

async function withCurrentUser(action: (userId: string) => Promise<void>): Promise<void> {
  const { data } = await supabase.auth.getSession();
  if (data.session?.user) await action(data.session.user.id);
}

function safePushUrl(url: unknown): string {
  if (typeof url === 'string' && url.startsWith('/') && !url.startsWith('//')) return url;
  return '/notifications';
}

async function openPushUrl(url: unknown): Promise<void> {
  window.location.assign(safePushUrl(url));
}

/**
 * Wire token refresh and notification taps once, for the whole app session.
 * The token is cached even before login, so signing in later still registers
 * the device instead of silently losing the FCM token.
 */
export async function initializeNativePush(): Promise<void> {
  if (!isNativePush()) return;
  if (nativeInitPromise) return nativeInitPromise;

  nativeInitPromise = (async () => {
    await PushNotifications.addListener('registration', ({ value }) => {
      latestNativeToken = value;
      void withCurrentUser(async (userId) => { await saveNativeToken(userId, value); });
    });
    await PushNotifications.addListener('registrationError', (error) => {
      console.error('Push registration failed', error.error);
    });
    await PushNotifications.addListener('pushNotificationReceived', () => {
      // The OS already displayed the notification; let the UI refresh its badge.
      window.dispatchEvent(new CustomEvent('sada:push-received'));
    });
    await PushNotifications.addListener('pushNotificationActionPerformed', (event) => {
      void openPushUrl(event.notification.data?.url ?? event.notification.link);
    });
  })().catch((error) => {
    console.error('Initializing native push failed', error);
    nativeInitPromise = null; // retry on the next attempt
  });

  return nativeInitPromise;
}

/** Boot-time wiring: SW, native listeners, auth-driven repair, SW messages. */
export function initializePushAutoResume(): void {
  if (autoResumeStarted) return;
  autoResumeStarted = true;

  void registerServiceWorker();
  void initializeNativePush();

  supabase.auth.onAuthStateChange((event, session) => {
    if (session?.user && (event === 'SIGNED_IN' || event === 'TOKEN_REFRESHED')) {
      void resumePushForUser(session.user.id);
    }
    if (event === 'SIGNED_OUT') latestNativeToken = null;
  });

  if (!isNativePush() && 'serviceWorker' in navigator) {
    navigator.serviceWorker.addEventListener('message', (event) => {
      const data = event.data;
      if (data?.type === 'push-subscription-renewed') {
        void withCurrentUser(async (userId) => { await saveWebSubscription(userId, data.subscription); });
      } else if (data?.type === 'push-subscription-lost') {
        void withCurrentUser(async (userId) => {
          lastResumeAt.delete(userId);
          await resumePushForUser(userId);
        });
      } else if (data?.type === 'navigate') {
        window.location.assign(safePushUrl(data.url));
      }
    });
  }
}

/**
 * Repair push state after a cold start/reinstall: if settings say push is on
 * but the device/browser has no token or subscription, recreate it.
 */
export async function resumePushForUser(userId: string): Promise<void> {
  const now = Date.now();
  if (now - (lastResumeAt.get(userId) || 0) < RESUME_THROTTLE_MS) return;
  lastResumeAt.set(userId, now);

  try {
    const settings = await getNotificationSettings(userId);
    if (!settings?.push_enabled) return;

    // The device/browser is the only source of truth for the user's timezone.
    // Sync it on every cold start so the daily reminder fires at the right
    // local hour even for users who never opened the settings screen.
    const timezone = Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
    if (settings.timezone !== timezone) {
      await updateNotificationSettings(userId, { timezone });
    }

    if (await getPushPermission() !== 'granted') return;

    if (isNativePush()) {
      await initializeNativePush();
      if (!settings.device_token || latestNativeToken !== settings.device_token) {
        await PushNotifications.register();
        if (latestNativeToken && latestNativeToken !== settings.device_token) {
          await saveNativeToken(userId, latestNativeToken);
        }
      }
      return;
    }

    const registration = await registerServiceWorker();
    if (!registration) return;
    const subscription = await getCurrentWebPushSubscription(registration);
    if (JSON.stringify(subscription.toJSON()) !== JSON.stringify(settings.push_subscription)) {
      await saveWebSubscription(userId, subscription.toJSON());
    }
  } catch (error) {
    console.error('Resuming push failed', error);
    lastResumeAt.delete(userId);
  }
}

export async function getPushPermission(): Promise<NotificationPermission> {
  if (isNativePush()) {
    const status = await PushNotifications.checkPermissions();
    if (status.receive === 'granted') return 'granted';
    if (status.receive === 'denied') return 'denied';
    return 'default';
  }
  if (!('Notification' in window)) return 'denied';
  return Notification.permission;
}

export async function requestPushPermission(): Promise<NotificationPermission> {
  if (isNativePush()) {
    const current = await PushNotifications.checkPermissions();
    if (current.receive === 'granted') return 'granted';
    const requested = await PushNotifications.requestPermissions();
    return requested.receive === 'granted' ? 'granted' : 'denied';
  }
  if (!('Notification' in window)) return 'denied';
  if (Notification.permission === 'granted') return 'granted';
  if (Notification.permission === 'denied') return 'denied';
  return await Notification.requestPermission();
}

async function subscribeNativePush(userId: string): Promise<boolean> {
  await initializeNativePush();
  if (await requestPushPermission() !== 'granted') return false;

  try {
    await PushNotifications.createChannel({
      id: FCM_CHANNEL_ID,
      name: 'صدى',
      description: 'النصائح والتذكيرات وإنجازات صدى',
      importance: 4,
      visibility: 1,
      sound: 'default',
      vibration: true,
    });
  } catch {
    // The channel already exists with the same settings — harmless.
  }

  try {
    // Attach the listeners BEFORE register(): otherwise a fast FCM response can
    // arrive first and the old code waited 20s then reported a false failure.
    const token = await new Promise<string>((resolve, reject) => {
      let settled = false;
      const handles: PluginListenerHandle[] = [];
      const finish = (fn: () => void) => {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        void Promise.all(handles.map((handle) => handle.remove())).catch(() => undefined);
        fn();
      };
      const timer = window.setTimeout(
        () => finish(() => reject(new Error('Push registration timed out'))),
        25_000,
      );
      void (async () => {
        try {
          handles.push(await PushNotifications.addListener('registration', ({ value }) => {
            finish(() => resolve(value));
          }));
          handles.push(await PushNotifications.addListener('registrationError', (error) => {
            finish(() => reject(new Error(error.error)));
          }));
          await PushNotifications.register();
        } catch (error) {
          finish(() => reject(error));
        }
      })();
    });

    latestNativeToken = token;
    const saved = await saveNativeToken(userId, token);
    if (saved) lastResumeAt.set(userId, Date.now());
    return saved;
  } catch (error) {
    console.error('Native push subscription failed', error);
    return false;
  }
}

async function subscribeWebPush(userId: string): Promise<boolean> {
  if (await requestPushPermission() !== 'granted') return false;
  const registration = await registerServiceWorker();
  if (!registration) return false;

  try {
    const subscription = await getCurrentWebPushSubscription(registration);
    const saved = await saveWebSubscription(userId, subscription.toJSON());
    if (saved) lastResumeAt.set(userId, Date.now());
    return saved;
  } catch (error) {
    console.error('Web push subscription failed', error);
    return false;
  }
}

export async function subscribeToPush(userId: string): Promise<boolean> {
  return isNativePush() ? subscribeNativePush(userId) : subscribeWebPush(userId);
}

export async function unsubscribeFromPush(userId: string): Promise<void> {
  if (isNativePush()) {
    await PushNotifications.unregister();
    latestNativeToken = null;
  } else if ('serviceWorker' in navigator) {
    const registration = await registerServiceWorker();
    const subscription = await registration?.pushManager.getSubscription();
    if (subscription) await subscription.unsubscribe();
  }

  lastResumeAt.set(userId, Date.now());
  await supabase
    .from('notification_settings')
    .update({
      push_enabled: false,
      push_platform: null,
      push_subscription: null,
      device_token: null,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', userId);
}

/** Works on desktop, installed PWAs and Android Chrome via the service worker. */
export async function showLocalNotification(title: string, body: string): Promise<void> {
  const options: NotificationOptions = {
    body,
    icon: '/icon-192.png',
    badge: '/icon-192.png',
    dir: 'rtl',
    lang: 'ar',
    tag: 'sada-local',
    data: { url: '/notifications' },
  };
  try {
    if (!isNativePush() && 'serviceWorker' in navigator) {
      const registration = await registerServiceWorker();
      if (registration) {
        await registration.showNotification(title, options);
        return;
      }
    }
    if ('Notification' in window && Notification.permission === 'granted') {
      new Notification(title, options);
    }
  } catch (error) {
    console.error('Local notification failed', error);
  }
}
