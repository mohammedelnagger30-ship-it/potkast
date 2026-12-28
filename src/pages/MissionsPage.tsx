import { useEffect, useState, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { Layout } from '@/components/layout';
import { Card, ProgressBar } from '@/components/ui';
import { MissionCard } from '@/components/MissionCard';
import { ConfettiLoader } from '@/components/Confetti';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { supabase } from '@/lib/supabase';
import { localDateKey, localDateKeyFromIso, previousLocalDateKey } from '@/lib/appDate';
import { AlertCircle, CalendarDays, Check, CheckCircle2, ChevronDown, Clock, Flame, Headphones, Plus, RefreshCw, ShieldCheck, Target, Trash2, X, Zap } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Badge, Button } from '@/components/ui';
import {
  readMomentTasks,
  removeMomentTask,
  toggleMomentTaskComplete,
  type MomentTask,
} from '@/lib/playerMoments';
import { formatTime } from '@/types/podcast';
import { buildGuidedSessionPlan, type GuidedSessionBudget } from '@/lib/guidedLearningSession';
import {
  acceptMission,
  startMission,
  submitMissionProof,
  type MissionProofResult,
} from '@/lib/missionReview';
import {
  type Mission,
  type UserMission,
  type MissionType,
  difficultyLabels,
  difficultyBadgeVariant,
  formatDurationShort,
} from '@/types/mission';

type TabKey = 'daily' | 'weekly' | 'challenges' | 'completed';

interface TabConfig {
  key: TabKey;
  label: string;
  icon: typeof Target;
}

const tabs: TabConfig[] = [
  { key: 'daily', label: 'يومية', icon: Target },
  { key: 'weekly', label: 'أسبوعية', icon: CalendarDays },
  { key: 'challenges', label: 'تحديات', icon: Flame },
  { key: 'completed', label: 'مكتملة', icon: CheckCircle2 },
];

export default function MissionsPage() {
  const { user, signOut } = useAuth();
  const { playEpisode, setSleepTimer } = useAudioPlayer();
  const navigate = useNavigate();

  const [activeTab, setActiveTab] = useState<TabKey>('daily');
  const [userMissions, setUserMissions] = useState<UserMission[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [todayStats, setTodayStats] = useState({ total: 0, completed: 0, xpEarned: 0 });
  const [streak, setStreak] = useState(0);
  const [autoAssigning, setAutoAssigning] = useState(false);
  const [availableMissions, setAvailableMissions] = useState<Mission[]>([]);
  const [showAvailable, setShowAvailable] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const [actionNotice, setActionNotice] = useState<string | null>(null);
  const [momentTasks, setMomentTasks] = useState<MomentTask[]>(() =>
    user?.id ? readMomentTasks(user.id) : [],
  );
  const [guidedBudget, setGuidedBudget] = useState<GuidedSessionBudget>(15);
  const [guidedLoading, setGuidedLoading] = useState(false);
  const [guidedSaving, setGuidedSaving] = useState(false);
  const [guidedEpisode, setGuidedEpisode] = useState<Mission['linked_episode'] | null>(null);
  const [guidedMission, setGuidedMission] = useState<Mission | null>(null);
  const [guidedPathTitle, setGuidedPathTitle] = useState<string | null>(null);
  const [guidedPathId, setGuidedPathId] = useState<string | null>(null);
  const [guidedSessionId, setGuidedSessionId] = useState<string | null>(null);
  const [guidedOpen, setGuidedOpen] = useState(false);

  useEffect(() => {
    setMomentTasks(user?.id ? readMomentTasks(user.id) : []);
  }, [user?.id]);

  useEffect(() => {
    if (!user) {
      setGuidedEpisode(null);
      setGuidedMission(null);
      setGuidedPathTitle(null);
      setGuidedPathId(null);
      return;
    }
    let cancelled = false;
    setGuidedLoading(true);
    void (async () => {
      const [enrollmentResult, progressResult, missionResult] = await Promise.all([
        supabase
          .from('user_path_enrollments')
          .select('path_id,path:learning_paths(id,title)')
          .eq('user_id', user.id)
          .is('completed_at', null)
          .limit(20),
        supabase
          .from('user_path_step_progress')
          .select('step_id')
          .eq('user_id', user.id),
        supabase
          .from('missions')
          .select('*')
          .in('type', ['daily', 'weekly'])
          .lte('duration_minutes', guidedBudget)
          .order('duration_minutes', { ascending: true })
          .limit(20),
      ]);

      if (cancelled) return;
      const completedStepIds = new Set(
        ((progressResult.data || []) as Array<{ step_id: string }>).map((row) => row.step_id),
      );
      const enrollmentRows = (enrollmentResult.data || []) as Array<{
        path_id: string;
        path: { id: string; title: string } | Array<{ id: string; title: string }> | null;
      }>;
      const enrollment = enrollmentRows[0];
      const path = Array.isArray(enrollment?.path) ? enrollment.path[0] : enrollment?.path;

      let nextEpisode: Mission['linked_episode'] | null = null;
      if (path) {
        const { data: stepData } = await supabase
          .from('learning_path_steps')
          .select('id,linked_episode_id,step_order')
          .eq('path_id', path.id)
          .order('step_order', { ascending: true });
        const steps = (stepData || []) as Array<{ id: string; linked_episode_id: string | null; step_order: number }>;
        const nextStep = steps.find((step) => !completedStepIds.has(step.id) && step.linked_episode_id);
        if (nextStep?.linked_episode_id) {
          const { data: episodeData } = await supabase
            .from('episodes')
            .select('*')
            .eq('id', nextStep.linked_episode_id)
            .maybeSingle();
          nextEpisode = (episodeData as Mission['linked_episode']) || null;
        }
      }

      if (!nextEpisode) {
        const { data: episodeData } = await supabase
          .from('episodes')
          .select('*')
          .not('audio_url', 'is', null)
          .neq('audio_url', '')
          .order('published_at', { ascending: false })
          .limit(1);
        nextEpisode = ((episodeData || [])[0] as Mission['linked_episode']) || null;
      }

      const missions = (missionResult.data || []) as Mission[];
      const mission = missions.find((item) => !nextEpisode?.id || item.linked_episode_id !== nextEpisode.id)
        || missions[0]
        || null;
      setGuidedEpisode(nextEpisode);
      setGuidedMission(mission);
      setGuidedPathTitle(path?.title || null);
      setGuidedPathId(path?.id || null);
    })().finally(() => {
      if (!cancelled) setGuidedLoading(false);
    });
    return () => { cancelled = true; };
  }, [user, guidedBudget]);

  // Daily assignment is a server action now: it uses the user's local day,
  // enforces one mission per difficulty and cannot be forged from the browser.
  const autoAssignDailyMissions = useCallback(async (): Promise<UserMission[]> => {
    if (!user?.id) return [];
    setAutoAssigning(true);
    try {
      const { data, error } = await supabase.rpc('assign_my_daily_missions');
      if (error) throw error;
      const result = data as { success?: boolean } | null;
      if (!result?.success) throw new Error('تعذّر تعيين مهام اليوم. حاول تحديث الصفحة.');
      return [];
    } catch (err) {
      const message = err instanceof Error ? err.message : 'تعذّر تعيين مهام اليوم. حاول تحديث الصفحة.';
      // An expired/deleted account must go to login, not show a red error.
      if (/not authenticated|jwt|401|invalid|user not found/i.test(message)) {
        await signOut();
        navigate('/auth', { replace: true });
        return [];
      }
      setActionError(message);
      return [];
    } finally {
      setAutoAssigning(false);
    }
    // signOut is intentionally omitted: AuthContext recreates it every render,
    // which would otherwise retrigger the mission loader in a loop.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id]);

  // Load user missions
  const loadUserMissions = useCallback(async () => {
    if (!user) return;

    setLoading(true);

    // Auto-assign daily missions for today
    const newMissions = await autoAssignDailyMissions();

    // Fetch all user missions with mission details
    const { data, error } = await supabase
      .from('user_missions')
      .select('*, mission:missions(*, category:categories(*), linked_episode:episodes(*))')
      .eq('user_id', user.id)
      .order('created_at', { ascending: false });

    if (error || !data) {
      setLoading(false);
      return;
    }

    const allMissions = [...newMissions, ...(data as UserMission[])] as UserMission[];
    // Deduplicate by id
    const seen = new Set<string>();
    const deduped = allMissions.filter((um) => {
      if (seen.has(um.id)) return false;
      seen.add(um.id);
      return true;
    });
    setUserMissions(deduped);

    // Calculate today's stats
    const today = localDateKey();
    const todays = deduped.filter(
      (um) => um.assigned_date === today && um.mission?.type === 'daily'
    );
    const todaysCompleted = todays.filter((um) => um.status === 'completed');
    const xpEarned = todaysCompleted.reduce((sum, um) => sum + (um.mission?.xp_reward || 0), 0);
    setTodayStats({
      total: todays.length,
      completed: todaysCompleted.length,
      xpEarned,
    });

    // Calculate streak (consecutive days with at least one completed mission)
    const allCompleted = deduped
      .filter((um) => um.status === 'completed' && um.completed_at)
      .map((um) => localDateKeyFromIso(um.completed_at!));
    const uniqueDates = [...new Set(allCompleted)].sort().reverse();

    let currentStreak = 0;
    if (uniqueDates.length > 0) {
      const todayStr = localDateKey();
      const yesterdayStr = previousLocalDateKey();

      // Start from today or yesterday
      if (uniqueDates[0] === todayStr || uniqueDates[0] === yesterdayStr) {
        currentStreak = 1;
        for (let i = 1; i < uniqueDates.length; i++) {
          const prev = new Date(uniqueDates[i - 1]);
          const curr = new Date(uniqueDates[i]);
          const diff = (prev.getTime() - curr.getTime()) / 86400000;
          if (Math.round(diff) === 1) {
            currentStreak++;
          } else {
            break;
          }
        }
      }
    }
    setStreak(currentStreak);

    setLoading(false);
  }, [user, autoAssignDailyMissions]);

  useEffect(() => {
    loadUserMissions();
  }, [loadUserMissions]);

  const handleStart = async (userMissionId: string) => {
    setSaving(true);
    setActionError(null);
    setActionNotice(null);
    try {
      const result = await startMission(userMissionId);
      if (result?.alreadyStarted) {
        setActionNotice('المهمة قيد التنفيذ بالفعل.');
      }
      await loadUserMissions();
    } catch (err) {
      setActionError(err instanceof Error ? err.message : 'تعذّر بدء المهمة');
    } finally {
      setSaving(false);
    }
  };

  // Proof is submitted for review. XP is paid by the server only when the
  // admin approves it — the client can no longer award itself points.
  const handleComplete = async (userMissionId: string, notes: string, proofUrl: string) => {
    setSaving(true);
    setActionError(null);
    setActionNotice(null);
    try {
      const result: MissionProofResult = await submitMissionProof(userMissionId, notes, proofUrl);
      const now = new Date().toISOString();
      setUserMissions((prev) =>
        prev.map((um) =>
          um.id === userMissionId
            ? {
                ...um,
                notes,
                proof_url: proofUrl || null,
                proof_submitted_at: now,
                review_status: 'pending',
                review_notes: null,
              }
            : um
        )
      );
      setActionNotice('تم إرسال الإثبات للمراجعة. ستحصل على النقاط بعد اعتماد الأدمن.');
      void result;
    } catch (err) {
      setActionError(err instanceof Error ? err.message : 'تعذّر إرسال الإثبات');
      throw err;
    } finally {
      setSaving(false);
    }
  };

  // Filter missions by active tab
  const getFilteredMissions = (): UserMission[] => {
    if (activeTab === 'completed') {
      return userMissions.filter((um) => um.status === 'completed');
    }

    const typeMap: Record<TabKey, MissionType> = {
      daily: 'daily',
      weekly: 'weekly',
      challenges: 'challenge',
      completed: 'daily',
    };

    const targetType = typeMap[activeTab];
    const today = localDateKey();

    return userMissions.filter((um) => {
      if (um.mission?.type !== targetType) return false;
      if (activeTab === 'daily') return um.assigned_date === today;
      return true;
    });
  };

  const filteredMissions = getFilteredMissions();
  const todayProgress = todayStats.total > 0 ? (todayStats.completed / todayStats.total) * 100 : 0;

  // Fetch available missions to accept (for weekly/challenge tabs)
  const fetchAvailableMissions = useCallback(async (type: MissionType) => {
    if (!user) return;
    // Get mission IDs the user already has assigned
    const assignedIds = userMissions.map((um) => um.mission_id);
    const { data } = await supabase
      .from('missions')
      .select('*, category:categories(*)')
      .eq('type', type);
    if (data) {
      const available = (data as Mission[]).filter((m) => !assignedIds.includes(m.id));
      setAvailableMissions(available);
    }
  }, [user, userMissions]);

  // Accepting a weekly/challenge mission starts it; admins review proof later.
  const handleAcceptMission = async (missionId: string) => {
    setSaving(true);
    setActionError(null);
    setActionNotice(null);
    try {
      const result = await acceptMission(missionId);
      setActionNotice(result.message || 'تم قبول المهمة وبدأت الآن.');
      setAvailableMissions((prev) => prev.filter((m) => m.id !== missionId));
      await loadUserMissions();
    } catch (err) {
      setActionError(err instanceof Error ? err.message : 'تعذّر إرسال طلب القبول');
    } finally {
      setSaving(false);
    }
  };

  const guidedPlan = buildGuidedSessionPlan(
    guidedBudget,
    guidedEpisode?.duration_seconds || 0,
    guidedEpisode?.title || 'حلقة مختارة لك',
    !!guidedMission,
    guidedPathTitle,
  );

  const createGuidedSession = async () => {
    if (!user) {
      navigate('/auth');
      return;
    }
    setGuidedSaving(true);
    setActionError(null);
    setActionNotice(null);
    try {
      const payload = {
        user_id: user.id,
        planned_minutes: guidedPlan.plannedMinutes,
        episode_id: guidedEpisode?.id || null,
        mission_id: guidedMission?.id || null,
        path_id: guidedPathId,
        reflection_prompt: guidedPlan.reflectionPrompt,
        planned_payload: {
          listeningMinutes: guidedPlan.listeningMinutes,
          partialListen: guidedPlan.partialListen,
          missionMinutes: guidedPlan.missionMinutes,
          reflectionMinutes: guidedPlan.reflectionMinutes,
        },
        status: 'started',
        started_at: new Date().toISOString(),
      };
      const { data, error } = await supabase
        .from('guided_learning_sessions')
        .insert(payload)
        .select('id')
        .single();
      if (error) throw error;
      setGuidedSessionId((data as { id: string }).id);
      setActionNotice('تم تجهيز جلسة التعلّم الموجهة. ابدأ الاستماع الآن.');
      if (guidedEpisode?.id) {
        playEpisode(guidedEpisode, guidedEpisode.podcast);
        setSleepTimer(guidedPlan.listeningMinutes);
        navigate('/player');
      }
    } catch (err) {
      setActionError(err instanceof Error ? err.message : 'تعذّر إنشاء الجلسة الموجهة');
    } finally {
      setGuidedSaving(false);
    }
  };

  const completeGuidedSession = async () => {
    if (!user || !guidedSessionId) return;
    setGuidedSaving(true);
    setActionError(null);
    try {
      const { error } = await supabase
        .from('guided_learning_sessions')
        .update({
          status: 'completed',
          completed_at: new Date().toISOString(),
          updated_at: new Date().toISOString(),
        })
        .eq('id', guidedSessionId)
        .eq('user_id', user.id);
      if (error) throw error;
      setGuidedSessionId(null);
      setActionNotice('تم تسجيل اكتمال جلسة التعلّم الموجهة.');
    } catch (err) {
      setActionError(err instanceof Error ? err.message : 'تعذّر اكتمال الجلسة');
    } finally {
      setGuidedSaving(false);
    }
  };

  return (
    <Layout title="المهام">
      <ConfettiLoader />

      {actionError && (
        <div className="mb-4 flex items-start gap-2 rounded-xl border border-error-200 bg-error-50 px-4 py-3 text-sm text-error-700 dark:border-error-900/50 dark:bg-error-900/20 dark:text-error-300">
          <AlertCircle size={17} className="mt-0.5 flex-shrink-0" />
          <span className="flex-1">{actionError}</span>
          <button onClick={() => setActionError(null)} aria-label="إغلاق" className="flex-shrink-0">
            <X size={16} />
          </button>
        </div>
      )}
      {actionNotice && (
        <div className="mb-4 flex items-start gap-2 rounded-xl border border-primary-200 bg-primary-50 px-4 py-3 text-sm text-primary-700 dark:border-primary-900/50 dark:bg-primary-900/20 dark:text-primary-300">
          <ShieldCheck size={17} className="mt-0.5 flex-shrink-0" />
          <span className="flex-1">{actionNotice}</span>
          <button onClick={() => setActionNotice(null)} aria-label="إغلاق" className="flex-shrink-0">
            <X size={16} />
          </button>
        </div>
      )}

      {/* Stats bar */}
      <div className="mb-6 grid grid-cols-3 gap-2 sm:gap-3">
        <Card className="p-3 text-center sm:p-5">
          <div className="flex items-center justify-center w-9 h-9 rounded-xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400 mx-auto mb-1">
            <Target size={18} />
          </div>
          <p className="text-xl font-extrabold text-neutral-900 dark:text-white">{todayStats.total}</p>
          <p className="text-xs text-neutral-500 dark:text-neutral-400">مهام اليوم</p>
        </Card>
        <Card className="p-3 text-center sm:p-5">
          <div className="flex items-center justify-center w-9 h-9 rounded-xl bg-success-100 dark:bg-success-900/30 text-success-600 dark:text-success-400 mx-auto mb-1">
            <CheckCircle2 size={18} />
          </div>
          <p className="text-xl font-extrabold text-neutral-900 dark:text-white">{todayStats.completed}</p>
          <p className="text-xs text-neutral-500 dark:text-neutral-400">مكتملة</p>
        </Card>
        <Card className="p-3 text-center sm:p-5">
          <div className="flex items-center justify-center w-9 h-9 rounded-xl bg-accent-100 dark:bg-accent-900/30 text-accent-600 dark:text-accent-400 mx-auto mb-1">
            <Flame size={18} />
          </div>
          <p className="text-xl font-extrabold text-neutral-900 dark:text-white">{streak}</p>
          <p className="text-xs text-neutral-500 dark:text-neutral-400">أيام متتالية</p>
        </Card>
      </div>

      <Card className="mb-6">
        <button
          type="button"
          onClick={() => setGuidedOpen((open) => !open)}
          aria-expanded={guidedOpen}
          className="flex w-full items-center justify-between gap-3 text-right"
        >
          <div className="min-w-0">
            <p className="flex items-center gap-2 text-sm font-extrabold text-neutral-900 dark:text-white">
              <Target size={17} className="text-primary-600 shrink-0" />
              جلسة تعلّم موجهة
              {guidedSessionId && (
                <Badge variant="success" size="sm">نشطة</Badge>
              )}
            </p>
            <p className="mt-0.5 text-xs text-neutral-500 dark:text-neutral-400">
              {guidedOpen ? 'يرتب التطبيق حلقة ومهمة وتأملًا مناسبين للوقت ومسارك.' : 'اضغط لترتيب حلقة ومهمة وتأمل حسب وقتك المتاح'}
            </p>
          </div>
          <ChevronDown
            size={18}
            className={`shrink-0 text-neutral-400 transition-transform duration-200 ${guidedOpen ? 'rotate-180' : ''}`}
          />
        </button>

        {guidedOpen && (
          <>
            <div className="mt-4 flex flex-wrap gap-2">
              {([15, 30, 45, 60] as GuidedSessionBudget[]).map((minutes) => (
                <button
                  key={minutes}
                  type="button"
                  onClick={() => setGuidedBudget(minutes)}
                  className={`rounded-xl border px-3 py-2 text-xs font-bold transition-colors ${
                    guidedBudget === minutes
                      ? 'border-primary-500 bg-primary-50 text-primary-700 dark:border-primary-700 dark:bg-primary-900/30 dark:text-primary-300'
                      : 'border-neutral-200 text-neutral-600 dark:border-neutral-700 dark:text-neutral-300'
                  }`}
                >
                  {minutes} دقيقة
                </button>
              ))}
            </div>

            {guidedLoading ? (
              <div className="mt-4 flex items-center gap-2 text-sm text-neutral-600 dark:text-neutral-400">
                <RefreshCw size={16} className="animate-spin" /> جارٍ ترتيب الجلسة…
              </div>
            ) : (
              <div className="mt-4 grid gap-3 sm:grid-cols-3">
                <div className="rounded-xl bg-neutral-50 p-3 dark:bg-neutral-900/50">
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400">الاستماع</p>
                  <p className="mt-1 text-sm font-bold text-neutral-800 dark:text-neutral-100">
                    {guidedEpisode?.title || 'حلقة توصية'}
                  </p>
                  <p className="mt-1 text-xs text-primary-600 dark:text-primary-400">
                    {guidedPlan.listeningMinutes} دقيقة{guidedPlan.partialListen ? ' من مقتطفات الحلقة' : ''}
                  </p>
                </div>
                <div className="rounded-xl bg-neutral-50 p-3 dark:bg-neutral-900/50">
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400">التطبيق العملي</p>
                  <p className="mt-1 text-sm font-bold text-neutral-800 dark:text-neutral-100">
                    {guidedMission?.title || 'مهمة قصيرة مقترحة'}
                  </p>
                  {guidedMission && <p className="mt-1 text-xs text-primary-600 dark:text-primary-400">{guidedPlan.missionMinutes} دقيقة</p>}
                </div>
                <div className="rounded-xl bg-neutral-50 p-3 dark:bg-neutral-900/50">
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400">التأمل</p>
                  <p className="mt-1 text-sm leading-5 text-neutral-700 dark:text-neutral-200">
                    {guidedPlan.reflectionPrompt}
                  </p>
                  <p className="mt-1 text-xs text-primary-600 dark:text-primary-400">{guidedPlan.reflectionMinutes} دقيقة</p>
                </div>
              </div>
            )}

            <div className="mt-4 flex flex-wrap gap-2">
              {guidedSessionId ? (
                <Button
                  size="sm"
                  variant="primary"
                  leftIcon={<CheckCircle2 size={16} />}
                  onClick={() => void completeGuidedSession()}
                  disabled={guidedSaving}
                >
                  أكملت الجلسة
                </Button>
              ) : (
                <Button
                  size="sm"
                  variant="primary"
                  leftIcon={<Headphones size={16} />}
                  onClick={() => void createGuidedSession()}
                  disabled={guidedLoading || guidedSaving || !guidedEpisode}
                >
                  ابدأ الجلسة
                </Button>
              )}
            </div>
          </>
        )}
      </Card>

      {/* Today's progress */}
      {todayStats.total > 0 && (
        <div className="mb-6">
          <Card>
            <div className="flex items-center justify-between mb-2">
              <div className="flex items-center gap-2">
                <Zap size={18} className="text-accent-500" />
                <span className="font-bold text-neutral-900 dark:text-white">تقدّم اليوم</span>
              </div>
              <span className="text-sm font-bold text-accent-600 dark:text-accent-400">
                +{todayStats.xpEarned} نقطة
              </span>
            </div>
            <ProgressBar
              value={todayProgress}
              showLabel
              variant="accent"
              size="md"
            />
          </Card>
        </div>
      )}

      {/* Tabs */}
      <div className="flex gap-1 mb-6 p-1 rounded-2xl bg-neutral-100 dark:bg-neutral-800/50">
        {tabs.map((tab) => {
          const count =
            tab.key === 'completed'
              ? userMissions.filter((um) => um.status === 'completed').length
              : tab.key === 'daily'
              ? userMissions.filter((um) => um.mission?.type === (tab.key === 'challenges' ? 'challenge' : tab.key) && um.assigned_date === localDateKey()).length
              : userMissions.filter((um) => um.mission?.type === (tab.key === 'challenges' ? 'challenge' : tab.key)).length;

          return (
            <button
              key={tab.key}
              onClick={() => {
                setActiveTab(tab.key);
                setShowAvailable(false);
                if (tab.key === 'weekly' || tab.key === 'challenges') {
                  const type: MissionType = tab.key === 'challenges' ? 'challenge' : 'weekly';
                  fetchAvailableMissions(type);
                }
              }}
              className={`flex-1 min-w-0 flex items-center justify-center gap-1 px-2 py-2.5 rounded-xl font-semibold text-xs sm:text-sm transition-all ${
                activeTab === tab.key
                  ? 'bg-white dark:bg-neutral-900 text-primary-600 dark:text-primary-400 shadow-sm'
                  : 'text-neutral-500 dark:text-neutral-400 hover:text-neutral-700 dark:hover:text-neutral-300'
              }`}
            >
              <tab.icon size={15} className="shrink-0" />
              <span className="truncate">{tab.label}</span>
              {count > 0 && (
                <span className={`text-xs px-1.5 py-0.5 rounded-full ${
                  activeTab === tab.key
                    ? 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400'
                    : 'bg-neutral-200 dark:bg-neutral-700 text-neutral-600 dark:text-neutral-400'
                }`}>
                  {count}
                </span>
              )}
            </button>
          );
        })}
      </div>

      {/* Content */}
      {loading || autoAssigning ? (
        <div className="flex flex-col items-center justify-center py-20">
          {autoAssigning ? (
            <>
              <RefreshCw size={24} className="text-primary-600 animate-spin mb-3" />
              <p className="text-sm text-neutral-500 dark:text-neutral-400 font-semibold">
                جارٍ إعداد مهام اليوم...
              </p>
            </>
          ) : (
            <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
          )}
        </div>
      ) : (
        <>
          {/* Assigned missions */}
          {filteredMissions.length > 0 && (
            <div className="space-y-3 mb-6">
              {filteredMissions.map((um) => (
                <MissionCard
                  key={um.id}
                  userMission={um}
                  onComplete={handleComplete}
                  onStart={handleStart}
                  onAccept={(missionId) => void handleAcceptMission(missionId)}
                  saving={saving}
                />
              ))}
            </div>
          )}

          {/* Available missions to accept (weekly/challenge tabs) */}
          {(activeTab === 'weekly' || activeTab === 'challenges') && availableMissions.length > 0 && (
            <div>
              <button
                onClick={() => setShowAvailable(!showAvailable)}
                className="flex items-center gap-2 mb-4 text-sm font-bold text-primary-600 dark:text-primary-400 hover:underline"
              >
                <Plus size={18} />
                {showAvailable ? 'إخفاء المهام المتاحة' : `تصفّح المهام المتاحة (${availableMissions.length})`}
              </button>
              {showAvailable && (
                <div className="space-y-3 animate-fade-in">
                  {availableMissions.map((m) => (
                    <AvailableMissionCard
                      key={m.id}
                      mission={m}
                      onAccept={() => handleAcceptMission(m.id)}
                    />
                  ))}
                </div>
              )}
            </div>
          )}

          {/* Empty state */}
          {filteredMissions.length === 0 && !((activeTab === 'weekly' || activeTab === 'challenges') && availableMissions.length > 0) && (
            <div className="flex flex-col items-center justify-center py-16 text-center">
              <div className="w-16 h-16 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-3">
                <Target size={28} />
              </div>
              <p className="text-neutral-500 dark:text-neutral-400 font-semibold mb-1">
                {activeTab === 'completed'
                  ? 'لم تكمل أي مهمة بعد'
                  : activeTab === 'daily'
                  ? 'لا توجد مهام يومية اليوم'
                  : activeTab === 'weekly'
                  ? 'لا توجد مهام أسبوعية حالياً'
                  : 'لا توجد تحديات حالياً'}
              </p>
              <p className="text-sm text-neutral-500 dark:text-neutral-400">
                {activeTab === 'daily'
                  ? 'ستظهر مهامك اليومية تلقائياً عند تسجيل الدخول'
                  : 'تصفّح المهام المتاحة وابدأ رحلتك'}
              </p>
              {activeTab === 'daily' && (
                <Button
                  size="sm"
                  variant="secondary"
                  className="mt-4"
                  leftIcon={<RefreshCw size={15} />}
                  disabled={loading || autoAssigning}
                  onClick={() => void loadUserMissions()}
                >
                  تحديث مهام اليوم
                </Button>
              )}
            </div>
          )}
          {/* Listening-moment personal tasks created from PlayerPage */}
          {momentTasks.length > 0 && (
            <Card className="mt-6">
              <div className="flex items-center justify-between gap-2 mb-3">
                <div className="flex items-center gap-2">
                  <Headphones size={18} className="text-primary-600 dark:text-primary-400" />
                  <h2 className="text-base font-extrabold text-neutral-900 dark:text-white">
                    مهام أنشأتها من لحظات الاستماع
                  </h2>
                </div>
                <Badge variant="primary" size="sm">
                  {momentTasks.filter((t) => t.completed).length}/{momentTasks.length}
                </Badge>
              </div>
              <div className="space-y-2">
                {momentTasks.map((task) => (
                  <div
                    key={task.id}
                    className={`flex items-start justify-between gap-3 rounded-2xl border p-3 transition ${
                      task.completed
                        ? 'border-success-200 bg-success-50/50 opacity-75 dark:border-success-900/40 dark:bg-success-900/10'
                        : 'border-neutral-100 bg-neutral-50/70 dark:border-neutral-800 dark:bg-neutral-800/40'
                    }`}
                  >
                    <div className="flex items-start gap-2.5 min-w-0 flex-1">
                      <button
                        type="button"
                        onClick={() => user?.id && setMomentTasks(toggleMomentTaskComplete(user.id, task.id))}
                        aria-label={task.completed ? 'إلغاء الإكمال' : 'تحديد كمكتمل'}
                        className={`mt-0.5 flex h-6 w-6 shrink-0 items-center justify-center rounded-full transition ${
                          task.completed
                            ? 'bg-success-500 text-white'
                            : 'border-2 border-primary-400 text-transparent hover:border-primary-600'
                        }`}
                      >
                        <Check size={13} strokeWidth={3} />
                      </button>
                      <div className="min-w-0 flex-1">
                        <p className={`text-sm font-bold ${task.completed ? 'line-through text-neutral-600 dark:text-neutral-400' : 'text-neutral-900 dark:text-white'}`}>
                          {task.title}
                        </p>
                        <div className="mt-1 flex flex-wrap items-center gap-2 text-xs text-neutral-500 dark:text-neutral-400">
                          <span className="truncate max-w-xs">{task.episodeTitle}</span>
                          <span>•</span>
                          <span dir="ltr" className="font-bold tabular-nums text-primary-600 dark:text-primary-400">
                            {formatTime(task.timestampSeconds)}
                          </span>
                          {task.podcastId && (
                            <>
                              <span>•</span>
                              <Link to={`/podcasts/${task.podcastId}`} className="font-bold text-primary-600 hover:underline">
                                افتح الحلقة
                              </Link>
                            </>
                          )}
                        </div>
                      </div>
                    </div>
                    <button
                      type="button"
                      onClick={() => user?.id && setMomentTasks(removeMomentTask(user.id, task.id))}
                      aria-label="حذف المهمة"
                      className="rounded-lg p-1.5 text-neutral-500 dark:text-neutral-400 hover:bg-error-50 hover:text-error-500 dark:hover:bg-error-900/20 shrink-0"
                    >
                      <Trash2 size={14} />
                    </button>
                  </div>
                ))}
              </div>
            </Card>
          )}
        </>
      )}
    </Layout>
  );
}

function AvailableMissionCard({ mission, onAccept }: { mission: Mission; onAccept: () => void }) {
  return (
    <div className="card-base p-4 flex items-center gap-3 animate-fade-in-up border-2 border-dashed border-neutral-200 dark:border-neutral-700">
      <div className="flex-1 min-w-0">
        <h3 className="font-bold text-neutral-900 dark:text-neutral-100">{mission.title}</h3>
        {mission.description && (
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5 line-clamp-2">{mission.description}</p>
        )}
        <div className="flex items-center gap-1.5 mt-2 flex-wrap">
          <Badge variant={difficultyBadgeVariant[mission.difficulty]} size="sm">
            {difficultyLabels[mission.difficulty]}
          </Badge>
          <span className="flex items-center gap-0.5 text-xs text-accent-600 dark:text-accent-400 font-semibold">
            <Zap size={12} />
            {mission.xp_reward} نقطة
          </span>
          {mission.duration_minutes > 0 && (
            <span className="flex items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400">
              <Clock size={12} />
              {formatDurationShort(mission.duration_minutes)}
            </span>
          )}
        </div>
      </div>
      <Button size="sm" variant="outline" onClick={onAccept}>
        <Plus size={16} />
        قبول وبدء المهمة
      </Button>
    </div>
  );
}
