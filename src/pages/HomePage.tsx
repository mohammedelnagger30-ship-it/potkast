import { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { Layout } from '@/components/layout';
import { Card, Badge, ProgressBar } from '@/components/ui';
import { Sparkles, Mic, Target, TrendingUp, ArrowLeft, Zap, CheckCircle2, Flame, Lightbulb, Quote, ScrollText, Brain, RefreshCw, AlertCircle, Loader2, Clock } from 'lucide-react';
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
import { Route, BookHeart, CircleDot, Trophy } from 'lucide-react';

const tipTypeMeta: Record<string, { icon: typeof Lightbulb; label: string; color: string }> = {
  advice: { icon: Lightbulb, label: 'نصيحة', color: 'text-accent-500 bg-accent-100 dark:bg-accent-900/30' },
  quote: { icon: Quote, label: 'اقتباس', color: 'text-primary-600 bg-primary-100 dark:bg-primary-900/30' },
  verse: { icon: ScrollText, label: 'آية', color: 'text-success-600 bg-success-100 dark:bg-success-900/30' },
  hadith: { icon: ScrollText, label: 'حديث', color: 'text-primary-600 bg-primary-100 dark:bg-primary-900/30' },
  fact: { icon: Brain, label: 'معلومة', color: 'text-orange-500 bg-orange-100 dark:bg-orange-900/30' },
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
    { icon: Flame, label: 'أيام متتالية', value: stats.streak.toString(), tint: 'bg-orange-100 text-orange-700 dark:bg-orange-900/40 dark:text-orange-300' },
    { icon: Zap, label: 'نقاط الخبرة', value: stats.xp.toLocaleString('ar-EG'), tint: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-900/40 dark:text-emerald-300' },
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
        <section className="overflow-hidden rounded-[30px] bg-[linear-gradient(135deg,rgb(var(--primary-800)/1)_0%,rgb(var(--primary-700)/1)_45%,rgb(var(--primary-900)/1)_100%)] text-white shadow-[0_20px_70px_-30px_rgba(15,118,110,0.7)]">
          <div className="px-6 py-7 sm:px-8 sm:py-9 lg:px-10 lg:py-10">
            <div className="grid gap-8 xl:grid-cols-[minmax(0,1.25fr)_420px] xl:items-end">
              <div className="min-w-0">
                <div className="flex flex-wrap items-center gap-2.5 mb-5">
                  <span className="inline-flex items-center gap-1.5 rounded-full bg-white/12 px-3.5 py-1.5 text-xs font-bold text-white ring-1 ring-white/15">
                    <Sparkles size={13} className="text-accent-300" />
                    مساحة التطوير اليومية
                  </span>
                  <span className="inline-flex items-center gap-1.5 rounded-full bg-black/10 px-3.5 py-1.5 text-xs font-semibold text-primary-50/90 ring-1 ring-white/10">
                    <Clock size={13} />
                    {new Intl.DateTimeFormat('ar-EG', { weekday: 'long', day: 'numeric', month: 'long' }).format(new Date())}
                  </span>
                </div>

                <p className="text-primary-50/90 text-base font-semibold mb-3">
                  أهلاً بك يا {displayName}
                </p>
                <h1 className="text-[34px] leading-[1.15] sm:text-5xl xl:text-[56px] font-extrabold tracking-tight text-white max-w-4xl">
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
                <p className="mt-5 text-base sm:text-lg text-primary-50/85 max-w-2xl leading-8">
                  خطة واضحة، استماع هادف، ومتابعة حقيقية لتقدمك — كل شيء في مكان واحد وبخطوة تالية واضحة.
                </p>

                <div className="mt-8 flex flex-col sm:flex-row gap-3 sm:items-center">
                  <a
                    href="#smart-daily-plan"
                    className="inline-flex items-center justify-center gap-2 rounded-2xl bg-accent-500 hover:bg-accent-400 px-7 py-3.5 text-base font-extrabold text-white shadow-lg shadow-black/10 transition-all active:scale-[0.98]"
                  >
                    ابدأ خطة اليوم
                    <ArrowLeft size={18} />
                  </a>
                  <div className="flex gap-3">
                    <Link to="/missions" className="flex-1 sm:flex-none">
                      <span className="inline-flex w-full items-center justify-center gap-2 rounded-2xl bg-white/10 hover:bg-white/15 px-5 py-3.5 text-sm font-bold text-white ring-1 ring-white/15 transition-all">
                        <Target size={16} />
                        المهام
                      </span>
                    </Link>
                    <Link to="/podcasts" className="flex-1 sm:flex-none">
                      <span className="inline-flex w-full items-center justify-center gap-2 rounded-2xl bg-white/10 hover:bg-white/15 px-5 py-3.5 text-sm font-bold text-white ring-1 ring-white/15 transition-all">
                        <Mic size={16} />
                        البودكاست
                      </span>
                    </Link>
                  </div>
                </div>
              </div>

              {/* Summary panel */}
              <div className="rounded-[28px] bg-white/10 ring-1 ring-white/15 backdrop-blur-sm p-6 sm:p-7">
                <div className="flex items-start justify-between gap-4">
                  <div className="flex items-center gap-4 min-w-0">
                    <div className="flex h-14 w-14 items-center justify-center rounded-2xl bg-white text-primary-700 font-extrabold text-2xl shadow-sm shrink-0">
                      {level}
                    </div>
                    <div className="min-w-0">
                      <p className="text-sm font-semibold text-primary-50/80">مستواك الحالي</p>
                      <p className="text-2xl font-extrabold text-white">المستوى {level}</p>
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

                <div className="mt-6 grid grid-cols-3 gap-3">
                  <div className="rounded-2xl bg-[#0b5f59]/55 px-3 py-4 text-center ring-1 ring-white/10">
                    <p className="text-2xl font-extrabold text-white leading-none">{todayCompleted}/{todayMissions.length || 0}</p>
                    <p className="mt-2 text-xs font-semibold text-primary-50/75">مهام اليوم</p>
                  </div>
                  <div className="rounded-2xl bg-[#0b5f59]/55 px-3 py-4 text-center ring-1 ring-white/10">
                    <p className="text-2xl font-extrabold text-white leading-none">{stats.streak}</p>
                    <p className="mt-2 text-xs font-semibold text-primary-50/75">يوم متتالي</p>
                  </div>
                  <div className="rounded-2xl bg-[#0b5f59]/55 px-3 py-4 text-center ring-1 ring-white/10">
                    <p className="text-2xl font-extrabold text-white leading-none">{progress.completedEpisodes}</p>
                    <p className="mt-2 text-xs font-semibold text-primary-50/75">حلقة مكتملة</p>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Stats */}
        <section>
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-5">
            {statItems.map((stat) => (
              <Card key={stat.label} className="!p-5 sm:!p-6">
                <div className="flex items-center gap-4">
                  <div className={`flex h-12 w-12 items-center justify-center rounded-2xl ${stat.tint}`}>
                    <stat.icon size={20} />
                  </div>
                  <div className="min-w-0">
                    <p className="text-3xl font-extrabold text-neutral-900 dark:text-white leading-none">{stat.value}</p>
                    <p className="mt-2 text-sm font-medium text-neutral-500 dark:text-neutral-400">{stat.label}</p>
                  </div>
                </div>
              </Card>
            ))}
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

            <Card className="!p-6 sm:!p-7">
              <div className="flex items-start justify-between gap-4 mb-5">
                <div className="min-w-0">
                  <div className="flex items-center gap-3 mb-2">
                    <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
                      <Target size={18} />
                    </div>
                    <div>
                      <h2 className="text-xl font-extrabold text-neutral-900 dark:text-white">مهام اليوم</h2>
                      <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5">
                        {nextMission ? 'خطوة صغيرة الآن تصنع فرقاً كبيراً.' : 'أكملت كل مهام اليوم — عمل رائع.'}
                      </p>
                    </div>
                  </div>
                </div>
                <Badge variant="accent">{todayCompleted}/{todayMissions.length}</Badge>
              </div>

              <div className="mb-5">
                <ProgressBar value={todayProgressPct} variant="accent" size="sm" />
              </div>

              {todayMissions.length > 0 ? (
                <div className="space-y-3">
                  {todayMissions.slice(0, 3).map((um) => (
                    <Link key={um.id} to="/missions" className="block">
                      <div className={`group flex items-center gap-4 rounded-2xl border px-4 py-4 transition-all ${
                        um.status === 'completed'
                          ? 'border-success-100 bg-success-50/50 dark:border-success-900/30 dark:bg-success-900/10'
                          : 'border-neutral-200/80 bg-white hover:border-primary-200 hover:bg-primary-50/30 dark:border-neutral-800 dark:bg-neutral-900/40 dark:hover:border-primary-800/50'
                      }`}>
                        <div className={`flex h-11 w-11 flex-shrink-0 items-center justify-center rounded-xl ${
                          um.status === 'completed'
                            ? 'bg-success-500 text-white'
                            : 'bg-primary-50 text-primary-600 ring-1 ring-primary-100 dark:bg-primary-900/20 dark:text-primary-400 dark:ring-primary-900/40'
                        }`}>
                          {um.status === 'completed' ? <CheckCircle2 size={18} /> : <Target size={18} />}
                        </div>
                        <div className="min-w-0 flex-1">
                          <p className={`truncate text-sm sm:text-base font-bold ${
                            um.status === 'completed'
                              ? 'text-neutral-500 line-through dark:text-neutral-400'
                              : 'text-neutral-900 dark:text-neutral-100'
                          }`}>
                            {um.mission?.title}
                          </p>
                          <div className="mt-1.5 flex items-center gap-2 text-xs">
                            <span className="inline-flex items-center gap-1 font-semibold text-accent-600 dark:text-accent-400">
                              <Zap size={11} />
                              {um.mission?.xp_reward} XP
                            </span>
                            {um.mission?.duration_minutes ? (
                              <span className="text-neutral-400">• {um.mission.duration_minutes} د</span>
                            ) : null}
                          </div>
                        </div>
                        <div className={`hidden sm:flex items-center justify-center rounded-lg px-3 py-2 text-xs font-bold ${um.status === 'completed' ? 'bg-success-100 text-success-700 dark:bg-success-900/30 dark:text-success-300' : 'bg-neutral-100 text-neutral-600 dark:bg-neutral-800 dark:text-neutral-300 group-hover:bg-primary-100 group-hover:text-primary-700 dark:group-hover:bg-primary-900/30 dark:group-hover:text-primary-300'}`}>
                          {um.status === 'completed' ? 'مكتملة' : 'ابدأ'}
                        </div>
                        <ArrowLeft size={16} className={`shrink-0 transition-transform group-hover:-translate-x-0.5 sm:hidden ${um.status === 'completed' ? 'text-neutral-300 dark:text-neutral-600' : 'text-neutral-400'}`} />
                      </div>
                    </Link>
                  ))}
                  {todayMissions.length > 3 && (
                    <Link to="/missions" className="inline-flex items-center gap-1.5 pt-2 text-sm font-bold text-primary-700 hover:text-primary-800 dark:text-primary-300">
                      عرض كل مهام اليوم
                      <ArrowLeft size={15} />
                    </Link>
                  )}
                </div>
              ) : (
                <Link to="/missions" className="block">
                  <div className="flex items-center gap-4 rounded-2xl border border-dashed border-primary-200 bg-primary-50/60 p-5 transition-all hover:bg-primary-50 dark:border-primary-800/50 dark:bg-primary-900/10">
                    <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-600 text-white">
                      <Target size={18} />
                    </div>
                    <div className="min-w-0 flex-1">
                      <p className="text-sm font-bold text-primary-800 dark:text-primary-200">ابدأ أول مهمة لك اليوم</p>
                      <p className="text-xs text-primary-700/70 dark:text-primary-300/70 mt-1">مهام صغيرة بوضوح كبير ونقاط XP.</p>
                    </div>
                    <ArrowLeft size={16} className="text-primary-500" />
                  </div>
                </Link>
              )}
            </Card>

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
                    <div className="flex items-center gap-3">
                      <div className={`flex h-9 w-9 items-center justify-center rounded-xl ${stat.tint}`}>
                        <stat.icon size={16} />
                      </div>
                      <div className="min-w-0">
                        <p className="text-lg font-extrabold text-neutral-900 dark:text-white leading-none">{stat.value}</p>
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

          <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-5">
            {[
              { to: '/podcasts', icon: Mic, title: 'البودكاست', desc: 'استمع لحلقات ملهمة', color: 'bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300' },
              { to: '/learning-paths', icon: Route, title: 'مسارات التعلّم', desc: 'خطة منظمة خطوة بخطوة', color: 'bg-sky-100 text-sky-700 dark:bg-sky-900/30 dark:text-sky-300' },
              { to: '/journal', icon: BookHeart, title: 'مذكراتي', desc: 'دوّن أفكارك وتأملك', color: 'bg-pink-100 text-pink-700 dark:bg-pink-900/30 dark:text-pink-300' },
              { to: '/progress', icon: TrendingUp, title: 'تقدّمك', desc: 'شاهد أثر التزامك', color: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-900/30 dark:text-emerald-300' },
            ].map((item) => (
              <Link key={item.to} to={item.to} className="block group">
                <Card hover className="h-full !p-6">
                  <div className={`mb-4 flex h-12 w-12 items-center justify-center rounded-2xl ${item.color} transition-transform group-hover:scale-105`}>
                    <item.icon size={22} />
                  </div>
                  <p className="text-base font-extrabold text-neutral-900 dark:text-white">{item.title}</p>
                  <p className="mt-2 text-sm text-neutral-500 dark:text-neutral-400 leading-7">{item.desc}</p>
                </Card>
              </Link>
            ))}
          </div>

          <div className="mt-4 grid grid-cols-2 md:grid-cols-4 gap-3 sm:gap-4">
            {[
              { to: '/life-wheel', icon: CircleDot, label: 'عجلة الحياة', color: 'text-accent-600 bg-accent-100 dark:bg-accent-900/30' },
              { to: '/leaderboard', icon: Trophy, label: 'المتصدرون', color: 'text-yellow-600 bg-yellow-100 dark:bg-yellow-900/30' },
              { to: '/missions', icon: Target, label: 'كل المهام', color: 'text-primary-600 bg-primary-100 dark:bg-primary-900/30' },
              { to: '/podcasts', icon: Mic, label: 'اكتشف الحلقات', color: 'text-emerald-600 bg-emerald-100 dark:bg-emerald-900/30' },
            ].map((item) => (
              <Link key={item.label + item.to} to={item.to} className="group">
                <div className="flex items-center gap-3 rounded-2xl border border-neutral-200/80 bg-white px-4 py-4 transition-all hover:border-primary-200 hover:bg-primary-50/30 dark:border-neutral-800 dark:bg-neutral-900 dark:hover:border-primary-800/50">
                  <div className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl ${item.color}`}>
                    <item.icon size={18} />
                  </div>
                  <span className="text-sm font-bold text-neutral-700 dark:text-neutral-200 truncate">{item.label}</span>
                </div>
              </Link>
            ))}
          </div>
        </section>
      </div>
    </Layout>
  );
}
