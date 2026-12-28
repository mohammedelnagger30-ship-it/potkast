import { useCallback, useEffect, useMemo, useState } from 'react';
import { AlertCircle, BookOpen, CalendarDays, Check, Clock3, Headphones, Loader2, RotateCw, Target } from 'lucide-react';
import { Card, CardHeader, ProgressBar } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { PROGRESS_CHANGED_EVENT } from '@/lib/progress';
import {
  adjustedWeeklyTarget,
  weeklyGoalPercent,
  type WeeklyActivityType,
  type WeeklyGoalPreferences,
  type WeeklyGoalProgress,
  type WeeklyGoalSummary,
} from '@/lib/weeklyGoals';
import { supabase } from '@/lib/supabase';

interface WeeklyGoalRpcResponse {
  success: boolean;
  timezone: string;
  today: string;
  weekStart: string;
  weekEnd: string;
  missedDays: number;
  goals: {
    listeningMinutes: number;
    completedEpisodes: number;
    activityType: WeeklyActivityType;
    activityCount: number;
    listeningDays: number;
  };
  progress: WeeklyGoalProgress;
}

const defaultGoals: WeeklyGoalPreferences = {
  listeningMinutes: 120,
  completedEpisodes: 2,
  activityType: 'reflection',
  activityCount: 2,
  listeningDays: 2,
};

function isValidSummary(value: WeeklyGoalRpcResponse | null): value is WeeklyGoalRpcResponse {
  return Boolean(
    value?.success
    && value.goals
    && value.progress
    && (value.goals.activityType === 'reflection' || value.goals.activityType === 'mission')
    && Number.isFinite(value.goals.listeningMinutes)
    && Number.isFinite(value.goals.completedEpisodes)
    && Number.isFinite(value.goals.activityCount)
    && Number.isFinite(value.goals.listeningDays)
    && Number.isFinite(value.progress.listenedSeconds)
    && Number.isFinite(value.progress.completedEpisodes)
    && Number.isFinite(value.progress.reflections)
    && Number.isFinite(value.progress.missions)
    && Number.isFinite(value.progress.listeningDays)
    && Number.isFinite(value.missedDays)
  );
}

function dateLabel(value: string) {
  const date = new Date(`${value}T12:00:00`);
  return Number.isNaN(date.getTime())
    ? value
    : date.toLocaleDateString('ar-EG', { day: 'numeric', month: 'short' });
}

function WeeklyMetric({
  icon: Icon,
  label,
  current,
  target,
  originalTarget,
  unit,
  displayCurrent,
  displayTarget,
}: {
  icon: typeof Headphones;
  label: string;
  current: number;
  target: number;
  originalTarget: number;
  unit: string;
  displayCurrent: string;
  displayTarget: string;
}) {
  const percent = weeklyGoalPercent(current, target);
  return (
    <Card className="p-4">
      <div className="mb-3 flex items-center gap-2">
        <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
          <Icon size={17} />
        </span>
        <p className="text-sm font-bold text-neutral-800 dark:text-neutral-100">{label}</p>
      </div>
      {target === 0 ? (
        <p className="text-sm text-neutral-500 dark:text-neutral-400">
          {originalTarget > 0
            ? 'أُعفيت من هذا الهدف لبقية الأسبوع بسبب الأيام الفائتة.'
            : 'هذا الهدف غير مفعّل.'}
        </p>
      ) : (
        <>
          <div className="mb-2 flex items-baseline justify-between gap-2">
            <p className="text-base font-extrabold text-neutral-900 dark:text-white">
              {displayCurrent}<span className="ms-1 text-xs font-medium text-neutral-600 dark:text-neutral-400">{unit}</span>
            </p>
            <p className="text-xs font-semibold text-neutral-500 dark:text-neutral-400">
              من {displayTarget} {unit}
            </p>
          </div>
          <ProgressBar value={percent} size="sm" variant="primary" />
          {target < originalTarget && (
            <p className="mt-2 text-[11px] text-accent-700 dark:text-accent-300">
              خُفّض المطلوب هذا الأسبوع من {originalTarget} إلى {target} {unit}.
            </p>
          )}
        </>
      )}
    </Card>
  );
}

export function WeeklyGoalsCard() {
  const { user } = useAuth();
  const [summary, setSummary] = useState<WeeklyGoalSummary | null>(null);
  const [draft, setDraft] = useState<WeeklyGoalPreferences>(defaultGoals);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const fetchSummary = useCallback(async (): Promise<WeeklyGoalSummary> => {
    const { data, error: rpcError } = await supabase.rpc('get_my_weekly_goal_summary');
    if (rpcError) throw new Error(rpcError.message);
    const result = data as WeeklyGoalRpcResponse | null;
    if (!isValidSummary(result)) throw new Error('استجابة أهداف الأسبوع غير مكتملة.');
    return {
      timezone: result.timezone,
      today: result.today,
      weekStart: result.weekStart,
      weekEnd: result.weekEnd,
      missedDays: Math.max(0, Math.floor(result.missedDays)),
      goals: {
        listeningMinutes: Math.max(0, Math.floor(result.goals.listeningMinutes)),
        completedEpisodes: Math.max(0, Math.floor(result.goals.completedEpisodes)),
        activityType: result.goals.activityType,
        activityCount: Math.max(0, Math.floor(result.goals.activityCount)),
        listeningDays: Math.max(0, Math.floor(result.goals.listeningDays)),
      },
      progress: {
        listenedSeconds: Math.max(0, Math.floor(result.progress.listenedSeconds)),
        completedEpisodes: Math.max(0, Math.floor(result.progress.completedEpisodes)),
        reflections: Math.max(0, Math.floor(result.progress.reflections)),
        missions: Math.max(0, Math.floor(result.progress.missions)),
        listeningDays: Math.max(0, Math.floor(result.progress.listeningDays)),
      },
    };
  }, []);

  const loadSummary = useCallback(async (showLoading = true) => {
    if (!user) return;
    if (showLoading) setLoading(true);
    setError(null);
    try {
      const next = await fetchSummary();
      setSummary(next);
      setDraft(next.goals);
    } catch (err) {
      console.error('Loading weekly goals failed:', err);
      setError(err instanceof Error ? err.message : 'تعذّر تحميل أهداف الأسبوع.');
    } finally {
      if (showLoading) setLoading(false);
    }
  }, [fetchSummary, user]);

  useEffect(() => {
    void loadSummary();
  }, [loadSummary]);

  useEffect(() => {
    let timer: number | undefined;
    const refresh = () => {
      if (timer) window.clearTimeout(timer);
      timer = window.setTimeout(() => { void loadSummary(false); }, 1200);
    };
    window.addEventListener(PROGRESS_CHANGED_EVENT, refresh);
    return () => {
      window.removeEventListener(PROGRESS_CHANGED_EVENT, refresh);
      if (timer) window.clearTimeout(timer);
    };
  }, [loadSummary]);

  const effective = useMemo(() => {
    if (!summary) return null;
    const missed = summary.missedDays;
    return {
      listeningMinutes: adjustedWeeklyTarget(summary.goals.listeningMinutes, missed),
      completedEpisodes: adjustedWeeklyTarget(summary.goals.completedEpisodes, missed),
      activityCount: adjustedWeeklyTarget(summary.goals.activityCount, missed),
      listeningDays: adjustedWeeklyTarget(summary.goals.listeningDays, missed),
    };
  }, [summary]);

  const saveGoals = async () => {
    if (!user) return;
    setSaving(true);
    setError(null);
    setNotice(null);
    try {
      const values = [
        draft.listeningMinutes,
        draft.completedEpisodes,
        draft.activityCount,
        draft.listeningDays,
      ];
      if (values.some((value) => !Number.isInteger(value) || value < 0)) {
        throw new Error('أدخل أرقاماً صحيحة غير سالبة للأهداف.');
      }
      if (draft.listeningMinutes > 1680) throw new Error('الحد الأقصى للاستماع هو 28 ساعة أسبوعياً.');
      if (draft.completedEpisodes > 70 || draft.activityCount > 70) {
        throw new Error('الحد الأقصى للأهداف العددية 70 أسبوعياً.');
      }
      if (draft.listeningDays > 7) throw new Error('عدد أيام الاستماع يجب ألا يتجاوز 7 أيام.');

      const { error: saveError } = await supabase
        .from('user_weekly_goals')
        .upsert({
          user_id: user.id,
          listening_minutes: draft.listeningMinutes,
          completed_episodes: draft.completedEpisodes,
          activity_type: draft.activityType,
          activity_count: draft.activityCount,
          listening_days: draft.listeningDays,
          updated_at: new Date().toISOString(),
        }, { onConflict: 'user_id' });
      if (saveError) throw saveError;

      const next = await fetchSummary();
      setSummary(next);
      setDraft(next.goals);
      setNotice('تم حفظ أهداف أسبوعك.');
    } catch (err) {
      console.error('Saving weekly goals failed:', err);
      setError(err instanceof Error ? err.message : 'تعذّر حفظ أهداف الأسبوع.');
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return (
      <Card className="mb-6 py-10 text-center">
        <Loader2 className="mx-auto animate-spin text-primary-600" size={24} />
        <p className="mt-2 text-sm text-neutral-600 dark:text-neutral-400">جارٍ تحميل أهداف الأسبوع...</p>
      </Card>
    );
  }

  if (!summary || !effective) {
    return (
      <Card className="mb-6 p-5">
        <div role="alert" className="flex items-start gap-3 text-sm text-rose-700 dark:text-rose-300">
          <AlertCircle size={18} className="mt-0.5 flex-shrink-0" />
          <div className="flex-1">
            <p className="font-bold">تعذّر تحميل أهداف الأسبوع</p>
            <p className="mt-1">{error || 'تحقّق من الاتصال وتطبيق ميجريشن الأهداف الأسبوعية.'}</p>
          </div>
          <button type="button" onClick={() => void loadSummary()} className="font-bold underline">إعادة المحاولة</button>
        </div>
      </Card>
    );
  }

  const activityTarget = summary.goals.activityType === 'reflection'
    ? summary.progress.reflections
    : summary.progress.missions;
  const activityLabel = summary.goals.activityType === 'reflection' ? 'التأملات' : 'المهام المكتملة';
  const activityIcon = summary.goals.activityType === 'reflection' ? BookOpen : Target;

  return (
    <section className="mb-6 space-y-4" aria-labelledby="weekly-goals-heading">
      <Card className="p-4 sm:p-5">
        <CardHeader
          title="أهدافك المرنة لهذا الأسبوع"
          subtitle={`من ${dateLabel(summary.weekStart)} إلى ${dateLabel(summary.weekEnd)} · أسبوع يبدأ يوم الاثنين`}
        />
        <p className="mb-4 text-xs leading-5 text-neutral-500 dark:text-neutral-400">
          اختَر ما يناسبك؛ أدخل 0 لإيقاف أي هدف. الساعات والحلقات والتأملات أو المهام وأيام الاستماع مستقلة عن السلسلة اليومية.
        </p>
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="space-y-1.5 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
            ساعات الاستماع في الأسبوع
            <input
              type="number"
              min={0}
              max={28}
              step={0.5}
              value={draft.listeningMinutes / 60}
              onChange={(event) => {
                const hours = Number(event.target.value);
                setDraft((current) => ({ ...current, listeningMinutes: Math.max(0, Math.round(hours * 60)) }));
                setNotice(null);
              }}
              className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 dark:border-neutral-700 dark:bg-neutral-900"
            />
          </label>
          <label className="space-y-1.5 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
            حلقات مكتملة في الأسبوع
            <input
              type="number"
              min={0}
              max={70}
              step={1}
              value={draft.completedEpisodes}
              onChange={(event) => {
                setDraft((current) => ({ ...current, completedEpisodes: Number(event.target.value) }));
                setNotice(null);
              }}
              className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 dark:border-neutral-700 dark:bg-neutral-900"
            />
          </label>
          <div className="grid grid-cols-2 gap-2">
            <label className="space-y-1.5 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
              نوع الهدف
              <select
                value={draft.activityType}
                onChange={(event) => {
                  setDraft((current) => ({ ...current, activityType: event.target.value as WeeklyActivityType }));
                  setNotice(null);
                }}
                className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 dark:border-neutral-700 dark:bg-neutral-900"
              >
                <option value="reflection">تأملات مكتوبة</option>
                <option value="mission">مهام مكتملة</option>
              </select>
            </label>
            <label className="space-y-1.5 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
              العدد الأسبوعي
              <input
                type="number"
                min={0}
                max={70}
                step={1}
                value={draft.activityCount}
                onChange={(event) => {
                  setDraft((current) => ({ ...current, activityCount: Number(event.target.value) }));
                  setNotice(null);
                }}
                className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 dark:border-neutral-700 dark:bg-neutral-900"
              />
            </label>
          </div>
          <label className="space-y-1.5 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
            عدد أيام الاستماع (مثلاً: استمع مرتين)
            <select
              value={draft.listeningDays}
              onChange={(event) => {
                setDraft((current) => ({ ...current, listeningDays: Number(event.target.value) }));
                setNotice(null);
              }}
              className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 dark:border-neutral-700 dark:bg-neutral-900"
            >
              {Array.from({ length: 8 }, (_, day) => <option key={day} value={day}>{day === 0 ? 'بدون هدف' : `${day} ${day === 1 ? 'يوم' : 'أيام'}`}</option>)}
            </select>
          </label>
        </div>
        <p className="mt-3 text-xs leading-5 text-accent-700 dark:text-accent-300">
          أي يوم سابق من هذا الأسبوع يمرّ بلا استماع أو حلقة مكتملة أو مهمة أو تأمل يخفض المطلوب تلقائياً؛ لا تُضاف إنجازات وهمية.
        </p>
        {error && <p role="alert" className="mt-3 flex items-center gap-2 text-sm text-rose-600"><AlertCircle size={16} />{error}</p>}
        {notice && <p role="status" className="mt-3 flex items-center gap-2 text-sm text-emerald-700 dark:text-emerald-300"><Check size={16} />{notice}</p>}
        <button
          type="button"
          onClick={() => void saveGoals()}
          disabled={saving}
          className="mt-4 inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white disabled:opacity-50"
        >
          {saving ? <Loader2 size={16} className="animate-spin" /> : <Check size={16} />}
          {saving ? 'جارٍ الحفظ...' : 'حفظ أهداف الأسبوع'}
        </button>
      </Card>

      <div>
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <h3 id="weekly-goals-heading" className="text-base font-extrabold text-neutral-900 dark:text-white">تقدّمك الأسبوعي</h3>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-neutral-100 px-3 py-1 text-xs font-bold text-neutral-600 dark:bg-neutral-800 dark:text-neutral-300">
            <RotateCw size={13} />
            {summary.missedDays > 0
              ? `أيام بلا نشاط: ${summary.missedDays} — أُعيد احتساب المطلوب`
              : 'لا توجد أيام فائتة حتى الآن'}
          </span>
        </div>
        <div className="grid gap-3 sm:grid-cols-2">
          <WeeklyMetric
            icon={Clock3}
            label="وقت الاستماع"
            current={summary.progress.listenedSeconds / 60}
            target={effective.listeningMinutes}
            originalTarget={summary.goals.listeningMinutes}
            unit="دقيقة"
            displayCurrent={String(Math.floor(summary.progress.listenedSeconds / 60))}
            displayTarget={String(effective.listeningMinutes)}
          />
          <WeeklyMetric
            icon={Headphones}
            label="الحلقات المكتملة"
            current={summary.progress.completedEpisodes}
            target={effective.completedEpisodes}
            originalTarget={summary.goals.completedEpisodes}
            unit="حلقة"
            displayCurrent={String(summary.progress.completedEpisodes)}
            displayTarget={String(effective.completedEpisodes)}
          />
          <WeeklyMetric
            icon={activityIcon}
            label={activityLabel}
            current={activityTarget}
            target={effective.activityCount}
            originalTarget={summary.goals.activityCount}
            unit={summary.goals.activityType === 'reflection' ? 'تأمل' : 'مهمة'}
            displayCurrent={String(activityTarget)}
            displayTarget={String(effective.activityCount)}
          />
          <WeeklyMetric
            icon={CalendarDays}
            label="أيام الاستماع"
            current={summary.progress.listeningDays}
            target={effective.listeningDays}
            originalTarget={summary.goals.listeningDays}
            unit="يوم"
            displayCurrent={String(summary.progress.listeningDays)}
            displayTarget={String(effective.listeningDays)}
          />
        </div>
      </div>
    </section>
  );
}
