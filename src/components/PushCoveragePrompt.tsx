import { useCallback, useEffect, useState } from 'react';
import { BellRing, X } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import {
  getNotificationSettings,
  getPushPermission,
  isNativePush,
  subscribeToPush,
} from '@/lib/notifications';
import { isWebApp } from '@/lib/platform';

const DISMISS_PREFIX = 'sada:push-prompt-dismissed:';

/**
 * Push can only reach a device after the user grants permission. This is a
 * truthful, dismissible prompt: it never claims notifications are on and never
 * stores a fake token. Real notifications only arrive when a real event
 * happens (daily tip, missions, achievements, new episodes, updates).
 */
export function PushCoveragePrompt() {
  const { user } = useAuth();
  const userId = user?.id;
  const [visible, setVisible] = useState(false);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState<string | null>(null);

  useEffect(() => {
    if (!userId) {
      setVisible(false);
      return;
    }
    if (localStorage.getItem(`${DISMISS_PREFIX}${userId}`) === '1') {
      setVisible(false);
      return;
    }
    let active = true;
    void (async () => {
      try {
        const [settings, permission] = await Promise.all([
          getNotificationSettings(userId),
          getPushPermission(),
        ]);
        const hasDevice = isNativePush()
          ? Boolean(settings?.device_token)
          : Boolean(settings?.push_subscription);
        if (active) setVisible(!settings?.push_enabled && !hasDevice && permission !== 'denied');
      } catch {
        // A failed read must never become a reason to hide the option.
        if (active) setVisible(true);
      }
    })();
    return () => { active = false; };
  }, [userId]);

  const dismiss = useCallback(() => {
    if (userId) localStorage.setItem(`${DISMISS_PREFIX}${userId}`, '1');
    setVisible(false);
  }, [userId]);

  const enable = useCallback(async () => {
    if (!userId || busy) return;
    setBusy(true);
    setMessage(null);
    const ok = await subscribeToPush(userId);
    if (!ok) {
      setMessage('لم يتم تفعيل الإشعارات. تأكد من السماح بالإذن ثم حاول مرة أخرى.');
      setBusy(false);
      return;
    }
    // No synthetic notification: the next real event is the proof of delivery.
    dismiss();
    setBusy(false);
  }, [busy, userId, dismiss]);

  if (!visible) return null;

  return (
    <div className="mb-6 flex flex-col gap-3 rounded-2xl border border-primary-200 bg-primary-50 p-4 text-sm text-primary-900 dark:border-primary-800 dark:bg-primary-900/20 dark:text-primary-100 sm:flex-row sm:items-center">
      <div className="flex flex-1 items-start gap-3">
        <span className="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-xl bg-primary-600 text-white">
          <BellRing size={20} />
        </span>
        <div>
          <p className="font-extrabold">{isWebApp ? 'فعّل إشعارات المتصفح من صدى' : 'فعّل إشعارات صدى على جهازك'}</p>
          <p className="mt-0.5 text-xs leading-relaxed text-primary-700 dark:text-primary-300">
            {isWebApp
              ? 'ستصلك النصائح والتذكيرات وإشعارات إنجازاتك عبر المتصفح حتى عند إغلاق الصفحة، وسيفتح كل إشعار الصفحة المرتبطة به.'
              : 'ستصلك النصائح والتذكيرات وإشعارات إنجازاتك حتى عند إغلاق التطبيق، وسيفتح كل إشعار الصفحة المرتبطة به.'}
          </p>
          {message && <p className="mt-1 text-xs font-semibold">{message}</p>}
        </div>
      </div>
      <div className="flex items-center gap-2 sm:flex-shrink-0">
        <button
          type="button"
          onClick={() => { void enable(); }}
          disabled={busy}
          className="rounded-xl bg-primary-600 px-4 py-2 text-xs font-bold text-white transition hover:bg-primary-700 disabled:opacity-60"
        >
          {busy ? 'جارٍ التفعيل…' : 'تفعيل الآن'}
        </button>
        <button
          type="button"
          onClick={dismiss}
          aria-label="إخفاء اقتراح الإشعارات"
          className="rounded-xl p-2 text-primary-600 transition hover:bg-primary-100 dark:text-primary-300 dark:hover:bg-primary-800"
        >
          <X size={16} />
        </button>
      </div>
    </div>
  );
}
