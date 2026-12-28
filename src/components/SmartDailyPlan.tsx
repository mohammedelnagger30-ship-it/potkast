import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowLeft,
  BookHeart,
  CheckCircle2,
  Clock,
  Headphones,
  Loader2,
  ListMusic,
  Pause,
  PenLine,
  Play,
  Route,
  Sparkles,
  Target,
  Zap,
} from 'lucide-react';
import { Badge, Button, Card, ProgressBar } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer, useAudioProgress } from '@/context/AudioPlayerContext';
import { localDateKey } from '@/lib/appDate';
import { startMission } from '@/lib/missionReview';
import {
  buildSmartDailyPlan,
  defaultTimeBudget,
  type PlanTimeBudget,
  type SmartPlanEpisodeCandidate,
  type SmartPlanMissionCandidate,
  type SmartPlanPathInput,
} from '@/lib/smartDailyPlan';
import { supabase } from '@/lib/supabase';
import { moodMeta, type JournalEntry, type LearningPath, type LearningPathStep, type UserPathEnrollment } from '@/types/features';
import { difficultyBadgeVariant, difficultyLabels, type Mission, type UserMission } from '@/types/mission';
import { interestToCategoryMap, type Episode, type ListeningHistory, type Podcast } from '@/types/podcast';

interface SmartDailyPlanProps {
  todayMissions: UserMission[];
  userLevel: number;
  onMissionsChanged?: () => Promise<void> | void;
}

type EpisodeQueryRow = Episode & {
  podcast?: Podcast | Podcast[] | null;
};

type MoodKey = JournalEntry['mood'];

const BUDGET_STORAGE_KEY = 'sada:smart-plan-budget:v1';
const PLAN_DATA_CACHE_KEY = 'sada:smart-plan-data:v1';
const PLAN_DATA_MAX_AGE_MS = 10 * 60 * 1000;

interface CachedPlanPayload {
  userId: string;
  date: string;
  savedAt: number;
  interestCategoryIds: string[];
  catalogMissions: SmartPlanMissionCandidate[];
  episodes: SmartPlanEpisodeCandidate[];
  paths: Array<{
    path: LearningPath;
    steps: LearningPathStep[];
    completedStepIds: string[];
    enrolled: boolean;
  }>;
  todayJournal: JournalEntry | null;
}

function readStoredBudget(fallback: PlanTimeBudget): PlanTimeBudget {
  try {
    const raw = localStorage.getItem(BUDGET_STORAGE_KEY);
    if (raw === '15') return 15;
    if (raw === '30') return 30;
  } catch {
    // Storage is optional.
  }
  return fallback;
}

function readPlanCache(userId: string, date: string): CachedPlanPayload | null {
  try {
    const raw = localStorage.getItem(PLAN_DATA_CACHE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as CachedPlanPayload;
    if (parsed.userId !== userId || parsed.date !== date) return null;
    if (Date.now() - parsed.savedAt > PLAN_DATA_MAX_AGE_MS) return null;
    return parsed;
  } catch {
    return null;
  }
}

function toEpisodeCandidate(
  row: EpisodeQueryRow,
  history?: ListeningHistory,
): SmartPlanEpisodeCandidate {
  const podcastObj = Array.isArray(row.podcast) ? row.podcast[0] : row.podcast;
  const progressSeconds = history?.progress_seconds || 0;
  const completed = Boolean(
    history?.completed
    || (row.duration_seconds > 0 && progressSeconds >= row.duration_seconds * 0.9),
  );
  return {
    id: row.id,
    podcastId: row.podcast_id,
    title: row.title,
    description: row.description,
    audioUrl: row.audio_url,
    durationSeconds: row.duration_seconds || 0,
    publishedAt: row.published_at,
    imageUrl: row.image_url,
    podcastTitle: podcastObj?.title,
    podcastCoverUrl: podcastObj?.cover_url,
    hostName: podcastObj?.host_name,
    categoryId: podcastObj?.category_id ?? null,
    audienceLevel: podcastObj?.audience_level ?? null,
    progressSeconds,
    completed,
    rawEpisode: row,
    rawPodcast: podcastObj ?? undefined,
  };
}

function missionFromRow(m: Mission): SmartPlanMissionCandidate {
  return {
    missionId: m.id,
    title: m.title,
    description: m.description,
    difficulty: m.difficulty,
    xpReward: m.xp_reward,
    durationMinutes: m.duration_minutes,
    minLevel: m.min_level ?? 1,
    categoryId: m.category_id,
    linkedEpisodeId: m.linked_episode_id,
  };
}

const stageBadgeStyles: Record<number, string> = {
  1: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-900/30 dark:text-emerald-300',
  2: 'bg-sky-100 text-sky-700 dark:bg-sky-900/30 dark:text-sky-300',
  3: 'bg-amber-100 text-amber-700 dark:bg-amber-900/30 dark:text-amber-300',
};

const quickMoods: MoodKey[] = ['great', 'good', 'neutral', 'down', 'stressed'];

export function SmartDailyPlan({ todayMissions, userLevel, onMissionsChanged }: SmartDailyPlanProps) {
  const { user, profile } = useAuth();
  const {
    currentEpisode, isPlaying, queue, queueLabel,
    playEpisode, setCurrentQueue, togglePlay,
  } = useAudioPlayer();
  const { currentTime, duration } = useAudioProgress();
  const today = localDateKey();
  const userId = user?.id;

  const initialBudget = useMemo(
    () => readStoredBudget(defaultTimeBudget(profile?.daily_goal_minutes)),
    [profile?.daily_goal_minutes],
  );
  const [timeBudget, setTimeBudget] = useState<PlanTimeBudget>(initialBudget);

  const cached = useMemo(
    () => (userId ? readPlanCache(userId, today) : null),
    [userId, today],
  );

  const [loading, setLoading] = useState(!cached);
  const [interestCategoryIds, setInterestCategoryIds] = useState<string[]>(cached?.interestCategoryIds || []);
  const [catalogMissions, setCatalogMissions] = useState<SmartPlanMissionCandidate[]>(cached?.catalogMissions || []);
  const [episodes, setEpisodes] = useState<SmartPlanEpisodeCandidate[]>(cached?.episodes || []);
  const [paths, setPaths] = useState<SmartPlanPathInput[]>(() =>
    (cached?.paths || []).map((p) => ({
      path: p.path,
      steps: p.steps,
      completedStepIds: new Set(p.completedStepIds),
      enrolled: p.enrolled,
    })),
  );
  const [todayJournal, setTodayJournal] = useState<JournalEntry | null>(cached?.todayJournal || null);

  const [startingMission, setStartingMission] = useState(false);
  const [missionFeedback, setMissionFeedback] = useState<string | null>(null);

  const [reflectionOpen, setReflectionOpen] = useState(false);
  const [reflectionMood, setReflectionMood] = useState<MoodKey>('good');
  const [reflectionText, setReflectionText] = useState('');
  const [savingReflection, setSavingReflection] = useState(false);
  const [reflectionError, setReflectionError] = useState<string | null>(null);

  const loadSmartPlanData = useCallback(async () => {
    if (!userId) return;

    const interestCategoryNames = (profile?.interests || [])
      .map((key) => interestToCategoryMap[key])
      .filter(Boolean);

    const [
      pathsRes,
      stepsRes,
      enrollRes,
      stepProgressRes,
      missionsRes,
      categoriesRes,
      episodesRes,
      journalRes,
    ] = await Promise.all([
      supabase.from('learning_paths').select('*').order('created_at', { ascending: false }),
      supabase.from('learning_path_steps').select('*').order('step_order', { ascending: true }),
      supabase.from('user_path_enrollments').select('*').eq('user_id', userId),
      supabase.from('user_path_step_progress').select('step_id').eq('user_id', userId),
      supabase
        .from('missions')
        .select('*')
        .in('type', ['daily', 'weekly'])
        .order('created_at', { ascending: true })
        .limit(80),
      interestCategoryNames.length > 0
        ? supabase.from('categories').select('id,name_ar').in('name_ar', interestCategoryNames)
        : Promise.resolve({ data: [], error: null }),
      supabase
        .from('episodes')
        .select('*, podcast:podcasts(id,title,cover_url,host_name,category_id,audience_level)')
        .order('plays_count', { ascending: false })
        .limit(45),
      supabase
        .from('journal_entries')
        .select('*')
        .eq('user_id', userId)
        .eq('entry_date', today)
        .order('created_at', { ascending: false })
        .limit(1)
        .maybeSingle(),
    ]);

    const allPaths = (pathsRes.data || []) as LearningPath[];
    const allSteps = (stepsRes.data || []) as LearningPathStep[];
    const enrolledIds = new Set(((enrollRes.data || []) as UserPathEnrollment[]).map((e) => e.path_id));
    const completedStepIds = new Set(((stepProgressRes.data || []) as Array<{ step_id: string }>).map((r) => r.step_id));

    const nextPaths: SmartPlanPathInput[] = allPaths
      .map((path) => ({
        path,
        steps: allSteps.filter((s) => s.path_id === path.id).sort((a, b) => a.step_order - b.step_order),
        completedStepIds,
        enrolled: enrolledIds.has(path.id),
      }))
      .filter((entry) => entry.steps.length > 0);

    const nextCatalogMissions = ((missionsRes.data || []) as Mission[]).map(missionFromRow);
    const nextInterestCategoryIds = ((categoriesRes.data || []) as Array<{ id: string }>).map((c) => c.id);

    const baseEpisodes = (episodesRes.data || []) as EpisodeQueryRow[];
    const seenEpisodeIds = new Set(baseEpisodes.map((ep) => ep.id));

    // Fetch any specific episodes referenced by today's missions or learning path steps
    // that weren't in the top-45 batch.
    const referencedEpisodeIds = Array.from(
      new Set([
        ...todayMissions.map((um) => um.mission?.linked_episode_id).filter(Boolean),
        ...nextCatalogMissions.map((m) => m.linkedEpisodeId).filter(Boolean),
        ...allSteps.map((s) => s.linked_episode_id).filter(Boolean),
      ] as string[]),
    ).filter((id) => !seenEpisodeIds.has(id));

    let extraEpisodes: EpisodeQueryRow[] = [];
    if (referencedEpisodeIds.length > 0) {
      const { data: extraData } = await supabase
        .from('episodes')
        .select('*, podcast:podcasts(id,title,cover_url,host_name,category_id,audience_level)')
        .in('id', referencedEpisodeIds.slice(0, 60));
      extraEpisodes = (extraData || []) as EpisodeQueryRow[];
    }

    const mergedEpisodes = [...baseEpisodes, ...extraEpisodes];
    const allEpIds = mergedEpisodes.map((ep) => ep.id);
    const historyByEp = new Map<string, ListeningHistory>();

    if (allEpIds.length > 0) {
      const { data: historyData } = await supabase
        .from('listening_history')
        .select('*')
        .eq('user_id', userId)
        .in('episode_id', allEpIds);
      for (const row of (historyData || []) as ListeningHistory[]) {
        historyByEp.set(row.episode_id, row);
      }
    }

    const nextEpisodes = mergedEpisodes
      .filter((ep) => Boolean(ep.audio_url))
      .map((ep) => toEpisodeCandidate(ep, historyByEp.get(ep.id)));

    const nextJournal = (journalRes.data as JournalEntry | null) ?? null;

    setInterestCategoryIds(nextInterestCategoryIds);
    setCatalogMissions(nextCatalogMissions);
    setEpisodes(nextEpisodes);
    setPaths(nextPaths);
    setTodayJournal(nextJournal);
    setLoading(false);

    try {
      const payload: CachedPlanPayload = {
        userId,
        date: today,
        savedAt: Date.now(),
        interestCategoryIds: nextInterestCategoryIds,
        catalogMissions: nextCatalogMissions,
        episodes: nextEpisodes,
        paths: nextPaths.map((p) => ({
          path: p.path,
          steps: p.steps,
          completedStepIds: Array.from(p.completedStepIds),
          enrolled: p.enrolled,
        })),
        todayJournal: nextJournal,
      };
      localStorage.setItem(PLAN_DATA_CACHE_KEY, JSON.stringify(payload));
    } catch {
      // Cache is optional.
    }
  }, [userId, profile?.interests, today, todayMissions]);

  useEffect(() => {
    if (!userId) return;
    if (!cached) {
      void loadSmartPlanData();
      return;
    }
    const timer = window.setTimeout(() => {
      void loadSmartPlanData();
    }, 1800);
    return () => window.clearTimeout(timer);
  }, [userId, cached, loadSmartPlanData]);

  const handleSelectBudget = (budget: PlanTimeBudget) => {
    setTimeBudget(budget);
    try {
      localStorage.setItem(BUDGET_STORAGE_KEY, String(budget));
    } catch {
      // Storage is optional.
    }
  };

  // Merge today's assigned UserMissions with catalog missions (preferring UserMission status/id)
  const mergedMissions = useMemo(() => {
    const byMissionId = new Map<string, SmartPlanMissionCandidate>();
    for (const m of catalogMissions) {
      byMissionId.set(m.missionId, m);
    }
    for (const um of todayMissions) {
      if (!um.mission) continue;
      byMissionId.set(um.mission_id, {
        userMissionId: um.id,
        missionId: um.mission_id,
        title: um.mission.title,
        description: um.mission.description,
        difficulty: um.mission.difficulty,
        xpReward: um.mission.xp_reward,
        durationMinutes: um.mission.duration_minutes,
        minLevel: um.mission.min_level ?? 1,
        categoryId: um.mission.category_id,
        linkedEpisodeId: um.mission.linked_episode_id,
        status: um.status,
        requestStatus: um.request_status,
        reviewStatus: um.review_status,
      });
    }
    return Array.from(byMissionId.values());
  }, [catalogMissions, todayMissions]);

  const plan = useMemo(
    () =>
      buildSmartDailyPlan({
        dateKey: today,
        userLevel,
        timeBudget,
        interestCategoryIds,
        missions: mergedMissions,
        episodes,
        paths,
      }),
    [today, userLevel, timeBudget, interestCategoryIds, mergedMissions, episodes, paths],
  );

  const handleStartPlanMission = async () => {
    const umId = plan.mission?.userMissionId;
    if (!umId || startingMission) return;
    setStartingMission(true);
    setMissionFeedback(null);
    try {
      const result = await startMission(umId);
      setMissionFeedback(
        result?.alreadyStarted
          ? 'المهمة قيد التنفيذ بالفعل — يمكنك إرسال الإثبات من صفحة المهام.'
          : 'بدأت المهمة! عند الانتهاء اكتب إثباتك من صفحة المهام.',
      );
      await onMissionsChanged?.();
    } catch (err) {
      setMissionFeedback(err instanceof Error ? err.message : 'تعذّر بدء المهمة الآن');
    } finally {
      setStartingMission(false);
    }
  };

  const isCurrentEpisodeActive = Boolean(plan.episode && currentEpisode?.id === plan.episode.id);
  const isCurrentEpisodePlaying = isCurrentEpisodeActive && isPlaying;
  const isPlanQueuePinned = Boolean(
    plan.episode && queueLabel === 'خطة اليوم' && queue.some((episode) => episode.id === plan.episode?.id),
  );

  const handlePlayPlanEpisode = () => {
    if (!plan.episode?.rawEpisode) return;
    if (currentEpisode?.id === plan.episode.id) {
      togglePlay();
    } else {
      const planQueue = queue.some((episode) => episode.id === plan.episode?.id)
        ? queue
        : [plan.episode.rawEpisode];
      playEpisode(
        plan.episode.rawEpisode,
        plan.episode.rawPodcast,
        planQueue,
        0,
        isPlanQueuePinned ? 'خطة اليوم' : undefined,
      );
    }
  };

  const handlePinPlanQueue = () => {
    const episode = plan.episode?.rawEpisode;
    if (!episode) return;
    const pinnedQueue = currentEpisode && currentEpisode.id !== episode.id
      ? [currentEpisode, episode]
      : [episode];
    setCurrentQueue(pinnedQueue, 'خطة اليوم');
  };

  const handleSaveReflection = async () => {
    if (!userId || savingReflection) return;
    const trimmed = reflectionText.trim();
    if (trimmed.length < 3) {
      setReflectionError('اكتب جملة قصيرة على الأقل (3 أحرف فأكثر).');
      return;
    }
    setSavingReflection(true);
    setReflectionError(null);
    try {
      const { data, error } = await supabase
        .from('journal_entries')
        .insert({
          user_id: userId,
          entry_date: today,
          mood: reflectionMood,
          content: trimmed,
          linked_mission_id: plan.mission?.missionId ?? null,
          linked_episode_id: plan.episode?.id ?? null,
        })
        .select('*')
        .single();

      if (error) throw error;

      // If this reflection corresponds to an unlocked learning path step, mark it complete too.
      if (plan.reflection.pathStepId && plan.reflection.isPathStepUnlocked) {
        await supabase.rpc('complete_learning_step', {
          p_step_id: plan.reflection.pathStepId,
          p_completed: true,
        });
      }

      setTodayJournal(data as JournalEntry);
      setReflectionText('');
      setReflectionOpen(false);
      await loadSmartPlanData();
    } catch (err) {
      setReflectionError(err instanceof Error ? err.message : 'تعذّر حفظ التأمل. حاول مرة أخرى.');
    } finally {
      setSavingReflection(false);
    }
  };

  // Live listen progress combining saved history and currently playing position
  const activeSeconds = isCurrentEpisodeActive
    ? Math.max(currentTime, plan.episode?.progressSeconds || 0)
    : plan.episode?.progressSeconds || 0;
  const effectiveDurationSeconds = isCurrentEpisodeActive && duration > 0
    ? duration
    : plan.episode?.durationSeconds || 0;
  const targetListenSeconds = (plan.episode?.plannedListenMinutes || 0) * 60;

  const missionDone = plan.mission?.status === 'completed';
  const episodeDone = Boolean(
    plan.episode && (
      plan.episode.completed
      || (effectiveDurationSeconds > 0 && activeSeconds >= effectiveDurationSeconds * 0.9)
      || (plan.episode.isPartialListen && targetListenSeconds > 0 && activeSeconds >= targetListenSeconds)
    ),
  );
  const reflectionDone = Boolean(todayJournal);
  const completedParts = Number(missionDone) + Number(episodeDone) + Number(reflectionDone);
  const planProgressPct = Math.round((completedParts / 3) * 100);

  return (
    <Card id="smart-daily-plan" className="animate-fade-in-up border-primary-200/80 dark:border-primary-800/40 bg-gradient-to-br from-white via-white to-primary-50/40 dark:from-neutral-900 dark:via-neutral-900 dark:to-primary-950/20">
      {/* Header + Time Budget Switch */}
      <div className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between mb-4">
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-2 mb-1.5">
            <span className="inline-flex items-center gap-1.5 rounded-full bg-primary-600 px-3 py-1 text-xs font-bold text-white shadow-sm">
              <Sparkles size={13} />
              خطة اليوم الذكية
            </span>
            <span
              className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-bold ${
                stageBadgeStyles[plan.stage.stage] || stageBadgeStyles[1]
              }`}
            >
              المرحلة {plan.stage.ordinal}: {plan.stage.name}
            </span>
            <span className="inline-flex items-center gap-1 rounded-full bg-neutral-100 dark:bg-neutral-800 px-2.5 py-1 text-xs font-semibold text-neutral-600 dark:text-neutral-300">
              <Clock size={12} />
              ~{plan.totalEstimatedMinutes} دقيقة
            </span>
          </div>

          <h2 className="text-lg sm:text-xl font-extrabold text-neutral-900 dark:text-white">
            {completedParts === 3
              ? 'أنجزت خطة اليوم بالكامل! أحسنت'
              : 'ابدأ بهذه الثلاث خطوات دون حيرة'}
          </h2>
          <p className="text-xs sm:text-sm text-neutral-500 dark:text-neutral-400 mt-0.5">
            {plan.activePath?.enrolled ? (
              <>
                من مسارك{' '}
                <Link
                  to="/learning-paths"
                  state={plan.activePath.nextStepId ? {
                    learningPathResume: {
                      pathId: plan.activePath.id,
                      stepId: plan.activePath.nextStepId,
                    },
                  } : undefined}
                  className="font-bold text-primary-600 dark:text-primary-400 hover:underline"
                >
                  {plan.activePath.coverEmoji} {plan.activePath.title}
                </Link>{' '}
                ({plan.activePath.completedSteps}/{plan.activePath.totalSteps} خطوات)
              </>
            ) : (
              `${plan.stage.hint} — مصممة لمستواك (${plan.userLevel})`
            )}
          </p>
        </div>

        {/* Time budget pills */}
        <div className="flex flex-col items-start sm:items-end gap-1.5 shrink-0">
          <span className="text-[11px] font-semibold text-neutral-500 dark:text-neutral-400">وقتك المتاح اليوم</span>
          <div className="inline-flex rounded-xl bg-neutral-100 dark:bg-neutral-800 p-1" role="group" aria-label="اختر الوقت المتاح">
            {([15, 30] as const).map((budget) => (
              <button
                key={budget}
                type="button"
                aria-pressed={timeBudget === budget}
                onClick={() => handleSelectBudget(budget)}
                className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-bold transition-all ${
                  timeBudget === budget
                    ? 'bg-white dark:bg-neutral-900 text-primary-600 dark:text-primary-400 shadow-sm'
                    : 'text-neutral-500 dark:text-neutral-400 hover:text-neutral-800 dark:hover:text-neutral-200'
                }`}
              >
                {budget} دقيقة
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Progress */}
      <div className="mb-4">
        <div className="flex items-center justify-between text-xs mb-1.5">
          <span className="font-semibold text-neutral-500 dark:text-neutral-400">
            تقدم خطة اليوم
          </span>
          <span className="font-bold text-primary-700 dark:text-primary-300">
            {completedParts}/3 خطوات
          </span>
        </div>
        <ProgressBar value={planProgressPct} variant="accent" size="sm" />
      </div>

      {loading ? (
        <div role="status" aria-live="polite" aria-label="جارٍ تجهيز خطة اليوم" className="space-y-3 py-2">
          {[1, 2, 3].map((item) => (
            <div
              key={item}
              className="h-20 rounded-2xl bg-neutral-100 dark:bg-neutral-800/60 animate-pulse"
            />
          ))}
        </div>
      ) : (
        <div className="space-y-3">
          {/* 1. Mission */}
          <div
            className={`rounded-2xl border p-4 transition-all ${
              missionDone
                ? 'border-success-200 bg-success-50/60 dark:border-success-900/40 dark:bg-success-900/10'
                : 'border-neutral-200/80 bg-white dark:border-neutral-800 dark:bg-neutral-900/60'
            }`}
          >
            <div className="flex items-start gap-3">
              <div
                className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                  missionDone
                    ? 'bg-success-500 text-white'
                    : 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400'
                }`}
              >
                {missionDone ? <CheckCircle2 size={20} /> : <Target size={20} />}
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2 mb-1">
                  <span className="text-[11px] font-bold text-primary-600 dark:text-primary-400">
                    1. مهمة اليوم
                  </span>
                  {plan.mission && (
                    <>
                      <Badge variant={difficultyBadgeVariant[plan.mission.difficulty]} size="sm">
                        {difficultyLabels[plan.mission.difficulty]}
                      </Badge>
                      <span className="inline-flex items-center gap-0.5 text-xs font-bold text-accent-600 dark:text-accent-400">
                        <Zap size={12} />+{plan.mission.xpReward}
                      </span>
                      <span className="inline-flex items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                        <Clock size={12} />
                        {plan.mission.plannedMinutes} د
                      </span>
                    </>
                  )}
                </div>

                {plan.mission ? (
                  <>
                    <h3
                      className={`font-bold text-sm sm:text-base ${
                        missionDone
                          ? 'line-through text-neutral-600 dark:text-neutral-400'
                          : 'text-neutral-900 dark:text-white'
                      }`}
                    >
                      {plan.mission.title}
                    </h3>
                    <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">
                      {plan.mission.fitReason}
                      {plan.mission.description ? ` • ${plan.mission.description}` : ''}
                    </p>
                    {missionFeedback && (
                      <p className="mt-2 text-xs font-semibold text-primary-600 dark:text-primary-400">
                        {missionFeedback}
                      </p>
                    )}

                    <div className="mt-3 flex flex-wrap items-center gap-2">
                      {missionDone ? (
                        <Badge variant="success" size="sm">مكتملة ✓</Badge>
                      ) : plan.mission.reviewStatus === 'pending' ? (
                        <Badge variant="warning" size="sm">الإثبات تحت المراجعة</Badge>
                      ) : plan.mission.userMissionId && plan.mission.status === 'pending' ? (
                        <>
                          <Button
                            size="sm"
                            onClick={() => void handleStartPlanMission()}
                            disabled={startingMission}
                            leftIcon={startingMission ? <Loader2 size={14} className="animate-spin" /> : <Play size={14} />}
                          >
                            ابدأ المهمة
                          </Button>
                          <Link
                            to="/missions"
                            className="inline-flex min-h-9 items-center gap-1 text-xs font-semibold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 px-2 py-1"
                          >
                            صفحة المهام
                            <ArrowLeft size={13} />
                          </Link>
                        </>
                      ) : plan.mission.userMissionId && plan.mission.status === 'in_progress' ? (
                        <Link
                          to="/missions"
                          className="inline-flex items-center gap-1.5 rounded-lg bg-primary-600 hover:bg-primary-700 px-3 py-1.5 text-xs font-bold text-white transition"
                        >
                          أكمل وأرسل الإثبات
                          <ArrowLeft size={13} />
                        </Link>
                      ) : (
                        <Link
                          to={plan.mission.fromLearningPathId ? '/learning-paths' : '/missions'}
                          state={plan.mission.fromLearningPathId ? {
                            learningPathResume: {
                              pathId: plan.mission.fromLearningPathId,
                              stepId: plan.mission.fromPathStepId || null,
                            },
                          } : undefined}
                          className="inline-flex items-center gap-1.5 rounded-lg bg-primary-600 hover:bg-primary-700 px-3 py-1.5 text-xs font-bold text-white transition"
                        >
                          افتح المهمة
                          <ArrowLeft size={13} />
                        </Link>
                      )}
                    </div>
                  </>
                ) : (
                  <p className="text-xs text-neutral-500 dark:text-neutral-400">
                    لا توجد مهمة متاحة حالياً — افتح{' '}
                    <Link to="/missions" className="font-bold text-primary-600 underline">صفحة المهام</Link>{' '}
                    لاختيار مهمة جديدة.
                  </p>
                )}
              </div>
            </div>
          </div>

          {/* 2. Linked Podcast Episode */}
          <div
            className={`rounded-2xl border p-4 transition-all ${
              episodeDone
                ? 'border-success-200 bg-success-50/60 dark:border-success-900/40 dark:bg-success-900/10'
                : 'border-neutral-200/80 bg-white dark:border-neutral-800 dark:bg-neutral-900/60'
            }`}
          >
            <div className="flex items-start gap-3">
              <div
                className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                  episodeDone
                    ? 'bg-success-500 text-white'
                    : 'bg-accent-100 dark:bg-accent-900/30 text-accent-600 dark:text-accent-400'
                }`}
              >
                {episodeDone ? <CheckCircle2 size={20} /> : <Headphones size={20} />}
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2 mb-1">
                  <span className="text-[11px] font-bold text-accent-600 dark:text-accent-400">
                    2. حلقة البودكاست المرتبطة
                  </span>
                  {plan.episode && (
                    <>
                      <span className="inline-flex items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                        <Clock size={12} />
                        {plan.episode.plannedListenMinutes} د
                        {plan.episode.isPartialListen ? ` (من ${plan.episode.actualMinutes} د)` : ''}
                      </span>
                      {episodeDone && <Badge variant="success" size="sm">أنجزت الاستماع ✓</Badge>}
                    </>
                  )}
                </div>

                {plan.episode ? (
                  <>
                    <h3 className="font-bold text-sm sm:text-base text-neutral-900 dark:text-white truncate">
                      {plan.episode.title}
                    </h3>
                    <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">
                      {plan.episode.linkReason}
                      {plan.episode.podcastTitle ? ` • ${plan.episode.podcastTitle}` : ''}
                      {plan.episode.hostName ? ` (${plan.episode.hostName})` : ''}
                    </p>
                    {plan.episode.isPartialListen && !episodeDone && (
                      <p className="text-[11px] text-amber-700 dark:text-amber-300 mt-1">
                        للالتزام بوقت {timeBudget} دقيقة: استمع لأول {plan.episode.plannedListenMinutes} دقائق اليوم وأكمل الباقي لاحقاً.
                      </p>
                    )}

                    <div className="mt-3 flex flex-wrap items-center gap-2">
                      {plan.episode.rawEpisode && (
                        <Button
                          size="sm"
                          variant={isCurrentEpisodePlaying ? 'secondary' : 'accent'}
                          onClick={handlePlayPlanEpisode}
                          leftIcon={isCurrentEpisodePlaying ? <Pause size={14} /> : <Play size={14} />}
                        >
                          {isCurrentEpisodePlaying ? 'إيقاف مؤقت' : 'استمع الآن'}
                        </Button>
                      )}
                      {plan.episode.rawEpisode && (
                        <Button
                          size="sm"
                          variant={isPlanQueuePinned ? 'secondary' : 'ghost'}
                          onClick={handlePinPlanQueue}
                          disabled={isPlanQueuePinned}
                          leftIcon={isPlanQueuePinned ? <CheckCircle2 size={14} /> : <ListMusic size={14} />}
                        >
                          {isPlanQueuePinned ? 'مثبتة في قائمة الاستماع' : 'تثبيت خطة اليوم'}
                        </Button>
                      )}
                      <Link
                        to={`/podcasts/${plan.episode.podcastId}`}
                        state={plan.episode.learningPathPlayback ? {
                          learningPathPlayback: plan.episode.learningPathPlayback,
                        } : undefined}
                        className="inline-flex items-center gap-1 rounded-lg bg-neutral-100 hover:bg-neutral-200 dark:bg-neutral-800 dark:hover:bg-neutral-700 px-3 py-1.5 text-xs font-bold text-neutral-700 dark:text-neutral-200 transition"
                      >
                        صفحة الحلقة
                        <ArrowLeft size={13} />
                      </Link>
                    </div>
                  </>
                ) : (
                  <p className="text-xs text-neutral-500 dark:text-neutral-400">
                    اختر حلقة مناسبة من{' '}
                    <Link to="/podcasts" className="font-bold text-primary-600 underline">مكتبة البودكاست</Link>.
                  </p>
                )}
              </div>
            </div>
          </div>

          {/* 3. Short Reflection / Writing */}
          <div
            className={`rounded-2xl border p-4 transition-all ${
              reflectionDone
                ? 'border-success-200 bg-success-50/60 dark:border-success-900/40 dark:bg-success-900/10'
                : 'border-neutral-200/80 bg-white dark:border-neutral-800 dark:bg-neutral-900/60'
            }`}
          >
            <div className="flex items-start gap-3">
              <div
                className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                  reflectionDone
                    ? 'bg-success-500 text-white'
                    : 'bg-pink-100 dark:bg-pink-900/30 text-pink-600 dark:text-pink-400'
                }`}
              >
                {reflectionDone ? <CheckCircle2 size={20} /> : <PenLine size={20} />}
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2 mb-1">
                  <span className="text-[11px] font-bold text-pink-600 dark:text-pink-400">
                    3. {plan.reflection.title}
                  </span>
                  <span className="inline-flex items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                    <Clock size={12} />
                    {plan.reflection.plannedMinutes} د
                  </span>
                  {reflectionDone && <Badge variant="success" size="sm">تم التدوين ✓</Badge>}
                </div>

                <p className="text-xs sm:text-sm font-medium text-neutral-700 dark:text-neutral-300 leading-relaxed">
                  {plan.reflection.prompt}
                </p>

                {todayJournal ? (
                  <div className="mt-2.5 rounded-xl bg-white/80 dark:bg-neutral-800/60 p-3 border border-success-200/70 dark:border-success-900/30">
                    <p className="text-xs text-neutral-600 dark:text-neutral-300 line-clamp-2">
                      {moodMeta[todayJournal.mood]?.emoji} {todayJournal.content}
                    </p>
                    <Link
                      to="/journal"
                      className="mt-2 inline-flex items-center gap-1 text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline"
                    >
                      <BookHeart size={13} />
                      عرض في مذكراتي
                      <ArrowLeft size={12} />
                    </Link>
                  </div>
                ) : (
                  <>
                    {!reflectionOpen ? (
                      <div className="mt-3 flex flex-wrap items-center gap-2">
                        <Button
                          size="sm"
                          variant="outline"
                          onClick={() => setReflectionOpen(true)}
                          leftIcon={<PenLine size={14} />}
                        >
                          اكتب تأملك السريع
                        </Button>
                        <Link
                          to="/journal"
                          state={{
                            journalCapture: {
                              episodeId: plan.episode?.id || '',
                              missionId: plan.mission?.missionId || '',
                              text: `${plan.reflection.prompt}\n`,
                            },
                          }}
                          className="inline-flex min-h-9 items-center gap-1 text-xs font-semibold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 px-2 py-1"
                        >
                          افتح في مذكراتي
                          <ArrowLeft size={13} />
                        </Link>
                      </div>
                    ) : (
                      <div className="mt-3 space-y-2.5 animate-fade-in">
                        <div className="flex flex-wrap items-center gap-1.5">
                          {quickMoods.map((m) => (
                            <button
                              key={m}
                              type="button"
                              onClick={() => setReflectionMood(m)}
                              className={`inline-flex items-center gap-1 rounded-lg px-2.5 py-1 text-xs font-semibold transition ${
                                reflectionMood === m
                                  ? 'bg-primary-600 text-white'
                                  : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-300'
                              }`}
                            >
                              <span>{moodMeta[m].emoji}</span>
                              <span>{moodMeta[m].label}</span>
                            </button>
                          ))}
                        </div>
                        <textarea
                          value={reflectionText}
                          onChange={(e) => {
                            setReflectionText(e.target.value);
                            if (reflectionError) setReflectionError(null);
                          }}
                          rows={2}
                          placeholder="اكتب جملتين تعبّران عن خلاصة اليوم..."
                          className="w-full rounded-xl border border-neutral-200 dark:border-neutral-700 bg-neutral-50 dark:bg-neutral-800 px-3 py-2 text-sm text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:border-primary-500 focus:outline-none focus:ring-2 focus:ring-primary-500/20 resize-none"
                        />
                        {reflectionError && (
                          <p className="text-xs font-semibold text-error-600 dark:text-error-400">
                            {reflectionError}
                          </p>
                        )}
                        <div className="flex flex-wrap items-center gap-2">
                          <Button
                            size="sm"
                            onClick={() => void handleSaveReflection()}
                            disabled={savingReflection}
                            leftIcon={savingReflection ? <Loader2 size={14} className="animate-spin" /> : <CheckCircle2 size={14} />}
                          >
                            {savingReflection ? 'جارٍ الحفظ...' : 'حفظ التأمل'}
                          </Button>
                          <Button
                            size="sm"
                            variant="ghost"
                            onClick={() => {
                              setReflectionOpen(false);
                              setReflectionError(null);
                            }}
                          >
                            إلغاء
                          </Button>
                        </div>
                      </div>
                    )}
                  </>
                )}
              </div>
            </div>
          </div>

          {/* Learning paths bridge footer */}
          {!plan.activePath?.enrolled && (
            <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl bg-primary-50/80 dark:bg-primary-900/20 px-3.5 py-2.5 text-xs">
              <span className="inline-flex items-center gap-1.5 text-primary-800 dark:text-primary-200 font-medium">
                <Route size={14} className="shrink-0" />
                {plan.activePath
                  ? `مسار مقترح لمستواك: ${plan.activePath.coverEmoji} ${plan.activePath.title} (التأسيس → التطبيق → الإتقان)`
                  : 'اختر مسار تعلّم لربط خطتك اليومية بمراحل التأسيس والتطبيق والإتقان.'}
              </span>
              <Link
                to="/learning-paths"
                className="inline-flex items-center gap-1 font-bold text-primary-700 dark:text-primary-300 hover:underline shrink-0"
              >
                مسارات التعلّم
                <ArrowLeft size={13} />
              </Link>
            </div>
          )}
        </div>
      )}
    </Card>
  );
}
