import { useEffect, useState, useCallback, useRef } from 'react';
import { Layout } from '@/components/layout';
import { Card, CardHeader, Badge, Percent, ProgressBar } from '@/components/ui';
import {
  Activity, Award, Calendar, Zap, Flame, Mic, Target,
  BookOpen, Footprints, CheckCircle, Sparkles, Trophy, Clock, Headphones,
  AlertCircle, RefreshCw, Clapperboard, ArrowLeft,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { supabase } from '@/lib/supabase';
import {
  getLevelInfo, xpProgressInLevel, getUnlockedAchievements,
  formatListeningTime, type Achievement,
} from '@/lib/gamification';
import { CategoryRadarChart, WeeklyBarChart, CalendarHeatmap } from '@/components/Charts';
import { WeeklyGoalsCard } from '@/components/WeeklyGoalsCard';
import { WeeklyProgressReport } from '@/components/WeeklyProgressReport';
import { LISTENING_CREDITED_EVENT, VIDEO_CREDITED_EVENT } from '@/lib/progress';
import { fetchMyVideoWatch } from '@/lib/videoStats';
import { localDateKey, localDateKeyFromIso } from '@/lib/appDate';
import { formatCount } from '@/lib/formatNumber';
import { pluralArabic } from '@/lib/arabicPlural';

const iconMap: Record<string, typeof Award> = {
  footprints: Footprints,
  flame: Flame,
  'book-open': BookOpen,
  'check-circle': CheckCircle,
  sparkles: Sparkles,
  award: Award,
  trophy: Trophy,
  mic: Mic,
};

interface CategoryProgressData {
  label: string;
  value: number;
  missionsCompleted: number;
  minutesListened: number;
  xp: number;
}

interface WeeklyActivity {
  day: string;
  missions: number;
  xp: number;
  listening: number;
}

interface HeatmapDay {
  date: string;
  count: number;
  level: number;
}

interface UserActivityEvent {
  type: string;
  label: string;
  item: string;
  amount: number;
  at: string;
}

interface HistoryItem {
  episode_id: string;
  progress_seconds: number;
  completed: boolean;
  updated_at: string;
  episode?: {
    id: string;
    title: string;
    duration_seconds: number;
    podcast?: {
      id: string;
      title: string;
      category_id: string | null;
      host?: { id: string; name_ar: string; slug: string } | null;
      category?: { id: string; name_ar: string; color: string; icon: string } | null;
    } | null;
  } | null;
}

interface CompletedMission {
  id: string;
  completed_at: string | null;
  assigned_date: string | null;
  status: string;
  mission?: {
    id: string;
    title: string;
    xp_reward: number;
    category_id: string | null;
    category?: { id: string; name_ar: string; color: string; icon: string } | null;
  } | null;
}

interface ProgressPayload {
  success: boolean;
  today: string;
  timezone: string;
  stats: {
    xp: number;
    totalListeningSeconds: number;
    missionsCompleted: number;
    currentStreak: number;
    longestStreak: number;
    lastActiveDate: string | null;
  };
  history: HistoryItem[];
  completedMissions: CompletedMission[];
  dailyListening: Record<string, number>;
  categoryListeningSeconds: Record<string, number>;
  categories: Array<{ id: string; name_ar: string; icon: string; color: string }>;
  activity: UserActivityEvent[];
}

const dateValue = (key: string) => Date.parse(`${key}T00:00:00Z`);

function streakFromDates(dates: string[], today: string) {
  const unique = [...new Set(dates.filter(Boolean))].sort().reverse();
  let current = 0;
  if (unique.length > 0) {
    const yesterday = localDateKey(dateValue(today) - 86400000, 'UTC');
    if (unique[0] === today || unique[0] === yesterday) {
      current = 1;
      for (let i = 1; i < unique.length; i++) {
        if ((dateValue(unique[i - 1]) - dateValue(unique[i])) / 86400000 === 1) current++;
        else break;
      }
    }
  }

  const ascending = [...unique].sort();
  let longest = 0;
  let running = 0;
  ascending.forEach((day, index) => {
    if (index === 0 || (dateValue(day) - dateValue(ascending[index - 1])) / 86400000 !== 1) running = 1;
    else running++;
    longest = Math.max(longest, running);
  });

  return { current, longest, activeDays: unique.length };
}

export default function ProgressPage() {
  const { user } = useAuth();
  const [loading, setLoading] = useState(true);
  const [dataReady, setDataReady] = useState(false);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [xp, setXp] = useState(0);
  const [missionsCompleted, setMissionsCompleted] = useState(0);
  const [streak, setStreak] = useState(0);
  const [longestStreak, setLongestStreak] = useState(0);
  const [activeDays, setActiveDays] = useState(0);
  const [listenedCount, setListenedCount] = useState(0);
  const [totalListeningSeconds, setTotalListeningSeconds] = useState(0);
  const [categoryProgress, setCategoryProgress] = useState<CategoryProgressData[]>([]);
  const [achievements, setAchievements] = useState<Achievement[]>([]);
  const [weeklyActivity, setWeeklyActivity] = useState<WeeklyActivity[]>([]);
  const [heatmapDays, setHeatmapDays] = useState<HeatmapDay[]>([]);
  const [activity, setActivity] = useState<UserActivityEvent[]>([]);
  const [videoMinutes, setVideoMinutes] = useState(0);
  const [videoWatched, setVideoWatched] = useState(0);
  const todaySecondsRef = useRef(0);

  // Video minutes are a separate server ledger, so they are read on their own
  // and updated live when the player reports a credited batch.
  useEffect(() => {
    if (!user?.id) return undefined;
    let cancelled = false;

    const load = () => {
      void fetchMyVideoWatch(200)
        .then((summary) => {
          if (cancelled) return;
          setVideoMinutes(summary.totalMinutes);
          setVideoWatched(summary.history.length);
        })
        .catch(() => {
          // Cosmetic only; the page must render without it.
        });
    };

    load();
    const onCredited = () => load();
    window.addEventListener(VIDEO_CREDITED_EVENT, onCredited);
    return () => {
      cancelled = true;
      window.removeEventListener(VIDEO_CREDITED_EVENT, onCredited);
    };
  }, [user?.id]);

  const loadProgress = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setLoadError(null);

    try {
      // Every number on this screen comes from one owner-only RPC. A failed
      // read throws here; it is never converted into a zero or cached.
      const { data, error } = await supabase.rpc('get_my_progress', { p_days: 84 });
      if (error) throw new Error(error.message);
      const payload = data as ProgressPayload | null;
      if (!payload || payload.success !== true) {
        throw new Error('تعذّر قراءة بيانات التقدّم من الخادم.');
      }

      const stats = payload.stats || {};
      const currentXp = Math.max(0, Math.floor(stats.xp || 0));
      const history = payload.history || [];
      const completed = payload.completedMissions || [];
      const daily = payload.dailyListening || {};
      const todayKey = payload.today || localDateKey();

      setXp(currentXp);
      setMissionsCompleted(Math.max(0, Math.floor(stats.missionsCompleted ?? completed.length)));
      setTotalListeningSeconds(Math.max(0, Math.floor(stats.totalListeningSeconds || 0)));
      setListenedCount(history.length);
      todaySecondsRef.current = daily[todayKey] || 0;
      setActivity(payload.activity || []);

      const completedDates = completed
        .filter((um) => um.completed_at)
        .map((um) => localDateKeyFromIso(um.completed_at));
      const computed = streakFromDates(completedDates, todayKey);
      setStreak(computed.current);
      setActiveDays(computed.activeDays);
      setLongestStreak(Math.max(computed.longest, Math.max(0, Math.floor(stats.longestStreak || 0))));

      const catMissionMap: Record<string, number> = {};
      const catXpMap: Record<string, number> = {};
      const catListenMap: Record<string, number> = {};
      completed.forEach((um) => {
        const catId = um.mission?.category_id;
        if (catId) {
          catMissionMap[catId] = (catMissionMap[catId] || 0) + 1;
          catXpMap[catId] = (catXpMap[catId] || 0) + (um.mission?.xp_reward || 0);
        }
      });
      // Category minutes come from the credited ledger, not from furthest
      // playback position. Seeking forward must never look like listening.
      const categorySeconds = payload.categoryListeningSeconds || {};
      Object.entries(categorySeconds).forEach(([catId, seconds]) => {
        catListenMap[catId] = Math.max(0, Math.floor(seconds / 60));
      });

      const maxMissions = Math.max(...Object.values(catMissionMap), 1);
      const maxListen = Math.max(...Object.values(catListenMap), 1);
      const catData: CategoryProgressData[] = (payload.categories || []).map((cat) => {
        const missions = catMissionMap[cat.id] || 0;
        const minutes = catListenMap[cat.id] || 0;
        const missionPct = (missions / maxMissions) * 100;
        const listenPct = (minutes / maxListen) * 100;
        return {
          label: cat.name_ar,
          value: Math.round((missionPct + listenPct) / 2),
          missionsCompleted: missions,
          minutesListened: minutes,
          xp: catXpMap[cat.id] || 0,
        };
      }).filter((c) => c.missionsCompleted > 0 || c.minutesListened > 0)
        .sort((a, b) => b.value - a.value);
      setCategoryProgress(catData);

      const dayLabels = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
      const weekData: WeeklyActivity[] = [];
      for (let i = 6; i >= 0; i--) {
        const date = new Date(dateValue(todayKey) - i * 86400000);
        const dateStr = localDateKey(date, 'UTC');
        const dayMissions = completed.filter((um) => localDateKeyFromIso(um.completed_at) === dateStr);
        weekData.push({
          day: dayLabels[date.getUTCDay()],
          missions: dayMissions.length,
          xp: dayMissions.reduce((sum, um) => sum + (um.mission?.xp_reward || 0), 0),
          listening: Math.floor((daily[dateStr] || 0) / 60),
        });
      }
      setWeeklyActivity(weekData);

      const dateCountMap: Record<string, number> = {};
      completedDates.forEach((day) => {
        dateCountMap[day] = (dateCountMap[day] || 0) + 1;
      });
      Object.entries(daily).forEach(([day, seconds]) => {
        if (seconds > 0) dateCountMap[day] = (dateCountMap[day] || 0) + 1;
      });
      const maxCount = Math.max(...Object.values(dateCountMap), 1);
      const heatDays: HeatmapDay[] = [];
      for (let i = 83; i >= 0; i--) {
        const dateStr = localDateKey(dateValue(todayKey) - i * 86400000, 'UTC');
        const count = dateCountMap[dateStr] || 0;
        heatDays.push({ date: dateStr, count, level: count === 0 ? 0 : Math.ceil((count / maxCount) * 4) });
      }
      setHeatmapDays(heatDays);

      setAchievements(getUnlockedAchievements({
        missions: completed.length,
        streak: computed.longest,
        xp: currentXp,
        podcasts: history.length,
      }));

      setDataReady(true);
    } catch (err) {
      // Keep the last successful snapshot. A network/permission failure is not
      // a real zero and must never overwrite data the user already saw.
      setLoadError(err instanceof Error ? err.message : 'تعذّر تحميل التقدّم.');
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    void loadProgress();
  }, [loadProgress]);

  useEffect(() => {
    const onCredit = (event: Event) => {
      const seconds = (event as CustomEvent<{ seconds?: number }>).detail?.seconds || 0;
      if (seconds <= 0) return;
      setTotalListeningSeconds((current) => current + seconds);
      todaySecondsRef.current += seconds;
      setWeeklyActivity((current) => current.map((day, index) =>
        index === current.length - 1
          ? { ...day, listening: Math.floor(todaySecondsRef.current / 60) }
          : day
      ));
    };
    window.addEventListener(LISTENING_CREDITED_EVENT, onCredit);
    return () => window.removeEventListener(LISTENING_CREDITED_EVENT, onCredit);
  }, []);

  const levelInfo = getLevelInfo(xp);
  const xpProgress = xpProgressInLevel(xp);
  const overallPercent = xpProgress.percent;

  const radarData = categoryProgress.map((c) => ({
    category: c.label.length > 10 ? c.label.substring(0, 8) + '…' : c.label,
    value: c.value,
  }));

  if (loading) {
    return (
      <Layout title="تقدّمي">
        <div className="flex items-center justify-center py-20">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
        </div>
      </Layout>
    );
  }

  if (!dataReady) {
    return (
      <Layout title="تقدّمي">
        <Card className="py-10 text-center">
          <AlertCircle className="mx-auto mb-3 text-amber-500" size={32} />
          <h2 className="text-lg font-bold text-neutral-900 dark:text-white mb-2">تعذّر تحميل بيانات التقدّم</h2>
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mb-4">
            {loadError || 'تحقّق من الاتصال وحاول مرة أخرى.'}
          </p>
          <button
            type="button"
            onClick={() => { void loadProgress(); }}
            className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-primary-600 text-white font-bold text-sm"
          >
            <RefreshCw size={15} /> إعادة المحاولة
          </button>
        </Card>
      </Layout>
    );
  }

  return (
    <Layout title="تقدّمي">
      {loadError && (
        <div className="mb-4 flex items-center gap-3 rounded-xl bg-amber-50 dark:bg-amber-900/20 p-3 text-sm text-amber-800 dark:text-amber-200">
          <AlertCircle size={17} className="flex-shrink-0" />
          <span className="flex-1">تعذّ تحديث بعض البيانات: {loadError}. المعروض أدناه آخر قراءة ناجحة.</span>
          <button type="button" onClick={() => { void loadProgress(); }} className="font-bold underline whitespace-nowrap">
            إعادة المحاولة
          </button>
        </div>
      )}

      <div className="mb-6">
        <Card className="flex flex-col items-center gap-4 text-center sm:flex-row sm:gap-6 sm:text-left">
          <div className="relative w-24 h-24 sm:w-32 sm:h-32 flex-shrink-0">
            <svg className="w-full h-full -rotate-90" viewBox="0 0 120 120">
              <circle cx="60" cy="60" r="52" fill="none" strokeWidth="10" className="stroke-neutral-200 dark:stroke-neutral-800" />
              <circle
                cx="60" cy="60" r="52" fill="none" strokeWidth="10"
                stroke={levelInfo.color} strokeLinecap="round"
                className="transition-all duration-700"
                strokeDasharray="327"
                strokeDashoffset={327 - (327 * overallPercent) / 100}
              />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center">
              <span className="text-3xl font-extrabold text-neutral-900 dark:text-white"><Percent value={overallPercent} /></span>
              <span className="text-sm text-neutral-600 dark:text-neutral-300">المستوى <bdi>{formatCount(levelInfo.level)}</bdi></span>
            </div>
          </div>
          <div className="min-w-0">
            <h2 className="text-xl font-extrabold text-neutral-900 dark:text-white mb-1 break-words">
              {levelInfo.title}
            </h2>
            <p className="text-sm text-neutral-600 dark:text-neutral-300">
              <bdi>{formatCount(xpProgress.needed - xpProgress.current)}</bdi> نقطة للمستوى <bdi>{formatCount(levelInfo.level + 1)}</bdi>
            </p>
            <div className="flex gap-2 mt-3 flex-wrap">
              <Badge variant="primary">المستوى <bdi>{formatCount(levelInfo.level)}</bdi></Badge>
              <Badge variant="accent"><bdi>{formatCount(xp)}</bdi> نقطة</Badge>
              {streak > 0 && (
                <span className="flex items-center gap-1 rounded-lg bg-orange-100 px-2.5 py-1 text-sm font-bold text-orange-700 dark:bg-orange-900/30 dark:text-orange-300">
                  <Flame size={13} />
                  {pluralArabic(streak, {
                    zero: 'لا أيام',
                    one: 'يوم واحد',
                    two: 'يومان',
                    few: 'أيام',
                    many: 'يوماً',
                  })}
                </span>
              )}
            </div>
          </div>
        </Card>
      </div>

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {[
          { icon: Zap, label: 'نقاط الخبرة', value: formatCount(xp), color: 'text-accent-600' },
          { icon: Calendar, label: 'أيام نشطة', value: formatCount(activeDays), color: 'text-primary-600' },
          { icon: Target, label: 'مهام مكتملة', value: formatCount(missionsCompleted), color: 'text-success-700' },
          { icon: Flame, label: 'أطول سلسلة', value: formatCount(longestStreak), color: 'text-orange-600' },
        ].map((stat, i) => (
          <Card key={i}>
            <div className={`flex items-center justify-center w-10 h-10 rounded-xl bg-neutral-100 dark:bg-neutral-800 ${stat.color} mb-2`}>
              <stat.icon size={18} />
            </div>
            <p className="text-xl font-extrabold text-neutral-900 dark:text-white">{stat.value}</p>
            <p className="text-sm text-neutral-600 dark:text-neutral-300">{stat.label}</p>
          </Card>
        ))}
      </div>

      <WeeklyGoalsCard />
      <WeeklyProgressReport />

      {radarData.length >= 3 && (
        <Card className="mb-6">
          <CardHeader title="خريطة التطوّر" subtitle="تقدّمك في كل مجال تطويري" />
          <CategoryRadarChart data={radarData} />
        </Card>
      )}

      <Card className="mb-6">
        <CardHeader title="نشاط هذا الأسبوع" subtitle="المهام المكتملة خلال آخر 7 أيام" />
        <WeeklyBarChart data={weeklyActivity} />
      </Card>

      {categoryProgress.length > 0 && (
        <Card className="mb-6">
          <CardHeader title="التقدّم حسب المجال" subtitle="نسبة إنجازك في كل مجال" />
          <div className="space-y-4">
            {categoryProgress.map((cat, i) => (
              <div key={i}>
                <div className="flex justify-between mb-1.5">
                  <span className="text-sm font-medium text-neutral-700 dark:text-neutral-300">{cat.label}</span>
                  <div className="flex items-center gap-3">
                    <span className="text-sm text-neutral-600 dark:text-neutral-300">{pluralArabic(cat.missionsCompleted, {
                      zero: 'لا مهام',
                      one: 'مهمة',
                      two: 'مهمتان',
                      few: 'مهام',
                      many: 'مهمة',
                    })}</span>
                    <span className="text-sm font-bold text-neutral-900 dark:text-white"><Percent value={cat.value} /></span>
                  </div>
                </div>
                <ProgressBar
                  value={cat.value}
                  variant={i % 3 === 0 ? 'primary' : i % 3 === 1 ? 'accent' : 'success'}
                  size="sm"
                />
              </div>
            ))}
          </div>
        </Card>
      )}

      <Card className="mb-6">
        <CardHeader title="نشاط الاستماع" subtitle="إحصائيات البودكاست" />
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div className="flex items-center gap-3 min-w-0">
            <div className="flex items-center justify-center w-12 h-12 sm:w-14 sm:h-14 rounded-2xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400">
              <Headphones size={26} />
            </div>
            <div className="min-w-0">
              <p className="text-xl sm:text-2xl font-extrabold text-neutral-900 dark:text-white">{listenedCount}</p>
              <p className="text-sm text-neutral-500 dark:text-neutral-400">حلقة استمعت لها</p>
            </div>
          </div>
          <div className="flex items-center gap-3 min-w-0">
            <div className="flex items-center justify-center w-12 h-12 sm:w-14 sm:h-14 rounded-2xl bg-accent-100 dark:bg-accent-900/30 text-accent-600 dark:text-accent-400">
              <Clock size={26} />
            </div>
            <div className="min-w-0">
              <p className="text-xl sm:text-2xl font-extrabold text-neutral-900 dark:text-white break-words">{formatListeningTime(totalListeningSeconds)}</p>
              <p className="text-sm text-neutral-500 dark:text-neutral-400">وقت الاستماع</p>
            </div>
          </div>
        </div>
      </Card>

      <Card className="mb-6">
        <CardHeader title="نشاط الفيديو" subtitle="ريلز صدى — يُحتسب على الخادم" />
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div className="flex items-center gap-3 min-w-0">
            <div className="flex items-center justify-center w-12 h-12 sm:w-14 sm:h-14 rounded-2xl bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400">
              <Clapperboard size={26} />
            </div>
            <div className="min-w-0">
              <p className="text-xl sm:text-2xl font-extrabold text-neutral-900 dark:text-white break-words">
                {pluralArabic(videoMinutes, {
                  zero: 'دقيقة',
                  one: 'دقيقة',
                  two: 'دقيقتان',
                  few: 'دقائق',
                  many: 'دقيقة',
                })}
              </p>
              <p className="text-sm text-neutral-500 dark:text-neutral-400">دقائق فيديو مُحتسبة</p>
            </div>
          </div>
          <div className="flex items-center gap-3 min-w-0">
            <div className="flex items-center justify-center w-12 h-12 sm:w-14 sm:h-14 rounded-2xl bg-accent-100 dark:bg-accent-900/30 text-accent-600 dark:text-accent-400">
              <Zap size={26} />
            </div>
            <div className="min-w-0">
              <p className="text-xl sm:text-2xl font-extrabold text-neutral-900 dark:text-white">
                {pluralArabic(videoWatched, {
                  zero: 'فيديو',
                  one: 'فيديو واحد',
                  two: 'فيديوهان',
                  few: 'فيديوهات',
                  many: 'فيديواً',
                })}
              </p>
              <p className="text-sm text-neutral-500 dark:text-neutral-400">فيديوهات بدأت مشاهدتها</p>
            </div>
          </div>
        </div>
        <Link
          to="/reels"
          className="mt-4 inline-flex items-center gap-1.5 text-sm font-bold text-primary-600 hover:text-primary-700 dark:text-primary-400 dark:hover:text-primary-300"
        >
          افتح ريلز صدى واجمع المزيد
          <ArrowLeft size={15} />
        </Link>
      </Card>

      <Card className="mb-6">
        <CardHeader title="خريطة النشاط" subtitle="آخر 12 أسبوع" />
        <CalendarHeatmap days={heatmapDays} />
      </Card>

      <Card className="mb-6">
        <CardHeader title="سجل نشاطك" subtitle="آخر 20 حدثاً — استماع ومهام ومفضلة ويوميات وأكثر" />
        {activity.length === 0 ? (
          <p className="text-sm text-neutral-500 dark:text-neutral-400 py-4 text-center">لا توجد نشاطات بعد.</p>
        ) : (
          <div className="space-y-2">
            {activity.map((event, index) => (
              <div key={`${event.at}-${index}`} className="flex items-center gap-3 rounded-lg bg-neutral-50 dark:bg-neutral-800/40 p-2.5">
                <div className="w-8 h-8 rounded-lg bg-primary-100 dark:bg-primary-900/40 text-primary-600 dark:text-primary-400 flex items-center justify-center flex-shrink-0">
                  <Activity size={16} />
                </div>
                <div className="min-w-0 flex-1">
                  <p className="text-xs font-bold text-neutral-800 dark:text-neutral-200 truncate">
                    {event.label}
                    {event.type === 'listen' && event.amount > 0 && (
                      <span className="font-normal text-neutral-500 dark:text-neutral-400"> · {formatListeningTime(event.amount)}</span>
                    )}
                  </p>
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400 truncate">{event.item}</p>
                </div>
                <span className="hidden text-[10px] text-neutral-500 dark:text-neutral-400 sm:inline">
                  {new Date(event.at).toLocaleDateString('ar-EG')}
                </span>
              </div>
            ))}
          </div>
        )}
      </Card>

      <Card>
        <CardHeader title="الإنجازات" subtitle={`${achievements.filter(a => a.unlocked).length} من ${achievements.length} وسام`} />
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
          {achievements.map((ach) => {
            const Icon = iconMap[ach.icon] || Award;
            return (
              <div
                key={ach.id}
                className={`flex flex-col items-center gap-2 p-3 rounded-xl transition-all ${
                  ach.unlocked
                    ? 'bg-gradient-to-br from-accent-50 to-accent-100 dark:from-accent-900/20 dark:to-accent-900/10'
                    : 'bg-neutral-50 dark:bg-neutral-800/30 opacity-50'
                }`}
              >
                <div className={`w-12 h-12 rounded-full flex items-center justify-center ${
                  ach.unlocked
                    ? 'bg-gradient-to-br from-accent-400 to-accent-600 text-white'
                    : 'bg-neutral-200 dark:bg-neutral-700 text-neutral-500 dark:text-neutral-400'
                }`}>
                  <Icon size={22} />
                </div>
                <span className={`text-xs font-semibold text-center ${
                  ach.unlocked ? 'text-neutral-700 dark:text-neutral-300' : 'text-neutral-500 dark:text-neutral-400'
                }`}>
                  {ach.label}
                </span>
              </div>
            );
          })}
        </div>
      </Card>
    </Layout>
  );
}
