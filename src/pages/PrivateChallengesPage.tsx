import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router-dom';
import {
  AlertCircle,
  Check,
  Copy,
  Link2,
  LockKeyhole,
  LogOut,
  Plus,
  RefreshCw,
  RotateCcw,
  ShieldCheck,
  ShieldOff,
  Sparkles,
  Target,
  UsersRound,
} from 'lucide-react';
import { Layout } from '@/components/layout';
import { Card, ProgressBar } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { isNativeApp } from '@/lib/platform';
import { supabase } from '@/lib/supabase';
import {
  parsePrivateChallengeAction,
  parsePrivateChallengeInvite,
  parsePrivateChallenges,
  privateChallengeProgress,
  type PrivateChallengeGroup,
  type PrivateChallengeInvite,
} from '@/lib/friendChallenges';

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function getErrorMessage(error: unknown, fallback: string): string {
  if (error instanceof Error && error.message) return error.message;
  return fallback;
}

function formatWeek(weekStart: string, weekEnd: string): string {
  const format = (key: string) => {
    const [year, month, day] = key.split('-').map(Number);
    if (!year || !month || !day) return key;
    return new Date(year, month - 1, day).toLocaleDateString('ar-EG', {
      day: 'numeric',
      month: 'short',
    });
  };
  return `الأسبوع ${format(weekStart)} – ${format(weekEnd)}`;
}

function inviteUrl(code: string): string {
  const configuredOrigin = import.meta.env.VITE_SITE_URL;
  const fallbackOrigin = isNativeApp ? 'https://potkast-iota.vercel.app' : window.location.origin;
  const origin = (configuredOrigin || fallbackOrigin).replace(/\/+$/, '');
  const url = new URL('/challenges', origin);
  url.searchParams.set('invite', code);
  return url.toString();
}

function getRpcValue(data: unknown, error: { message: string } | null): Record<string, unknown> {
  if (error) throw new Error(error.message);
  return parsePrivateChallengeAction(data);
}

function groupActionMessage(group: PrivateChallengeGroup, isHidden: boolean): string {
  if (isHidden) {
    return `تم إخفاء نشاطك في «${group.name}». مهامك لن تدخل في ترتيب المجموعة أو مجموعها الأسبوعي.`;
  }
  return `ظهر نشاطك في «${group.name}». سيُحتسب عدد مهامك المكتملة فقط.`;
}

export default function PrivateChallengesPage() {
  const { user } = useAuth();
  const [searchParams, setSearchParams] = useSearchParams();
  const inviteCode = searchParams.get('invite');
  const [groups, setGroups] = useState<PrivateChallengeGroup[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [showCreateForm, setShowCreateForm] = useState(false);
  const [groupName, setGroupName] = useState('');
  const [weeklyGoal, setWeeklyGoal] = useState('10');
  const [displayName, setDisplayName] = useState('');
  const [preview, setPreview] = useState<PrivateChallengeInvite | null>(null);
  const [previewLoading, setPreviewLoading] = useState(false);
  const [previewError, setPreviewError] = useState<string | null>(null);
  const [joinDisplayName, setJoinDisplayName] = useState('');
  const [copyFallback, setCopyFallback] = useState<string | null>(null);

  const loadGroups = useCallback(async () => {
    if (!user?.id) {
      setGroups([]);
      setLoading(false);
      return;
    }
    setLoading(true);
    setLoadError(null);
    try {
      const { data, error } = await supabase.rpc('get_my_private_challenges');
      if (error) throw new Error(error.message);
      setGroups(parsePrivateChallenges(data));
    } catch (error) {
      setLoadError(getErrorMessage(error, 'تعذّر تحميل مجموعاتك.'));
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    void loadGroups();
  }, [loadGroups]);

  useEffect(() => {
    let active = true;
    setPreview(null);
    setPreviewError(null);
    setJoinDisplayName('');
    if (!inviteCode) {
      setPreviewLoading(false);
      return () => { active = false; };
    }
    if (!uuidPattern.test(inviteCode)) {
      setPreviewError('رابط الدعوة غير صالح.');
      setPreviewLoading(false);
      return () => { active = false; };
    }

    setPreviewLoading(true);
    void (async () => {
      try {
        const { data, error } = await supabase.rpc('get_private_challenge_invite', {
          p_invite_code: inviteCode,
        });
        if (error) throw new Error(error.message);
        const result = parsePrivateChallengeInvite(data);
        if (active) setPreview(result);
      } catch (error) {
        if (active) setPreviewError(getErrorMessage(error, 'تعذّر التحقق من رابط الدعوة.'));
      } finally {
        if (active) setPreviewLoading(false);
      }
    })();

    return () => { active = false; };
  }, [inviteCode, user?.id]);

  const handleCreateGroup = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setBusy(true);
    setActionError(null);
    setNotice(null);
    try {
      const { data, error } = await supabase.rpc('create_my_private_challenge', {
        p_name: groupName,
        p_weekly_task_goal: Number(weeklyGoal),
        p_display_name: displayName,
      });
      const result = getRpcValue(data, error);
      if (typeof result.groupId !== 'string' || typeof result.inviteCode !== 'string') {
        throw new Error('تم إنشاء المجموعة لكن بيانات رابط الدعوة غير مكتملة.');
      }
      await loadGroups();
      setGroupName('');
      setWeeklyGoal('10');
      setShowCreateForm(false);
      setCopyFallback(inviteUrl(result.inviteCode));
      setNotice('أنشأنا مجموعتك. انسخ رابط الدعوة وشاركه مع من تختار.');
    } catch (error) {
      setActionError(getErrorMessage(error, 'تعذّر إنشاء المجموعة.'));
    } finally {
      setBusy(false);
    }
  };

  const handleJoinGroup = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!inviteCode) return;
    setBusy(true);
    setActionError(null);
    setNotice(null);
    try {
      const { data, error } = await supabase.rpc('join_private_challenge', {
        p_invite_code: inviteCode,
        p_display_name: joinDisplayName,
      });
      const result = getRpcValue(data, error);
      await loadGroups();
      setNotice(result.alreadyMember === true ? 'أنت عضو في هذه المجموعة بالفعل.' : 'انضممت للمجموعة بنجاح.');
      setPreview(null);
      const nextParams = new URLSearchParams(searchParams);
      nextParams.delete('invite');
      setSearchParams(nextParams, { replace: true });
    } catch (error) {
      setActionError(getErrorMessage(error, 'تعذّر الانضمام للمجموعة.'));
    } finally {
      setBusy(false);
    }
  };

  const copyInvite = async (code: string) => {
    const link = inviteUrl(code);
    setActionError(null);
    setNotice(null);
    setCopyFallback(link);
    try {
      if (!navigator.clipboard?.writeText) throw new Error('clipboard unavailable');
      await navigator.clipboard.writeText(link);
      setNotice('تم نسخ رابط الدعوة. أرسله فقط لمن تريد دعوتهم.');
    } catch {
      setNotice('تعذّر النسخ التلقائي. يمكنك تحديد الرابط ونسخه من الحقل أدناه.');
    }
  };

  const rotateInvite = async (group: PrivateChallengeGroup) => {
    if (!window.confirm('سيصبح الرابط الحالي غير صالح. هل تريد إنشاء رابط دعوة جديد؟')) return;
    setBusy(true);
    setActionError(null);
    setNotice(null);
    try {
      const { data, error } = await supabase.rpc('rotate_private_challenge_invite', {
        p_group_id: group.id,
      });
      const result = getRpcValue(data, error);
      const newInviteCode = result.inviteCode;
      if (typeof newInviteCode !== 'string') throw new Error('لم يصل رابط الدعوة الجديد.');
      setGroups((current) => current.map((item) =>
        item.id === group.id ? { ...item, inviteCode: newInviteCode } : item,
      ));
      setCopyFallback(inviteUrl(newInviteCode));
      setNotice('تم إيقاف الرابط القديم وإنشاء رابط جديد.');
    } catch (error) {
      setActionError(getErrorMessage(error, 'تعذّر تجديد رابط الدعوة.'));
    } finally {
      setBusy(false);
    }
  };

  const togglePrivacy = async (group: PrivateChallengeGroup, hideActivity: boolean) => {
    setBusy(true);
    setActionError(null);
    setNotice(null);
    try {
      const { data, error } = await supabase.rpc('set_private_challenge_activity_hidden', {
        p_group_id: group.id,
        p_hide_activity: hideActivity,
      });
      getRpcValue(data, error);
      await loadGroups();
      setNotice(groupActionMessage(group, hideActivity));
    } catch (error) {
      setActionError(getErrorMessage(error, 'تعذّر تحديث إعداد الخصوصية.'));
    } finally {
      setBusy(false);
    }
  };

  const leaveGroup = async (group: PrivateChallengeGroup) => {
    const confirmation = group.isCreator
      ? 'هل تريد مغادرة المجموعة؟ ستنتقل إدارتها إلى أقدم عضو باقٍ.'
      : 'هل تريد مغادرة هذه المجموعة؟';
    if (!window.confirm(confirmation)) return;
    setBusy(true);
    setActionError(null);
    setNotice(null);
    try {
      const { data, error } = await supabase.rpc('leave_private_challenge', {
        p_group_id: group.id,
      });
      getRpcValue(data, error);
      await loadGroups();
      setNotice(`غادرت مجموعة «${group.name}».`);
    } catch (error) {
      setActionError(getErrorMessage(error, 'تعذّر مغادرة المجموعة.'));
    } finally {
      setBusy(false);
    }
  };

  return (
    <Layout title="تحديات الأصدقاء">
      <Card className="mb-6 bg-gradient-to-br from-primary-700 to-primary-900 text-white">
        <div className="flex items-start gap-4">
          <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-white/15">
            <UsersRound size={25} />
          </div>
          <div>
            <h1 className="text-xl font-extrabold">تحديات صغيرة بين الأصدقاء</h1>
            <p className="mt-1 text-sm text-primary-100">
              مجموعات خاصة من 2 إلى 10 أشخاص، بهدف أسبوعي مشترك وتشجيع هادئ بلا سباق استماع.
            </p>
            <p className="mt-2 flex items-center gap-1.5 text-xs text-primary-100">
              <LockKeyhole size={13} />
              لا توجد قائمة عامة؛ أعضاؤك يرون ألقاب المجموعة وعدد المهام المعلنة فقط.
            </p>
          </div>
        </div>
      </Card>

      {(actionError || loadError) && (
        <div className="mb-4 flex items-start gap-2 rounded-xl border border-error-200 bg-error-50 px-4 py-3 text-sm text-error-700 dark:border-error-900/50 dark:bg-error-900/20 dark:text-error-300">
          <AlertCircle size={17} className="mt-0.5 shrink-0" />
          <p>{actionError || loadError}</p>
        </div>
      )}
      {notice && (
        <div className="mb-4 flex items-start gap-2 rounded-xl border border-success-200 bg-success-50 px-4 py-3 text-sm text-success-800 dark:border-success-900/50 dark:bg-success-900/20 dark:text-success-200">
          <Check size={17} className="mt-0.5 shrink-0" />
          <p>{notice}</p>
        </div>
      )}

      {inviteCode && (
        <Card className="mb-6 border border-primary-200 dark:border-primary-800">
          <div className="flex items-center gap-2">
            <Link2 className="text-primary-600" size={20} />
            <h2 className="text-lg font-bold text-neutral-900 dark:text-white">دعوة إلى مجموعة خاصة</h2>
          </div>
          {previewLoading ? (
            <p className="mt-3 text-sm text-neutral-600 dark:text-neutral-400">جارٍ التحقق من الدعوة...</p>
          ) : previewError ? (
            <p className="mt-3 text-sm text-error-700 dark:text-error-300">{previewError}</p>
          ) : preview && !preview.found ? (
            <p className="mt-3 text-sm text-neutral-600 dark:text-neutral-300">
              هذا الرابط غير صالح أو تم إيقافه. اطلب رابطاً جديداً من صاحب المجموعة.
            </p>
          ) : preview ? (
            <div className="mt-3">
              <p className="font-bold text-neutral-900 dark:text-white">{preview.name}</p>
              <p className="mt-1 text-sm text-neutral-600 dark:text-neutral-300">
                هدف مشترك: {preview.weeklyTaskGoal} مهمة أسبوعياً · {preview.memberCount}/10 أعضاء
              </p>
              {preview.isMember ? (
                <p className="mt-3 text-sm text-success-700 dark:text-success-300">أنت عضو بالفعل في هذه المجموعة.</p>
              ) : preview.isFull ? (
                <p className="mt-3 text-sm text-amber-700 dark:text-amber-300">وصلت المجموعة إلى الحد الأقصى للأعضاء.</p>
              ) : (
                <form onSubmit={handleJoinGroup} className="mt-4 flex flex-col gap-3 sm:flex-row sm:items-end">
                  <label className="flex-1 text-sm font-semibold text-neutral-700 dark:text-neutral-300">
                    الاسم الظاهر للمجموعة
                    <input
                      required
                      maxLength={32}
                      value={joinDisplayName}
                      onChange={(event) => setJoinDisplayName(event.target.value)}
                      placeholder="اختر لقباً، لا حاجة لاسمك الكامل"
                      className="mt-1 w-full rounded-xl border border-neutral-300 bg-white px-3 py-2 text-neutral-900 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
                    />
                  </label>
                  <button
                    type="submit"
                    disabled={busy || !joinDisplayName.trim()}
                    className="rounded-xl bg-primary-600 px-5 py-2.5 text-sm font-bold text-white disabled:opacity-50"
                  >
                    {busy ? 'جارٍ الانضمام...' : 'الانضمام للمجموعة'}
                  </button>
                </form>
              )}
            </div>
          ) : null}
        </Card>
      )}

      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-lg font-extrabold text-neutral-900 dark:text-white">مجموعاتي</h2>
          <p className="text-sm text-neutral-500 dark:text-neutral-400">
            الهدف أسبوعي، ويتجدد تلقائياً مع بداية كل أسبوع.
          </p>
        </div>
        <button
          type="button"
          onClick={() => { setShowCreateForm((value) => !value); setActionError(null); }}
          className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white hover:bg-primary-700"
        >
          <Plus size={17} /> إنشاء مجموعة
        </button>
      </div>

      {showCreateForm && (
        <Card className="mb-6">
          <h3 className="mb-4 font-bold text-neutral-900 dark:text-white">مجموعة وتحدٍ جديد</h3>
          <form onSubmit={handleCreateGroup} className="grid gap-3 sm:grid-cols-2">
            <label className="text-sm font-semibold text-neutral-700 dark:text-neutral-300">
              اسم المجموعة
              <input
                required
                minLength={2}
                maxLength={48}
                value={groupName}
                onChange={(event) => setGroupName(event.target.value)}
                placeholder="مثال: رفاق القراءة"
                className="mt-1 w-full rounded-xl border border-neutral-300 bg-white px-3 py-2 text-neutral-900 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
              />
            </label>
            <label className="text-sm font-semibold text-neutral-700 dark:text-neutral-300">
              اسمك الظاهر (يمكن أن يكون لقباً)
              <input
                required
                maxLength={32}
                value={displayName}
                onChange={(event) => setDisplayName(event.target.value)}
                placeholder="مثال: قارئ متحمس"
                className="mt-1 w-full rounded-xl border border-neutral-300 bg-white px-3 py-2 text-neutral-900 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
              />
            </label>
            <label className="text-sm font-semibold text-neutral-700 dark:text-neutral-300">
              هدف المجموعة من المهام أسبوعياً
              <input
                type="number"
                min={1}
                max={200}
                required
                value={weeklyGoal}
                onChange={(event) => setWeeklyGoal(event.target.value)}
                className="mt-1 w-full rounded-xl border border-neutral-300 bg-white px-3 py-2 text-neutral-900 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
              />
            </label>
            <p className="self-end text-xs text-neutral-500 dark:text-neutral-400">
              تُحسب المهام المكتملة الموثقة فقط، ولا تُحسب دقائق الاستماع أو النقاط.
            </p>
            <div className="flex gap-2 sm:col-span-2">
              <button
                type="submit"
                disabled={busy || !groupName.trim() || !displayName.trim()}
                className="rounded-xl bg-primary-600 px-5 py-2.5 text-sm font-bold text-white disabled:opacity-50"
              >
                {busy ? 'جارٍ الإنشاء...' : 'إنشاء المجموعة'}
              </button>
              <button
                type="button"
                onClick={() => setShowCreateForm(false)}
                className="rounded-xl border border-neutral-300 px-4 py-2.5 text-sm font-semibold text-neutral-700 dark:border-neutral-700 dark:text-neutral-200"
              >
                إلغاء
              </button>
            </div>
          </form>
        </Card>
      )}

      {copyFallback && (
        <Card className="mb-6">
          <label className="mb-2 block text-sm font-bold text-neutral-800 dark:text-neutral-200">
            رابط الدعوة — شاركه فقط مع من تريد إضافتهم
          </label>
          <div className="flex gap-2">
            <input
              readOnly
              value={copyFallback}
              onFocus={(event) => event.currentTarget.select()}
              className="min-w-0 flex-1 rounded-xl border border-neutral-300 bg-neutral-50 px-3 py-2 text-xs text-neutral-700 dark:border-neutral-700 dark:bg-neutral-800 dark:text-neutral-200"
            />
            <button
              type="button"
              onClick={async () => {
                try {
                  await navigator.clipboard.writeText(copyFallback);
                  setNotice('تم نسخ رابط الدعوة.');
                  setActionError(null);
                } catch {
                  setNotice('حدّد الرابط وانسخه يدوياً.');
                }
              }}
              className="inline-flex shrink-0 items-center gap-1 rounded-xl bg-neutral-100 px-3 py-2 text-sm font-bold text-neutral-700 dark:bg-neutral-800 dark:text-neutral-200"
            >
              <Copy size={15} /> نسخ
            </button>
          </div>
        </Card>
      )}

      {loading ? (
        <Card className="py-10 text-center text-sm text-neutral-500 dark:text-neutral-400">
          جارٍ تحميل مجموعاتك...
        </Card>
      ) : loadError ? (
        <Card className="text-center">
          <button
            type="button"
            onClick={() => { void loadGroups(); }}
            className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2 text-sm font-bold text-white"
          >
            <RefreshCw size={15} /> إعادة المحاولة
          </button>
        </Card>
      ) : groups.length === 0 ? (
        <Card className="py-10 text-center">
          <UsersRound size={34} className="mx-auto mb-3 text-neutral-500 dark:text-neutral-400" />
          <h3 className="font-bold text-neutral-900 dark:text-white">لسه ما انضممتش لمجموعة</h3>
          <p className="mt-1 text-sm text-neutral-500 dark:text-neutral-400">
            أنشئ مجموعة وادعُ أصحابك، أو افتح رابط دعوة وصلك.
          </p>
        </Card>
      ) : (
        <div className="space-y-5">
          {groups.map((group) => {
            const progress = privateChallengeProgress(group.completedTasks, group.weeklyTaskGoal);
            const ownMember = group.members.find((member) => member.isMe);
            return (
              <Card key={group.id}>
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div className="min-w-0">
                    <h3 className="break-words text-lg font-extrabold text-neutral-900 dark:text-white">
                      {group.name}
                    </h3>
                    <p className="mt-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                      {formatWeek(group.weekStart, group.weekEnd)}
                    </p>
                  </div>
                  <span className="inline-flex items-center gap-1 rounded-lg bg-neutral-100 px-2.5 py-1 text-xs font-bold text-neutral-600 dark:bg-neutral-800 dark:text-neutral-300">
                    <UsersRound size={14} /> {group.memberCount}/10
                  </span>
                </div>

                <div className="mt-4 rounded-xl bg-primary-50 p-4 dark:bg-primary-900/20">
                  <div className="mb-2 flex items-center justify-between gap-3">
                    <span className="flex items-center gap-2 text-sm font-bold text-primary-800 dark:text-primary-200">
                      <Target size={17} /> الهدف المشترك
                    </span>
                    <span className="text-sm font-extrabold text-neutral-900 dark:text-white">
                      {group.completedTasks} / {group.weeklyTaskGoal} مهمة معلنة
                    </span>
                  </div>
                  {group.isActive ? (
                    <>
                      <ProgressBar value={progress} />
                      <p className="mt-2 text-xs text-neutral-600 dark:text-neutral-300">
                        {progress >= 100
                          ? 'وصلتم للهدف — أحسنتم على تعاونكم!'
                          : `أنجزتم ${progress}% من هدف المجموعة هذا الأسبوع.`}
                      </p>
                    </>
                  ) : (
                    <p className="text-xs text-neutral-600 dark:text-neutral-300">
                      يبدأ التحدي بعد انضمام عضو ثانٍ. شاركوا الرابط لبدئه.
                    </p>
                  )}
                </div>

                {group.isActive ? (
                  <div className="mt-4">
                    <div className="mb-2 flex items-center justify-between">
                      <h4 className="text-sm font-bold text-neutral-800 dark:text-neutral-200">ترتيب داعم</h4>
                      <span className="text-[11px] text-neutral-600 dark:text-neutral-400">عدد المهام المكتملة فقط</span>
                    </div>
                    <div className="space-y-2">
                      {group.members.map((member) => (
                        <div
                          key={`${group.id}-${member.displayName}-${member.isMe}`}
                          className="flex items-center gap-3 rounded-xl bg-neutral-50 px-3 py-2.5 dark:bg-neutral-800/50"
                        >
                          <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-primary-100 text-xs font-extrabold text-primary-800 dark:bg-primary-900/50 dark:text-primary-200">
                            {member.rank ?? <LockKeyhole size={14} />}
                          </span>
                          <div className="min-w-0 flex-1">
                            <p className="truncate text-sm font-bold text-neutral-900 dark:text-white">
                              {member.displayName}{member.isMe ? ' (أنت)' : ''}
                            </p>
                            {member.activityHidden ? (
                              <p className="text-xs text-neutral-500 dark:text-neutral-400">اختار إخفاء نشاطه</p>
                            ) : (
                              <p className="text-xs text-neutral-500 dark:text-neutral-400">
                                {member.completedTasks} مهمة مكتملة
                              </p>
                            )}
                          </div>
                          {!member.activityHidden && member.completedTasks === 0 && (
                            <span className="text-[11px] text-neutral-500 dark:text-neutral-400">ابدأ وقت ما يناسبك</span>
                          )}
                        </div>
                      ))}
                    </div>
                  </div>
                ) : (
                  <p className="mt-4 rounded-xl bg-neutral-50 p-3 text-xs text-neutral-600 dark:bg-neutral-800/50 dark:text-neutral-300">
                    سيظهر ترتيب الأعضاء بعد انضمام عضو ثانٍ وبدء التحدي.
                  </p>
                )}

                <div className="mt-4 flex items-start gap-2 rounded-xl border border-neutral-200 p-3 text-xs text-neutral-600 dark:border-neutral-700 dark:text-neutral-300">
                  <ShieldCheck size={16} className="mt-0.5 shrink-0 text-success-600" />
                  <p>
                    لا نعرض أسماء المهام أو سجل الاستماع. إخفاء نشاطك يستبعد مهامك من ترتيب المجموعة ومجموعها الأسبوعي.
                  </p>
                </div>

                <div className="mt-4 flex flex-wrap gap-2">
                  <button
                    type="button"
                    disabled={busy || group.memberCount >= 10}
                    onClick={() => { void copyInvite(group.inviteCode); }}
                    className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-3 py-2 text-xs font-bold text-white disabled:opacity-50"
                  >
                    <Link2 size={15} /> نسخ رابط الدعوة
                  </button>
                  {group.isCreator && (
                    <button
                      type="button"
                      disabled={busy}
                      onClick={() => { void rotateInvite(group); }}
                      className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-3 py-2 text-xs font-bold text-neutral-700 dark:border-neutral-700 dark:text-neutral-200"
                    >
                      <RotateCcw size={14} /> تجديد الرابط
                    </button>
                  )}
                  {ownMember && (
                    <button
                      type="button"
                      disabled={busy}
                      onClick={() => { void togglePrivacy(group, !ownMember.activityHidden); }}
                      className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-3 py-2 text-xs font-bold text-neutral-700 dark:border-neutral-700 dark:text-neutral-200"
                    >
                      {ownMember.activityHidden ? <ShieldOff size={14} /> : <LockKeyhole size={14} />}
                      {ownMember.activityHidden ? 'إظهار نشاطي للمجموعة' : 'إخفاء نشاطي'}
                    </button>
                  )}
                  <button
                    type="button"
                    disabled={busy}
                    onClick={() => { void leaveGroup(group); }}
                    className="inline-flex items-center gap-2 rounded-xl border border-error-200 px-3 py-2 text-xs font-bold text-error-700 dark:border-error-900/60 dark:text-error-300"
                  >
                    <LogOut size={14} /> مغادرة المجموعة
                  </button>
                </div>
              </Card>
            );
          })}
        </div>
      )}
      <div className="mt-6 flex items-start gap-2 text-xs text-neutral-500 dark:text-neutral-400">
        <Sparkles size={15} className="mt-0.5 shrink-0" />
        <p>المقصد التعاون والاستمرار؛ لا توجد منافسة عامة أو نقاط أو ترتيب مبني على ساعات الاستماع.</p>
      </div>
    </Layout>
  );
}
