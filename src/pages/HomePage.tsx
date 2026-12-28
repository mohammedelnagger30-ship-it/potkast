import { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { Layout } from '@/components/layout';
import { Card, Badge, ProgressBar } from '@/components/ui';
import { Sparkles, Mic, Target, TrendingUp, ArrowLeft, Zap, Flame, Lightbulb, Quote, ScrollText, Brain, RefreshCw, AlertCircle, Loader2, Clock } from 'lucide-react';
import { Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { useProgress } from '@/context/ProgressContext';
import { supabase } from '@/lib/supabase';
import { levelFromXp, xpProgressInLevel } from '@/lib/gamification';
import { pluralArabic } from '@/lib/arabicPlural';
import { getDailyTip, type Tip } from '@/lib/notifications';
import { localDateKey, localDateKeyFromIso } from '@/lib/appDate';
import { DailyWheel } from '@/components/DailyWheel';
import { FeaturedHosts } from '@/components/FeaturedHosts';
import { LeaderboardPreviewCard } from '@/components/LeaderboardPreviewCard';
import { PushCoveragePrompt } from '@/components/PushCoveragePrompt';
import { SmartDailyPlan } from '@/components/SmartDailyPlan';
import { PersonalizedRecommendations } from '@/components/PersonalizedRecommendations';
import { ReelsSpotlight } from '@/components/ReelsSpotlight';
import type { UserMission } from '@/types/mission';
import { Route, BookHeart, CircleDot } from 'lucide-react';

const tipTypeMeta: Record<string, { icon: typeof Lightbulb; label: string; color: string }> = {
  advice: { icon: Lightbulb, label: 'نصيحة', color: 'text-accent-600 bg-accent-100 dark:bg-accent-900/30 dark:text-accent-300' },
  quote: { icon: Quote, label: 'اقتباس', color: 'text-primary-600 bg-primary-100 dark:bg-primary-900/30 dark:text-primary-300' },
  verse: { icon: ScrollText, label: 'آية', color: 'text-success-600 bg-success-100 dark:bg-success-900/30 dark:text-success-300' },
  hadith: { icon: ScrollText, label: 'حديث', color: 'text-primary-600 bg-primary-100 dark:bg-primary-900/30 dark:text-primary-300' },
  fact: { icon: Brain, label: 'معلومة', color: 'text-warning-600 bg-warning-100 dark:bg-warning-900/30 dark:text-warning-300' },
};

const HOME_CACHE_KEY = 'sada:home-cache-v2';
const HOME_CACHE_MAX_AGE = 10 * 60 * 1000;

interface HomeSnapshot {
  userId: string;
  date: string;
  stats: { missionsCompleted: number; xp: number; streak: number };
  missions: UserMission[];
  tip: Tip | null;
  savedAt: number;
}

function readHomeCache(userId: string, today: string): HomeSnapshot | null {
  try {
    const raw = localStorage.getItem(HOME_CACHE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as HomeSnapshot;
    if (parsed.userId !== userId || parsed.date !== today) return null;
    if (Date.now() - parsed.savedAt > HOME_CACHE_MAX_AGE) return null;
    return parsed;
  } catch {
    return null;
  }
}

const emptyStats = { missionsCompleted: 0, xp: 0, streak: 0 };

export default function HomePage() {
  const { user, profile } = useAuth();
  const { progress } = useProgress();
  const today = localDateKey();
  const cached = useMemo(() => (user ? readHomeCache(user.id, today) : null), [user, today]);

  const [stats, setStats] = useState(cached?.stats || emptyStats);
  const [todayMissions, setTodayMissions] = useState<UserMission[]>(cached?.missions || []);
  const [dailyTip, setDailyTip] = useState<Tip | null>(cached?.tip || null);
  const [tipLoading, setTipLoading] = useState(!cached);
  const [dataReady, setDataReady] = useState(!!cached);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [retryCount, setRetryCount] = useState(0);
  // Tracks whether real data has ever been painted. A failed cold read must
  // never be rendered as an error page while the account is still settling.
  const hasLoadedRef = useRef(!!cached);

  const loadHomeData = useCallback(async () => {
    if (!user) return;
    setLoadError(null);

    // These calls do not depend on each other. Running them together removes
    // the old request waterfall that made the home page feel slow to open.
    const [completedRes, todayRes, tip] = await Promise.all([
      supabase
        .from('user_missions')
        .select('id, completed_at, assigned_date, status, mission:missions(*)')
        .eq('user_id', user.id)
        .eq('status', 'completed'),
      supabase
        .from('user_missions')
        .select('*, mission:missions(*)')
        .eq('user_id', user.id)
        .eq('assigned_date', today)
        .order('created_at', { ascending: true }),
      getDailyTip(user, profile?.interests || []),
    ]);

    // A failed read must never be painted or cached as a real zero. On a cold
    // start the account can still be settling, so retry briefly before
    // replacing the loading indicator with a recoverable error.
    const error = completedRes.error ?? todayRes.error;
    if (error) {
      console.error('Loading home data failed:', error);
      setLoadError(error.message || 'تعذّر تحميل البيانات');
      setTipLoading(false);
      return;
    }
    hasLoadedRef.current = true;
    setRetryCount(0);

    const completedMissions = completedRes.data || [];
    let todayData = todayRes.data || [];

    // Ensure today's daily missions exist even before the user visits /missions,
    // so SmartDailyPlan on Home always has actionable daily missions ready.
    if (todayData.length === 0) {
      const { error: assignErr } = await supabase.rpc('assign_my_daily_missions');
      if (!assignErr) {
        const refreshedTodayRes = await supabase
          .from('user_missions')
          .select('*, mission:missions(*)')
          .eq('user_id', user.id)
          .eq('assigned_date', today)
          .order('created_at', { ascending: true });
        if (!refreshedTodayRes.error && refreshedTodayRes.data) {
          todayData = refreshedTodayRes.data;
        }
      }
    }

    const allCompleted = completedMissions
      .filter((um) => um.completed_at)
      .map((um) => localDateKeyFromIso(um.completed_at));
    const uniqueDates = [...new Set(allCompleted)].sort().reverse();
    let currentStreak = 0;
    if (uniqueDates.length > 0) {
      const todayMs = Date.parse(`${today}T00:00:00Z`);
      const todayStr = localDateKey(todayMs, 'UTC');
      const yesterdayStr = localDateKey(todayMs - 86400000, 'UTC');
      if (uniqueDates[0] === todayStr || uniqueDates[0] === yesterdayStr) {
        currentStreak = 1;
        for (let i = 1; i < uniqueDates.length; i++) {
          const diff = (Date.parse(`${uniqueDates[i - 1]}T00:00:00Z`)
            - Date.parse(`${uniqueDates[i]}T00:00:00Z`)) / 86400000;
          if (diff === 1) currentStreak++;
          else break;
        }
      }
    }

    const nextStats = {
      missionsCompleted: completedMissions.length,
      xp: profile?.xp || 0,
      streak: currentStreak,
    };
    const missions = todayData as UserMission[];

    setTodayMissions(missions);
    setStats(nextStats);
    setDailyTip(tip);
    setTipLoading(false);
    setDataReady(true);

    try {
      const snapshot: HomeSnapshot = {
        userId: user.id,
        date: today,
        stats: nextStats,
        missions,
        tip,
        savedAt: Date.now(),
      };
      localStorage.setItem(HOME_CACHE_KEY, JSON.stringify(snapshot));
    } catch {
      // Storage is optional.
    }
  }, [user, profile, today]);

  useEffect(() => {
    // A fresh local snapshot paints immediately; refresh quietly afterwards so
    // the first screen never waits on four Supabase calls.
    if (!cached) {
      void loadHomeData();
      return;
    }
    const timer = window.setTimeout(() => { void loadHomeData(); }, 2500);
    return () => window.clearTimeout(timer);
  }, [loadHomeData, cached]);

  // Retry a cold read briefly before showing a recoverable error in the card.
  useEffect(() => {
    if (!loadError || hasLoadedRef.current || retryCount >= 3) return;
    const timer = window.setTimeout(() => {
      setRetryCount((count) => count + 1);
      void loadHomeData();
    }, 400 * (retryCount + 1));
    return () => window.clearTimeout(timer);
  }, [loadError, retryCount, loadHomeData]);

  const displayName = profile?.name || 'صديقنا';
  const level = levelFromXp(stats.xp);
  const xpProgress = xpProgressInLevel(stats.xp);
  const todayCompleted = todayMissions.filter((m) => m.status === 'completed').length;
  const todayProgressPct = todayMissions.length > 0 ? (todayCompleted / todayMissions.length) * 100 : 0;
  const nextMission = todayMissions.find((m) => m.status !== 'completed');

  if (!dataReady) {
    const hasPersistentError = Boolean(loadError && retryCount >= 3);
    return (
      <Layout title="الرئيسية" hideHeader wide>
        <div className="mx-auto max-w-2xl py-10 sm:py-16">
          <Card className="py-14 text-center">
            {hasPersistentError ? (
              <AlertCircle className="mx-auto mb-3 text-amber-600" size={32} />
            ) : (
              <Loader2 className="mx-auto mb-3 animate-spin text-primary-600" size={32} />
            )}
            <h2 className="text-lg font-bold text-neutral-900 dark:text-white mb-2">
              {hasPersistentError ? 'تعذّر تحميل رحلتك' : 'جارٍ تجهيز رحلتك...'}
            </h2>
            <p className="text-sm text-neutral-500 dark:text-neutral-400">
              {hasPersistentError
                ? 'في مشكلة في تحميل بيانات حسابك. تحقق من الاتصال والصلاحيات ثم أعد المحاولة.'
                : 'نجهّز بيانات رحلتك الآن.'}
            </p>
            {hasPersistentError && (
              <button
                type="button"
                onClick={() => {
                  setRetryCount(0);
                  void loadHomeData();
                }}
                className="mt-5 inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-primary-600 text-white font-bold text-sm"
              >
                <RefreshCw size={15} /> إعادة المحاولة
              </button>
            )}
          </Card>
        </div>
      </Layout>
    );
  }

  const statItems = [
    { icon: Mic, label: 'حلقات مكتملة', value: progress.completedEpisodes.toString(), tint: 'bg-primary-100 text-primary-700 dark:bg-primary-900/40 dark:text-primary-300' },
    { icon: Target, label: 'مهام مكتملة', value: stats.missionsCompleted.toString(), tint: 'bg-accent-100 text-accent-700 dark:bg-accent-900/40 dark:text-accent-300' },
    { icon: Flame, label: 'أيام متتالية', value: stats.streak.toString(), tint: 'bg-warning-100 text-warning-700 dark:bg-warning-900/40 dark:text-warning-300' },
    { icon: Zap, label: 'نقاط الخبرة', value: stats.xp.toLocaleString('ar-EG'), tint: 'bg-success-100 text-success-700 dark:bg-success-900/40 dark:text-success-300' },
  ];

  return (
    <Layout title="الرئيسية" hideHeader wide>
      <div className="space-y-8 sm:space-y-10">
        {loadError && (
          <div className="flex items-center gap-3 rounded-2xl border border-amber-200/80 bg-amber-50 px-4 py-3 text-sm text-amber-800 dark:border-amber-900/40 dark:bg-amber-900/20 dark:text-amber-200">
            <AlertCircle size={17} className="flex-shrink-0" />
            <span className="flex-1">تعذّر تحديث البيانات: {loadError}. المعروض أدناه آخر قراءة ناجحة.</span>
            <button type="button" onClick={() => { void loadHomeData(); }} className="font-bold underline whitespace-nowrap">
              إعادة المحاولة
            </button>
          </div>
        )}

        <PushCoveragePrompt />

        {/* Hero */}
        <section className="overflow-hidden rounded-[26px] sm:rounded-[30px] bg-[linear-gradient(135deg,rgb(var(--primary-800)/1)_0%,rgb(var(--primary-700)/1)_45%,rgb(var(--primary-900)/1)_100%)] text-white shadow-[0_20px_70px_-30px_rgb(var(--primary-800)/0.65)]">
          <div className="px-5 py-6 sm:px-8 sm:py-9 lg:px-10 lg:py-10">
            <div className="grid gap-6 xl:gap-8 xl:grid-cols-[minmax(0,1.25fr)_420px] xl:items-end">
              <div className="min-w-0">
                <div className="flex flex-wrap items-center gap-2 mb-3 sm:mb-5">
                  <span className="inline-flex items-center gap-1.5 rounded-full bg-white/12 px-3 py-1 text-xs font-bold text-white ring-1 ring-white/15">
                    <Sparkles size={13} className="text-accent-300" />
                    مساحة التطوير اليومية
                  </span>
                  <span className="inline-flex items-center gap-1.5 rounded-full bg-black/10 px-3 py-1 text-xs font-semibold text-primary-50/90 ring-1 ring-white/10">
                    <Clock size={13} />
                    {new Intl.DateTimeFormat('ar-EG', { weekday: 'long', day: 'numeric', month: 'long' }).format(new Date())}
                  </span>
                </div>

                <p className="text-primary-50/90 text-sm sm:text-base font-semibold mb-2">
                  أهلاً بك يا {displayName}
                </p>
                <h1 className="max-w-4xl text-2xl leading-tight font-bold tracking-tight text-white sm:text-3xl sm:leading-tight xl:text-[40px] xl:leading-tight">
                  {stats.missionsCompleted === 0
                    ? 'رحلتك نحو نسخة أفضل منك تبدأ هنا'
                    : `واصل تقدمك — أنجزت ${pluralArabic(stats.missionsCompleted, {
                        zero: 'مهام',
                        one: 'مهمة',
                        two: 'مهمتين',
                        few: 'مهام',
                        many: 'مهمة',
                      })} حتى الآن`}
                </h1>
                <p className="mt-3 sm:mt-5 text-sm sm:text-lg text-primary-50/85 max-w-2xl leading-7 sm:leading-8">
                  خطة واضحة، استماع هادف، ومتابعة حقيقية لتقدمك — كل شيء في مكان واحد وبخطوة تالية واضحة.
                </p>

                <div className="mt-5 sm:mt-8 flex flex-col sm:flex-row gap-3 sm:items-center">
                  <a
                    href="#smart-daily-plan"
                    className="inline-flex items-center justify-center gap-2 rounded-2xl bg-accent-500 hover:bg-accent-400 px-6 py-3 sm:px-7 sm:py-3.5 text-sm sm:text-base font-extrabold text-accent-contrast shadow-lg shadow-black/10 transition-all active:scale-[0.98]"
                  >
                    ابدأ خطة اليوم
                    <ArrowLeft size={18} />
                  </a>
                  <div className="hidden sm:flex gap-3">
                    <Link to="/missions">
                      <span className="inline-flex items-center justify-center gap-2 rounded-2xl bg-white/10 hover:bg-white/15 px-5 py-3.5 text-sm font-bold text-white ring-1 ring-white/15 transition-all">
                        <Target size={16} />
                        المهام
                      </span>
                    </Link>
                    <Link to="/podcasts">
                      <span className="inline-flex items-center justify-center gap-2 rounded-2xl bg-white/10 hover:bg-white/15 px-5 py-3.5 text-sm font-bold text-white ring-1 ring-white/15 transition-all">
                        <Mic size={16} />
                        البودكاست
                      </span>
                    </Link>
                  </div>
                </div>
              </div>

              {/* Summary panel */}
              <div className="rounded-[28px] bg-white/10 ring-1 ring-white/15 backdrop-blur-sm p-4 sm:p-6 lg:p-7">
                <div className="flex items-start justify-between gap-3">
                  <div className="flex items-center gap-3 min-w-0 sm:gap-4">
                    <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-white text-primary-700 font-extrabold text-2xl shadow-sm sm:h-14 sm:w-14">
                      {level}
                    </div>
                    <div className="min-w-0">
                      <p className="text-sm font-semibold text-primary-50/80">مستواك الحالي</p>
                      <p className="text-xl font-extrabold text-white sm:text-2xl">المستوى {level}</p>
                      <p className="text-sm text-primary-50/75 mt-1">{xpProgress.needed - xpProgress.current} نقطة للمستوى التالي</p>
                    </div>
                  </div>
                  <div className="text-left shrink-0">
                    <p className="text-xs font-semibold text-primary-50/70">إجمالي XP</p>
                    <p className="text-2xl font-extrabold text-white">{stats.xp.toLocaleString('ar-EG')}</p>
                  </div>
                </div>

                <div className="mt-6">
                  <div className="h-2.5 rounded-full bg-black/20 overflow-hidden">
                    <div
                      className="h-full rounded-full bg-gradient-to-l from-accent-300 to-accent-500 transition-all duration-700"
                      style={{ width: `${Math.max(4, xpProgress.percent)}%` }}
                    />
                  </div>
                  <div className="mt-2.5 flex items-center justify-between text-xs font-semibold text-primary-50/75">
                    <span>{xpProgress.current} / {xpProgress.needed} XP</span>
                    <span>{Math.round(xpProgress.percent)}%</span>
                  </div>
                </div>

                <div className="mt-6 grid grid-cols-3 gap-2 sm:gap-3">
                  <div className="min-w-0 rounded-2xl bg-primary-950/35 px-2 py-3.5 text-center ring-1 ring-white/10 sm:px-3 sm:py-4">
                    <p className="text-lg font-extrabold text-white leading-none sm:text-2xl">{todayCompleted}/{todayMissions.length || 0}</p>
                    <p className="mt-2 break-keep whitespace-normal text-[11px] font-semibold leading-tight text-primary-50/75 sm:text-xs">مهام اليوم</p>
                  </div>
                  <div className="min-w-0 rounded-2xl bg-primary-950/35 px-2 py-3.5 text-center ring-1 ring-white/10 sm:px-3 sm:py-4">
                    <p className="text-lg font-extrabold text-white leading-none sm:text-2xl">{stats.streak}</p>
                    <p className="mt-2 break-keep whitespace-normal text-[11px] font-semibold leading-tight text-primary-50/75 sm:text-xs">يوم متتالي</p>
                  </div>
                  <div className="min-w-0 rounded-2xl bg-primary-950/35 px-2 py-3.5 text-center ring-1 ring-white/10 sm:px-3 sm:py-4">
                    <p className="text-lg font-extrabold text-white leading-none sm:text-2xl">{progress.completedEpisodes}</p>
                    <p className="mt-2 break-keep whitespace-normal text-[11px] font-semibold leading-tight text-primary-50/75 sm:text-xs">حلقة مكتملة</p>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Main content */}
        <div className="grid gap-8 xl:gap-10 xl:grid-cols-[minmax(0,1.7fr)_minmax(340px,0.95fr)] 2xl:grid-cols-[minmax(0,1.85fr)_minmax(400px,0.9fr)] items-start">
          <div className="space-y-8 min-w-0">
            <SmartDailyPlan
              todayMissions={todayMissions}
              userLevel={level}
              onMissionsChanged={loadHomeData}
            />

            {/* Compact daily missions bar — avoids repeating the full mission list shown in SmartDailyPlan & /missions */}
            <Link to="/missions" className="block group">
              <Card hover className="!p-5">
                <div className="flex items-center justify-between gap-3 mb-3">
                  <div className="flex items-center gap-3 min-w-0">
                    <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
                      <Target size={18} />
                    </div>
                    <div className="min-w-0">
                      <h2 className="text-base font-extrabold text-neutral-900 dark:text-white">مهام اليوم</h2>
                      <p className="text-xs text-neutral-500 dark:text-neutral-400 truncate">
                        {nextMission ? `التالية: ${nextMission.mission?.title}` : 'أكملت كل مهام اليوم — عمل رائع'}
                      </p>
                    </div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    <Badge variant="accent">{todayCompleted}/{todayMissions.length}</Badge>
                    <ArrowLeft size={16} className="text-neutral-400 group-hover:-translate-x-0.5 transition-transform" />
                  </div>
                </div>
                <ProgressBar value={todayProgressPct} variant="accent" size="sm" />
              </Card>
            </Link>

            <div>
              <ReelsSpotlight compact />
            </div>

            <div>
              <PersonalizedRecommendations mode="compact" />
            </div>

            <div>
              <FeaturedHosts />
            </div>
          </div>

          <div className="space-y-8 min-w-0">
            <Card className="!p-6 sm:!p-7">
              <div className="flex items-center justify-between gap-3 mb-5">
                <div className="flex items-center gap-3">
                  <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-accent-100 text-accent-700 dark:bg-accent-900/30 dark:text-accent-300">
                    <Lightbulb size={18} />
                  </div>
                  <div>
                    <h2 className="text-lg font-extrabold text-neutral-900 dark:text-white">لمسة اليوم</h2>
                    <p className="text-xs text-neutral-500 dark:text-neutral-400 mt-0.5">فكرة صغيرة لأثر يومي</p>
                  </div>
                </div>
                {dailyTip && (
                  <span className="inline-flex items-center rounded-full bg-neutral-100 dark:bg-neutral-800 px-2.5 py-1 text-[11px] font-bold text-neutral-500 dark:text-neutral-300">
                    {(tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).label}
                  </span>
                )}
              </div>

              {tipLoading ? (
                <div className="space-y-3 py-1">
                  <div className="h-4 w-4/5 rounded bg-neutral-100 dark:bg-neutral-800 animate-pulse" />
                  <div className="h-4 w-full rounded bg-neutral-100 dark:bg-neutral-800 animate-pulse" />
                  <div className="h-4 w-2/3 rounded bg-neutral-100 dark:bg-neutral-800 animate-pulse" />
                </div>
              ) : dailyTip ? (
                <div className="rounded-2xl bg-neutral-50 dark:bg-neutral-800/50 border border-neutral-100 dark:border-neutral-800 p-5">
                  <div className="flex items-start gap-3">
                    <div className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl ${(tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).color}`}>
                      {(() => { const Icon = (tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).icon; return <Icon size={18} />; })()}
                    </div>
                    <div className="min-w-0">
                      <p className="text-[15px] font-semibold leading-8 text-neutral-800 dark:text-neutral-100">
                        {dailyTip.text_ar}
                      </p>
                      {dailyTip.author_or_source && (
                        <p className="mt-3 text-xs font-medium text-neutral-500 dark:text-neutral-400">
                          — {dailyTip.author_or_source}
                        </p>
                      )}
                    </div>
                  </div>
                </div>
              ) : (
                <p className="text-sm text-neutral-500 dark:text-neutral-400">ستظهر هنا نصيحة أو اقتباس مناسب ليومك.</p>
              )}
            </Card>

            <Card className="!p-6 sm:!p-7 hidden xl:block">
              <div className="flex items-center gap-4 mb-5">
                <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-gradient-to-br from-primary-500 to-primary-700 text-white font-extrabold text-lg shadow-sm">
                  {level}
                </div>
                <div className="min-w-0 flex-1">
                  <p className="text-base font-extrabold text-neutral-900 dark:text-white">المستوى {level}</p>
                  <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5">
                    {xpProgress.needed - xpProgress.current} نقطة للمستوى التالي
                  </p>
                </div>
                <span className="text-sm font-extrabold text-accent-600 dark:text-accent-400">
                  {stats.xp.toLocaleString('ar-EG')} XP
                </span>
              </div>
              <ProgressBar value={xpProgress.percent} showLabel variant="accent" size="md" />
              <div className="mt-5 grid grid-cols-2 gap-3">
                {statItems.map((stat) => (
                  <div key={stat.label} className="rounded-2xl bg-neutral-50 dark:bg-neutral-800/50 border border-neutral-100 dark:border-neutral-800 p-4">
                    <div className="flex flex-col items-start gap-2 sm:flex-row sm:items-center sm:gap-3">
                      <div className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${stat.tint}`}>
                        <stat.icon size={16} />
                      </div>
                      <div className="min-w-0 w-full">
                        <p className="text-lg font-extrabold text-neutral-900 dark:text-white leading-none break-words">{stat.value}</p>
                        <p className="mt-1.5 text-[11px] text-neutral-500 dark:text-neutral-400 truncate">{stat.label}</p>
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </Card>

            <LeaderboardPreviewCard className="!mb-0" />
            <DailyWheel className="!mb-0" />
          </div>
        </div>

        <section className="pt-2">
          <div className="mb-5">
            <p className="text-xs font-bold text-primary-700 dark:text-primary-300 mb-1.5 tracking-wide">استكشف المزيد</p>
            <h2 className="text-2xl font-extrabold text-neutral-900 dark:text-white">أقسام تساعدك على الاستمرار</h2>
          </div>

          <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-5">
            {[
              { to: '/learning-paths', icon: Route, title: 'مسارات التعلّم', desc: 'خطة منظمة خطوة بخطوة', color: 'bg-accent-100 text-accent-700 dark:bg-accent-900/30 dark:text-accent-300' },
              { to: '/journal', icon: BookHeart, title: 'مذكراتي', desc: 'دوّن أفكارك وتأملك', color: 'bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300' },
              { to: '/progress', icon: TrendingUp, title: 'تقدّمك', desc: 'شاهد أثر التزامك', color: 'bg-success-100 text-success-700 dark:bg-success-900/30 dark:text-success-300' },
              { to: '/life-wheel', icon: CircleDot, title: 'عجلة الحياة', desc: 'قيّم توازن مجالات حياتك', color: 'bg-warning-100 text-warning-700 dark:bg-warning-900/30 dark:text-warning-300' },
            ].map((item) => (
              <Link key={item.to} to={item.to} className="block group">
                <Card hover className="h-full !p-4 sm:!p-5 lg:!p-6">
                  <div className={`mb-3 flex h-11 w-11 items-center justify-center rounded-2xl ${item.color} transition-transform group-hover:scale-105`}>
                    <item.icon size={20} />
                  </div>
                  <p className="text-sm sm:text-base font-extrabold text-neutral-900 dark:text-white">{item.title}</p>
                  <p className="mt-1 text-xs sm:text-sm text-neutral-500 dark:text-neutral-400 leading-6">{item.desc}</p>
                </Card>
              </Link>
            ))}
          </div>
        </section>
      </div>
    </Layout>
  );
}
