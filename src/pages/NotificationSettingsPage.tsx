import { useEffect, useState, useCallback } from 'react';
import { Layout } from '@/components/layout';
import { Card, CardHeader } from '@/components/ui';
import {
  Bell, BellOff, Lightbulb, Clock, Target, ChevronLeft, AlertCircle, Zap,
  PauseCircle, CalendarClock,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { interestLabels } from '@/lib/interests';
import {
  ensureNotificationSettings,
  updateNotificationSettings,
  subscribeToPush,
  unsubscribeFromPush,
  getPushPermission,
  isNativePush,
  resumePushForUser,
  NOTIFICATION_TYPE_OPTIONS,
  type NotificationSettings,
  type NotificationType,
} from '@/lib/notifications';

const allInterests = Object.keys(interestLabels);

export default function NotificationSettingsPage() {
  const { user } = useAuth();
  const [settings, setSettings] = useState<NotificationSettings | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [pushStatus, setPushStatus] = useState<NotificationPermission>('default');

  const loadSettings = useCallback(async () => {
    if (!user) return;
    setLoading(true);
    // Repair a missing/rotated token before reading the saved state, so the
    // screen never reports "enabled" while the device cannot receive push.
    await resumePushForUser(user.id);
    let s = await ensureNotificationSettings(user.id);
    const browserZone = Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
    if (s && 'timezone' in s && s.timezone !== browserZone) {
      await updateNotificationSettings(user.id, { timezone: browserZone });
      s = { ...s, timezone: browserZone };
    }
    setSettings(s);
    setPushStatus(await getPushPermission());
    setLoading(false);
  }, [user]);

  useEffect(() => {
    loadSettings();
  }, [loadSettings]);

  const updateSetting = async <K extends keyof NotificationSettings>(
    key: K,
    value: NotificationSettings[K]
  ) => {
    if (!user || !settings) return;
    if (!(key in settings)) return;
    setSaving(true);
    setSettings({ ...settings, [key]: value });
    await updateNotificationSettings(user.id, { [key]: value } as Partial<NotificationSettings>);
    setSaving(false);
  };

  // The digest Edge Function reads `types_enabled`, not these two master
  // switches. Keep both in sync so turning a master switch off really stops
  // that notification type.
  const updateMasterToggle = async (
    key: 'daily_tip_enabled' | 'reminder_enabled',
    value: boolean,
    type: NotificationType
  ) => {
    if (!user || !settings || saving) return;
    const current = settings.types_enabled?.length
      ? settings.types_enabled
      : NOTIFICATION_TYPE_OPTIONS.map((option) => option.key);
    const types = value
      ? Array.from(new Set([...current, type]))
      : current.filter((item) => item !== type);
    setSettings({ ...settings, [key]: value, types_enabled: types });
    setSaving(true);
    await updateNotificationSettings(user.id, {
      [key]: value,
      types_enabled: types,
    } as Partial<NotificationSettings>);
    setSaving(false);
  };

  const handlePushToggle = async () => {
    if (!user || !settings) return;
    if (settings.push_enabled) {
      await unsubscribeFromPush(user.id);
      setSettings({ ...settings, push_enabled: false });
    } else {
      setSaving(true);
      const success = await subscribeToPush(user.id);
      setSaving(false);
      if (success) {
        setSettings({ ...settings, push_enabled: true });
        setPushStatus(await getPushPermission());
      }
    }
  };

  const toggleCategory = (cat: string) => {
    if (!settings) return;
    const current = settings.categories || [];
    const updated = current.includes(cat)
      ? current.filter((c) => c !== cat)
      : [...current, cat];
    updateSetting('categories', updated);
  };

  const isTypeEnabled = (key: NotificationType): boolean => {
    if (!settings?.types_enabled?.length) return true;
    return settings.types_enabled.includes(key);
  };

  const toggleType = (key: NotificationType) => {
    if (!settings) return;
    const current: NotificationType[] = settings.types_enabled?.length
      ? settings.types_enabled
      : NOTIFICATION_TYPE_OPTIONS.map((option) => option.key);
    const updated = current.includes(key)
      ? current.filter((item) => item !== key)
      : [...current, key];
    updateSetting('types_enabled', updated);
  };

  const pauseUntil = async (days: number) => {
    if (!settings || !user) return;
    const until = days > 0
      ? new Date(Date.now() + days * 24 * 60 * 60 * 1000).toISOString()
      : null;
    setSaving(true);
    setSettings({ ...settings, paused_until: until });
    await updateNotificationSettings(user.id, { paused_until: until });
    setSaving(false);
  };

  const snoozeUntil = async (minutes: number) => {
    if (!settings || !user) return;
    const until = new Date(Date.now() + minutes * 60 * 1000).toISOString();
    setSaving(true);
    setSettings({ ...settings, snooze_until: until });
    await updateNotificationSettings(user.id, { snooze_until: until });
    setSaving(false);
  };

  const smartPauseActive = Boolean(
    (settings?.paused_until && Date.parse(settings.paused_until) > Date.now())
    || (settings?.snooze_until && Date.parse(settings.snooze_until) > Date.now()),
  );

  if (loading) {
    return (
      <Layout title="إعدادات الإشعارات">
        <div className="flex items-center justify-center py-20">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
        </div>
      </Layout>
    );
  }

  return (
    <Layout title="إعدادات الإشعارات">
      {/* Push notification card */}
      <Card className="mb-6">
        <CardHeader
          title="إشعارات الجهاز"
          subtitle="إشعارات حقيقية على الأندرويد والمتصفح والتطبيق المثبّت، حتى لو كانت الصفحة مغلقة"
        />
        <div className="space-y-4">
          <div className="flex items-center justify-between p-4 rounded-xl bg-neutral-50 dark:bg-neutral-800/50">
            <div className="flex items-center gap-3">
              <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${
                settings?.push_enabled
                  ? 'bg-success-100 dark:bg-success-900/30 text-success-600'
                  : 'bg-neutral-200 dark:bg-neutral-700 text-neutral-500 dark:text-neutral-400'
              }`}>
                {settings?.push_enabled ? <Bell size={20} /> : <BellOff size={20} />}
              </div>
              <div>
                <p className="font-semibold text-neutral-900 dark:text-white">
                  تفعيل الإشعارات
                </p>
                <p className="text-xs text-neutral-500 dark:text-neutral-400">
                  {pushStatus === 'denied'
                    ? 'تم رفض الإذن — فعّله من إعدادات الجهاز أو المتصفح'
                    : settings?.push_enabled
                    ? `الإشعارات مفعّلة على ${isNativePush() ? 'هذا الجهاز' : 'المتصفح'}`
                    : 'اضغط لتفعيل الإشعارات'}
                </p>
                {settings?.push_enabled && (
                  <p className="text-[11px] font-semibold text-success-600 dark:text-success-400 mt-0.5">
                    {isNativePush()
                      ? settings.device_token ? 'جاهز للإرسال إلى الجهاز' : 'جارٍ تسجيل الجهاز…'
                      : settings.push_subscription ? 'جاهز للإرسال إلى المتصفح' : 'جارٍ تسجيل المتصفح…'}
                  </p>
                )}
              </div>
            </div>
            <button
              onClick={handlePushToggle}
              disabled={saving || pushStatus === 'denied'}
              className={`relative w-12 h-7 rounded-full transition-all ${
                settings?.push_enabled ? 'bg-success-500' : 'bg-neutral-300 dark:bg-neutral-600'
              } ${pushStatus === 'denied' ? 'opacity-50 cursor-not-allowed' : ''}`}
            >
              <span className={`absolute top-1 w-5 h-5 rounded-full bg-white transition-all ${
                settings?.push_enabled ? 'left-1' : 'right-1'
              }`} />
            </button>
          </div>

          {pushStatus === 'denied' && (
            <div className="flex items-start gap-2 p-3 rounded-xl bg-error-50 dark:bg-error-900/20 text-error-600 dark:text-error-400 text-sm">
              <AlertCircle size={18} className="flex-shrink-0 mt-0.5" />
              <p>
                تم رفض إذن الإشعارات. لتشغيلها، اسمح بالإشعارات من إعدادات التطبيق أو المتصفح ثم ارجع هنا.
              </p>
            </div>
          )}

          <p className="text-[11px] leading-relaxed text-neutral-500 dark:text-neutral-400">
            الإشعارات هنا مرتبطة بأحداث حقيقية في التطبيق: نصيحة اليوم، مهامك، إنجازاتك، حلقات المقدمين اللي بتتابعهم، وتحديثات صدى. لا توجد إشعارات تجريبية.
          </p>
        </div>
      </Card>

      {/* Daily tip toggle */}
      <Card className="mb-6">
        <CardHeader
          title="النصيحة اليومية"
          subtitle="استلم نصيحة أو اقتباس ملهم كل يوم"
        />
        <div className="flex items-center justify-between p-4 rounded-xl bg-neutral-50 dark:bg-neutral-800/50">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-xl bg-accent-100 dark:bg-accent-900/30 text-accent-600 flex items-center justify-center">
              <Lightbulb size={20} />
            </div>
            <div>
              <p className="font-semibold text-neutral-900 dark:text-white">النصيحة اليومية</p>
              <p className="text-xs text-neutral-500 dark:text-neutral-400">
                تظهر في الصفحة الرئيسية وترسل كإشعار
              </p>
            </div>
          </div>
          <button
            onClick={() => updateMasterToggle('daily_tip_enabled', !settings?.daily_tip_enabled, 'tip')}
            className={`relative w-12 h-7 rounded-full transition-all ${
              settings?.daily_tip_enabled ? 'bg-success-500' : 'bg-neutral-300 dark:bg-neutral-600'
            }`}
          >
            <span className={`absolute top-1 w-5 h-5 rounded-full bg-white transition-all ${
              settings?.daily_tip_enabled ? 'left-1' : 'right-1'
            }`} />
          </button>
        </div>
      </Card>

      {/* Reminder settings */}
      <Card className="mb-6">
        <CardHeader
          title="تذكير المهام"
          subtitle="تذكير يومي بمهامك غير المكتملة"
        />
        <div className="space-y-4">
          <div className="flex items-center justify-between p-4 rounded-xl bg-neutral-50 dark:bg-neutral-800/50">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 flex items-center justify-center">
                <Target size={20} />
              </div>
              <div>
                <p className="font-semibold text-neutral-900 dark:text-white">تذكير المهام</p>
                <p className="text-xs text-neutral-500 dark:text-neutral-400">
                  تذكير بمهام اليوم غير المكتملة
                </p>
              </div>
            </div>
            <button
              onClick={() => updateMasterToggle('reminder_enabled', !settings?.reminder_enabled, 'reminder')}
              className={`relative w-12 h-7 rounded-full transition-all ${
                settings?.reminder_enabled ? 'bg-success-500' : 'bg-neutral-300 dark:bg-neutral-600'
              }`}
            >
              <span className={`absolute top-1 w-5 h-5 rounded-full bg-white transition-all ${
                settings?.reminder_enabled ? 'left-1' : 'right-1'
              }`} />
            </button>
          </div>

          {settings?.reminder_enabled && (
            <div className="flex items-center gap-3 p-4 rounded-xl bg-neutral-50 dark:bg-neutral-800/50">
              <div className="w-10 h-10 rounded-xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 flex items-center justify-center">
                <Clock size={20} />
              </div>
              <div className="flex-1">
                <p className="font-semibold text-neutral-900 dark:text-white">وقت التذكير</p>
                <p className="text-xs text-neutral-500 dark:text-neutral-400">
                  اختر الوقت المفضّل للتذكير اليومي
                </p>
              </div>
              <input
                type="time"
                value={settings?.reminder_time || '08:00'}
                onChange={(e) => updateSetting('reminder_time', e.target.value)}
                className="px-3 py-2 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm font-bold"
                dir="ltr"
              />
            </div>
          )}
        </div>
      </Card>

      {/* Smart reminder controls */}
      <Card className="mb-6">
        <CardHeader
          title="تذكير ذكي ومرن"
          subtitle="إيقاف مؤقت للتوقف بهدوء، أو تأجيل تذكيرك عند الانشغال"
        />
        <div className="space-y-4">
          {smartPauseActive && (
            <div className="flex items-start gap-3 rounded-xl bg-primary-50 p-3 text-sm text-primary-800 dark:bg-primary-900/20 dark:text-primary-200">
              <CalendarClock size={18} className="mt-0.5 shrink-0" />
              <div>
                <p className="font-bold">التذكيرات مؤقتة الآن</p>
                <p className="mt-0.5 text-xs opacity-80">
                  لن تفقد سلسلتك أو تتراجع أهدافك بسبب الإيقاف المؤقت.
                </p>
              </div>
            </div>
          )}

          <div>
            <p className="mb-2 text-xs font-bold text-neutral-500 dark:text-neutral-400">إيقاف مؤقت</p>
            <div className="flex flex-wrap gap-2">
              {[
                { label: 'يوم واحد', days: 1 },
                { label: 'أسبوع', days: 7 },
                { label: 'إلغاء الإيقاف', days: 0 },
              ].map((option) => (
                <button
                  key={option.label}
                  type="button"
                  disabled={saving}
                  onClick={() => void pauseUntil(option.days)}
                  className="inline-flex items-center justify-center gap-1.5 rounded-xl border border-neutral-200 px-2 py-2.5 text-xs font-bold text-neutral-700 hover:border-primary-300 hover:text-primary-600 disabled:opacity-50 dark:border-neutral-700 dark:text-neutral-300"
                >
                  {option.days === 0 ? <Bell size={14} /> : <PauseCircle size={14} />}
                  {option.label}
                </button>
              ))}
            </div>
          </div>

          <div>
            <p className="mb-2 text-xs font-bold text-neutral-500 dark:text-neutral-400">أعد تذكيري لاحقاً</p>
            <div className="flex flex-wrap gap-2">
              {[30, 60, 180].map((minutes) => (
                <button
                  key={minutes}
                  type="button"
                  disabled={saving}
                  onClick={() => void snoozeUntil(minutes)}
                  className="rounded-xl border border-neutral-200 px-2 py-2.5 text-xs font-bold text-neutral-700 hover:border-primary-300 hover:text-primary-600 disabled:opacity-50 dark:border-neutral-700 dark:text-neutral-300"
                >
                  {minutes < 60 ? `${minutes} دقيقة` : minutes === 60 ? 'ساعة واحدة' : '٣ ساعات'}
                </button>
              ))}
            </div>
          </div>

          <div className="flex items-center justify-between gap-3 rounded-xl bg-neutral-50 p-4 dark:bg-neutral-800/50">
            <div>
              <p className="text-sm font-semibold text-neutral-900 dark:text-white">نافذة تذكير مرنة</p>
              <p className="mt-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                يمكن إرسال التذكير خلال النافذة دون ضغط على وقت واحد دقيق
              </p>
            </div>
            <button
              type="button"
              disabled={saving}
              onClick={() => updateSetting('flexible_reminders', settings?.flexible_reminders === false)}
              className={`relative h-7 w-12 shrink-0 rounded-full transition-all ${
                settings?.flexible_reminders !== false ? 'bg-success-500' : 'bg-neutral-300 dark:bg-neutral-600'
              }`}
              aria-label="تفعيل النافذة المرنة للتذكير"
            >
              <span className={`absolute top-1 h-5 w-5 rounded-full bg-white transition-all ${
                settings?.flexible_reminders !== false ? 'left-1' : 'right-1'
              }`} />
            </button>
          </div>

          {settings?.flexible_reminders !== false && (
            <div className="flex items-center justify-between gap-3 rounded-xl border border-neutral-100 p-3 dark:border-neutral-800">
              <p className="text-xs font-bold text-neutral-600 dark:text-neutral-300">مدة النافذة</p>
              <select
                value={Math.min(240, Math.max(15, settings?.flexible_window_minutes || 60))}
                onChange={(event) => updateSetting('flexible_window_minutes', Number(event.target.value))}
                disabled={saving}
                className="rounded-xl border border-neutral-200 bg-white px-3 py-2 text-sm font-bold text-neutral-700 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-200"
              >
                {[15, 30, 60, 90, 120, 180, 240].map((minutes) => (
                  <option key={minutes} value={minutes}>
                    {minutes < 60 ? `${minutes} دقيقة` : `${minutes / 60} ساعة`}
                  </option>
                ))}
              </select>
            </div>
          )}
        </div>
      </Card>

      {/* Tip categories */}
      <Card className="mb-6">
        <CardHeader
          title="مجالات النصائح"
          subtitle="اختر المجالات التي تهمك لتظهر نصائحها"
        />
        <div className="flex flex-wrap gap-2">
          {allInterests.map((key) => {
            const selected = (settings?.categories || []).includes(key);
            return (
              <button
                key={key}
                onClick={() => toggleCategory(key)}
                className={`px-3 py-2 rounded-xl text-sm font-semibold transition-all ${
                  selected
                    ? 'bg-primary-600 text-white'
                    : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-200 dark:hover:bg-neutral-700'
                }`}
              >
                {interestLabels[key]}
              </button>
            );
          })}
        </div>
        {(settings?.categories || []).length === 0 && (
          <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-3">
            لم تختر مجالات محددة — ستظهر نصائح من كل المجالات
          </p>
        )}
      </Card>

      {/* Per-type preferences */}
      <Card className="mb-6">
        <CardHeader
          title="أنواع الإشعارات"
          subtitle="اختر بالظبط اللي يهمّك — الباقي مش هيوصلك"
        />
        <div className="grid gap-2 sm:grid-cols-2">
          {NOTIFICATION_TYPE_OPTIONS.map((option) => {
            const enabled = isTypeEnabled(option.key);
            return (
              <button
                key={option.key}
                onClick={() => toggleType(option.key)}
                className="flex items-center justify-between gap-3 p-3 rounded-xl bg-neutral-50 dark:bg-neutral-800/50 hover:bg-neutral-100 dark:hover:bg-neutral-800 transition-all"
              >
                <span className="text-sm font-semibold text-neutral-700 dark:text-neutral-200">{option.label}</span>
                <span className={`relative w-10 h-6 rounded-full transition-all flex-shrink-0 ${
                  enabled ? 'bg-success-500' : 'bg-neutral-300 dark:bg-neutral-600'
                }`}>
                  <span className={`absolute top-1 w-4 h-4 rounded-full bg-white transition-all ${
                    enabled ? 'left-1' : 'right-1'
                  }`} />
                </span>
              </button>
            );
          })}
        </div>
      </Card>

      {/* Streak reminder info */}
      <Card className="mb-6">
        <CardHeader title="تذكير السلسلة" />
        <div className="flex items-start gap-3 p-4 rounded-xl bg-orange-50 dark:bg-orange-900/20">
          <div className="w-10 h-10 rounded-xl bg-orange-100 dark:bg-orange-900/30 text-orange-600 flex items-center justify-center flex-shrink-0">
            <Zap size={20} />
          </div>
          <div>
            <p className="font-semibold text-neutral-900 dark:text-white text-sm">
              رسائل تشجيعية تلقائية
            </p>
            <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-1">
              إذا انقطعت سلسلتك اليومية، ستصلك رسالة تشجيعية تحفزك للعودة. تقدر توقفها من «أنواع الإشعارات».
            </p>
          </div>
        </div>
      </Card>

      {/* Back button */}
      <Link to="/profile" className="inline-block">
        <span className="inline-flex items-center gap-2 text-sm font-semibold text-primary-600 dark:text-primary-400 hover:underline">
          <ChevronLeft size={16} className="rotate-180" />
          العودة للملف الشخصي
        </span>
      </Link>
    </Layout>
  );
}
