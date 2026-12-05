import { useEffect, useState, useCallback, useMemo, useRef } from 'react';
import { Layout } from '@/components/layout';
import { Card, CardHeader, Badge, ProgressBar } from '@/components/ui';
import { Sparkles, Mic, Target, TrendingUp, ArrowLeft, Zap, CheckCircle2, Flame, Lightbulb, Quote, ScrollText, Brain, RefreshCw, AlertCircle, Loader2 } from 'lucide-react';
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
    const todayData = todayRes.data || [];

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
      <Layout title="الرئيسية">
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
              : 'بنقرأ بياناتك من حسابك الآن.'}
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
      </Layout>
    );
  }

  return (
    <Layout title="الرئيسية">
      {loadError && (
        <div className="mb-4 flex items-center gap-3 rounded-xl bg-amber-50 dark:bg-amber-900/20 p-3 text-sm text-amber-800 dark:text-amber-200">
          <AlertCircle size={17} className="flex-shrink-0" />
          <span className="flex-1">تعذّ تحديث البيانات: {loadError}. المعروض أدناه آخر قراءة ناجحة.</span>
          <button type="button" onClick={() => { void loadHomeData(); }} className="font-bold underline whitespace-nowrap">
            إعادة المحاولة
          </button>
        </div>
      )}

      <PushCoveragePrompt />

      {/* Hero banner */}
      <div className="relative overflow-hidden rounded-3xl bg-gradient-to-br from-primary-600 to-primary-800 p-8 lg:p-10 mb-6 animate-fade-in-up">
        <div className="absolute -top-8 -left-8 w-40 h-40 bg-accent-500/20 rounded-full blur-3xl" />
        <div className="absolute -bottom-12 -right-4 w-52 h-52 bg-primary-400/20 rounded-full blur-3xl" />
        <div className="relative">
          <Badge variant="accent" size="sm" className="mb-3">
            <Sparkles size={14} className="ml-1" />
            أهلاً بك يا {displayName}
          </Badge>
          <h2 className="text-2xl lg:text-3xl font-extrabold text-white mb-2 leading-tight">
            {stats.missionsCompleted === 0
              ? 'رحلتك نحو نسخة أفضل منك تبدأ هنا'
              : `أكملت ${pluralArabic(stats.missionsCompleted, {
                  zero: 'مهام',
                  one: 'مهمة',
                  two: 'مهمتين',
                  few: 'مهام',
                  many: 'مهمة',
                })} — واصل التقدّم!`}
          </h2>
          <p className="text-primary-100 text-base lg:text-lg mb-5 max-w-lg">
            بودكاست ملهم، مهام عملية، وتتبّع لتقدّمك — كل ما تحتاجه لتطوير ذاتك في مكان واحد.
          </p>
          <div className="flex gap-3 flex-wrap">
            <Link to="/missions">
              <span className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-accent-500 hover:bg-accent-600 text-white font-bold text-sm transition-all active:scale-95">
                ابدأ الآن
                <ArrowLeft size={18} />
              </span>
            </Link>
            <Link to="/podcasts">
              <span className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-white/15 text-white hover:bg-white/25 font-bold text-sm transition-all active:scale-95">
                تصفّح البودكاست
              </span>
            </Link>
          </div>
        </div>
      </div>

      {/* Daily Tip */}
      <Card className="mb-6 animate-fade-in-up overflow-hidden relative">
        {tipLoading ? (
          <div className="flex items-center gap-3 py-2">
            <div className="w-10 h-10 rounded-xl bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center">
              <RefreshCw size={18} className="text-neutral-400 animate-spin" />
            </div>
            <div className="flex-1">
              <div className="h-4 w-24 bg-neutral-200 dark:bg-neutral-700 rounded animate-pulse mb-2" />
              <div className="h-3 w-full bg-neutral-100 dark:bg-neutral-800 rounded animate-pulse" />
            </div>
          </div>
        ) : dailyTip ? (
          <div className="flex items-start gap-4">
            <div className={`flex-shrink-0 w-11 h-11 rounded-2xl flex items-center justify-center ${(tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).color}`}>
              {(() => { const Icon = (tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).icon; return <Icon size={20} />; })()}
            </div>
            <div className="flex-1 min-w-0">
              <div className="flex items-center gap-2 mb-2">
                <span className="text-xs font-bold text-neutral-400">
                  {(tipTypeMeta[dailyTip.type] || tipTypeMeta.advice).label}
                </span>
                <span className="text-xs text-neutral-300">•</span>
                <span className="text-xs font-semibold text-primary-600 dark:text-primary-400">نصيحة اليوم</span>
              </div>
              <p className="text-base font-semibold text-neutral-900 dark:text-neutral-100 leading-relaxed mb-2">
                {dailyTip.text_ar}
              </p>
              {dailyTip.author_or_source && (
                <p className="text-xs text-neutral-500 dark:text-neutral-400">
                  — {dailyTip.author_or_source}
                </p>
              )}
            </div>
          </div>
        ) : null}
      </Card>

      {/* Quick stats */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {[
          { icon: Mic, label: 'حلقات أكملت استماعها', value: progress.completedEpisodes.toString(), color: 'text-primary-600' },
          { icon: Target, label: 'مهام مكتملة', value: stats.missionsCompleted.toString(), color: 'text-accent-500' },
          { icon: Flame, label: 'أيام متتالية', value: stats.streak.toString(), color: 'text-success-500' },
          { icon: Zap, label: 'نقاط الخبرة', value: stats.xp.toLocaleString('ar-EG'), color: 'text-primary-600' },
        ].map((stat, i) => (
          <Card key={i} className="animate-fade-in-up">
            <div className="flex items-center gap-3">
              <div className={`flex items-center justify-center w-11 h-11 rounded-xl bg-neutral-100 dark:bg-neutral-800 ${stat.color}`}>
                <stat.icon size={20} />
              </div>
              <div>
                <p className="text-2xl font-extrabold text-neutral-900 dark:text-white">{stat.value}</p>
                <p className="text-xs text-neutral-500 dark:text-neutral-400">{stat.label}</p>
              </div>
            </div>
          </Card>
        ))}
      </div>

      {/* Level progress */}
      <Card className="mb-6 animate-fade-in-up">
        <div className="flex items-center justify-between mb-3">
          <div className="flex items-center gap-3">
            <div className="w-12 h-12 rounded-2xl bg-gradient-to-br from-primary-500 to-primary-700 flex items-center justify-center text-white font-extrabold text-lg">
              {level}
            </div>
            <div>
              <h2 className="font-bold text-neutral-900 dark:text-white">المستوى {level}</h2>
              <p className="text-xs text-neutral-500 dark:text-neutral-400">
                {xpProgress.needed - xpProgress.current} نقطة للمستوى التالي
              </p>
            </div>
          </div>
          <span className="text-sm font-bold text-accent-600 dark:text-accent-400">
            {stats.xp.toLocaleString('ar-EG')} نقطة
          </span>
        </div>
        <ProgressBar value={xpProgress.percent} showLabel variant="accent" size="md" />
      </Card>

      {/* Leaderboard — a real, always-visible competition feed */}
      <LeaderboardPreviewCard />

      {/* Today's missions */}
      {todayMissions.length > 0 ? (
        <Card className="mb-6 animate-fade-in-up">
          <CardHeader
            title="مهام اليوم"
            subtitle={nextMission ? 'ابدأ بها الآن واكسب نقاط الخبرة' : 'أكملت كل مهام اليوم! أحسنت'}
            action={<Badge variant="accent">{todayCompleted}/{todayMissions.length}</Badge>}
          />
          <div className="mb-3">
            <ProgressBar value={todayProgressPct} variant="accent" size="sm" />
          </div>
          <div className="space-y-2">
            {todayMissions.slice(0, 3).map((um) => (
              <Link key={um.id} to="/missions">
                <div className={`flex items-center gap-3 p-3 rounded-xl transition-all hover:bg-neutral-50 dark:hover:bg-neutral-800/50 ${
                  um.status === 'completed' ? 'opacity-60' : ''
                }`}>
                  <div className={`flex-shrink-0 w-9 h-9 rounded-xl flex items-center justify-center ${
                    um.status === 'completed'
                      ? 'bg-success-500 text-white'
                      : 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400'
                  }`}>
                    {um.status === 'completed' ? <CheckCircle2 size={18} /> : <Target size={18} />}
                  </div>
                  <div className="flex-1 min-w-0">
                    <p className={`font-semibold text-sm text-neutral-900 dark:text-neutral-100 truncate ${
                      um.status === 'completed' ? 'line-through' : ''
                    }`}>
                      {um.mission?.title}
                    </p>
                    <div className="flex items-center gap-1.5 mt-0.5">
                      <span className="flex items-center gap-0.5 text-xs text-accent-600 dark:text-accent-400 font-semibold">
                        <Zap size={11} />
                        {um.mission?.xp_reward}
                      </span>
                    </div>
                  </div>
                  {um.status !== 'completed' && (
                    <ArrowLeft size={16} className="text-neutral-400" />
                  )}
                </div>
              </Link>
            ))}
          </div>
        </Card>
      ) : (
        <Card className="mb-6 animate-fade-in-up">
          <CardHeader
            title="مهام اليوم"
            subtitle="ستظهر مهامك اليومية تلقائياً"
          />
          <Link to="/missions">
            <div className="flex items-center gap-3 p-3 rounded-xl bg-primary-50 dark:bg-primary-900/20 hover:bg-primary-100 dark:hover:bg-primary-900/40 transition-all">
              <div className="w-9 h-9 rounded-xl bg-primary-600 text-white flex items-center justify-center">
                <Target size={18} />
              </div>
              <p className="font-semibold text-sm text-primary-700 dark:text-primary-300">
                اذهب لصفحة المهام لبدء رحلتك
              </p>
              <ArrowLeft size={16} className="text-primary-400 mr-auto" />
            </div>
          </Link>
        </Card>
      )}

      {/* Daily Wheel */}
      <DailyWheel />

      {/* Featured Hosts */}
      <FeaturedHosts />

      {/* Quick links */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-4">
        <Card hover>
          <Link to="/podcasts" className="block">
            <div className="flex items-center gap-4">
              <div className="w-12 h-12 rounded-xl bg-primary-100 dark:bg-primary-900/30 flex items-center justify-center text-primary-600 dark:text-primary-400">
                <Mic size={24} />
              </div>
              <div>
                <h2 className="font-bold text-neutral-900 dark:text-neutral-100">استمع للبودكاست</h2>
                <p className="text-sm text-neutral-500 dark:text-neutral-400">حلقات ملهمة في تطوير الذات</p>
              </div>
            </div>
          </Link>
        </Card>
        <Card hover>
          <Link to="/progress" className="block">
            <div className="flex items-center gap-4">
              <div className="w-12 h-12 rounded-xl bg-success-100 dark:bg-success-900/30 flex items-center justify-center text-success-600 dark:text-success-400">
                <TrendingUp size={24} />
              </div>
              <div>
                <h2 className="font-bold text-neutral-900 dark:text-neutral-100">تابع تقدّمك</h2>
                <p className="text-sm text-neutral-500 dark:text-neutral-400">إحصائيات وإنجازات شخصية</p>
              </div>
            </div>
          </Link>
        </Card>
      </div>

      {/* Discover features */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        <Link to="/journal">
          <Card hover className="text-center">
            <div className="w-10 h-10 rounded-xl bg-pink-100 dark:bg-pink-900/30 text-pink-600 flex items-center justify-center mx-auto mb-2">
              <BookHeart size={18} />
            </div>
            <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300">مذكراتي</p>
          </Card>
        </Link>
        <Link to="/life-wheel">
          <Card hover className="text-center">
            <div className="w-10 h-10 rounded-xl bg-accent-100 dark:bg-accent-900/30 text-accent-600 flex items-center justify-center mx-auto mb-2">
              <CircleDot size={18} />
            </div>
            <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300">عجلة الحياة</p>
          </Card>
        </Link>
        <Link to="/learning-paths">
          <Card hover className="text-center">
            <div className="w-10 h-10 rounded-xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 flex items-center justify-center mx-auto mb-2">
              <Route size={18} />
            </div>
            <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300">مسارات التعلّم</p>
          </Card>
        </Link>
        <Link to="/leaderboard">
          <Card hover className="text-center">
            <div className="w-10 h-10 rounded-xl bg-yellow-100 dark:bg-yellow-900/30 text-yellow-600 flex items-center justify-center mx-auto mb-2">
              <Trophy size={18} />
            </div>
            <p className="text-sm font-bold text-neutral-700 dark:text-neutral-300">المتصدّرون</p>
          </Card>
        </Link>
      </div>
    </Layout>
  );
}
