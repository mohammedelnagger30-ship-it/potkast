import { useCallback, useEffect, useState } from 'react';
import { Layout } from '@/components/layout';
import { Badge, Button, Card, ProgressBar } from '@/components/ui';
import {
  AlertCircle,
  Crown,
  Eye,
  EyeOff,
  Flame,
  Info,
  Medal,
  RefreshCw,
  Trophy,
  Users,
  Zap,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { supabase } from '@/lib/supabase';
import { getLevelInfo, xpProgressInLevel } from '@/lib/gamification';
import { formatCount } from '@/lib/formatNumber';
import { pluralArabic } from '@/lib/arabicPlural';
import { Percent } from '@/components/ui';
import {
  loadLeaderboard,
  type LeaderboardEntry,
  type LeaderboardPayload,
  type LeaderboardTimeframe,
} from '@/lib/leaderboard';

const TIMEFRAMES: Array<{ value: LeaderboardTimeframe; label: string; hint: string }> = [
  {
    value: 'alltime',
    label: 'إجمالي النقاط',
    hint: 'الترتيب حسب إجمالي نقاطك داخل التطبيق',
  },
  {
    value: 'weekly',
    label: 'نقاط الأسبوع',
    hint: 'تبدأ دورة النقاط كل سبت عند منتصف الليل بتوقيت القاهرة',
  },
];

function RankBadge({ rank }: { rank: number }) {
  if (rank === 1) return <Crown size={22} className="text-yellow-500" aria-label="المركز الأول" />;
  if (rank === 2) return <Medal size={22} className="text-slate-400" aria-label="المركز الثاني" />;
  if (rank === 3) return <Medal size={22} className="text-orange-600" aria-label="المركز الثالث" />;
  return <span className="text-sm font-extrabold text-neutral-600 dark:text-neutral-400">{rank}</span>;
}

function Avatar({ entry }: { entry: LeaderboardEntry }) {
  if (entry.avatar) {
    return (
      <img
        src={entry.avatar}
        alt=""
        className="w-11 h-11 rounded-full object-cover flex-shrink-0 bg-neutral-100 dark:bg-neutral-800"
      />
    );
  }
  return (
    <div className="w-11 h-11 rounded-full bg-gradient-to-br from-primary-400 to-primary-600 text-white flex items-center justify-center font-extrabold flex-shrink-0">
      {entry.name.charAt(0)}
    </div>
  );
}

function LeaderboardRow({ entry }: { entry: LeaderboardEntry }) {
  const level = getLevelInfo(entry.total_xp);
  return (
    <li
      className={`flex items-center gap-3 rounded-2xl border p-3 transition-colors sm:p-4 ${
        entry.is_me
          ? 'border-primary-300 bg-primary-50/70 dark:border-primary-700 dark:bg-primary-900/20'
          : 'border-neutral-100 bg-white dark:border-neutral-800 dark:bg-neutral-900'
      }`}
    >
      <div className="w-10 h-10 rounded-xl bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center flex-shrink-0">
        <RankBadge rank={entry.rank} />
      </div>
      <Avatar entry={entry} />
      <div className="flex-1 min-w-0">
        <div className="flex flex-wrap items-center gap-2">
          <p
            className={`truncate text-sm font-bold ${
              entry.is_me ? 'text-primary-700 dark:text-primary-300' : 'text-neutral-900 dark:text-white'
            }`}
          >
            {entry.name} {entry.is_me && '(أنت)'}
          </p>
          <Badge variant="neutral" size="sm">L{level.level} · {level.title}</Badge>
        </div>
        <div className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm">
          <span className="flex items-center gap-0.5 font-bold text-accent-700 dark:text-accent-300">
            <Zap size={12} /> {formatCount(entry.score)} نقطة
          </span>
          <span className="text-neutral-600 dark:text-neutral-300">{pluralArabic(entry.missions, {
            zero: 'لا مهام',
            one: 'مهمة',
            two: 'مهمتان',
            few: 'مهام',
            many: 'مهمة',
          })}</span>
          {entry.streak > 0 && (
            <span className="flex items-center gap-0.5 font-bold text-orange-600 dark:text-orange-400">
              <Flame size={12} /> {pluralArabic(entry.streak, {
                zero: 'لا أيام',
                one: 'يوم',
                two: 'يومان',
                few: 'أيام',
                many: 'يوماً',
              })}
            </span>
          )}
        </div>
        <div className="mt-2">
          <div className="mb-1 flex items-center justify-between text-sm font-semibold text-neutral-600 dark:text-neutral-300">
            <span>تقدّم المستوى</span>
            <Percent value={xpProgressInLevel(entry.total_xp).percent} />
          </div>
          <ProgressBar value={xpProgressInLevel(entry.total_xp).percent} size="sm" />
        </div>
      </div>
    </li>
  );
}

export default function LeaderboardPage() {
  const { user } = useAuth();
  const [timeframe, setTimeframe] = useState<LeaderboardTimeframe>('alltime');
  const [payload, setPayload] = useState<LeaderboardPayload | null>(null);
  const [optedOut, setOptedOut] = useState(false);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const loadData = useCallback(async (mode: LeaderboardTimeframe, force = false) => {
    if (!user) return;
    setLoading(true);
    setError(null);

    const [board, selfOptOut] = await Promise.all([
      loadLeaderboard(mode, force).catch((err: unknown) => {
        setError(err instanceof Error ? err.message : 'تعذّر تحميل اللوحة');
        return null;
      }),
      supabase.from('leaderboard_opt_outs').select('user_id').eq('user_id', user.id).maybeSingle(),
    ]);

    if (board) setPayload(board);
    setOptedOut(!!selfOptOut.data);
    setLoading(false);
  }, [user]);

  useEffect(() => {
    void loadData(timeframe);
  }, [loadData, timeframe]);

  // Keep the board fresh when the user comes back from missions/listening.
  useEffect(() => {
    const onVisible = () => {
      if (document.visibilityState === 'visible') void loadData(timeframe, true);
    };
    document.addEventListener('visibilitychange', onVisible);
    return () => document.removeEventListener('visibilitychange', onVisible);
  }, [loadData, timeframe]);

  const toggleOptOut = async () => {
    if (!user || busy) return;
    setBusy(true);
    const result = optedOut
      ? await supabase.from('leaderboard_opt_outs').delete().eq('user_id', user.id)
      : await supabase.from('leaderboard_opt_outs').insert({ user_id: user.id });
    setBusy(false);
    if (result.error) {
      setError('تعذّر تحديث إعداد الظهور في اللوحة. حاول مرة أخرى.');
      return;
    }
    await loadData(timeframe, true);
  };

  const entries = payload?.entries || [];
  const me = payload?.me || entries.find((entry) => entry.is_me) || null;
  const activeHint = TIMEFRAMES.find((frame) => frame.value === timeframe)?.hint || '';

  return (
    <Layout title="لوحة المتصدّرين">
      <div className="mb-6">
        <Card className="bg-gradient-to-br from-primary-600 to-primary-800 text-white">
          <div className="flex flex-wrap items-center gap-4">
            <div className="w-14 h-14 rounded-2xl bg-white/20 flex items-center justify-center flex-shrink-0">
              <Trophy size={28} />
            </div>
            <div className="min-w-[160px] flex-1">
              <h2 className="sr-only">لوحة المتصدّرين</h2>
              <p className="text-sm text-primary-50">
                {optedOut
                  ? 'أنت مخفي من اللوحة — يمكنك الظهور مجدداً'
                  : 'الترتيب من نقاط مسجّلة فعلياً'}
              </p>
            </div>
            <div className="flex flex-wrap gap-2">
              <Button
                size="sm"
                variant="ghost"
                className="bg-white/15 text-white hover:bg-white/25 hover:text-white"
                leftIcon={<RefreshCw size={15} className={loading ? 'animate-spin' : ''} />}
                disabled={loading}
                onClick={() => void loadData(timeframe, true)}
              >
                تحديث
              </Button>
              <button
                type="button"
                onClick={() => void toggleOptOut()}
                disabled={busy}
                aria-pressed={optedOut}
                aria-label={optedOut ? 'إظهار اسمي في اللوحة' : 'إخفاء اسمي من اللوحة'}
                className="flex items-center gap-1.5 px-3 py-2 rounded-xl bg-white/20 hover:bg-white/30 text-white text-xs font-bold transition-all disabled:opacity-60"
              >
                {optedOut ? <Eye size={14} /> : <EyeOff size={14} />}
                {busy ? '...' : optedOut ? 'إظهار' : 'إخفاء'}
              </button>
            </div>
          </div>
        </Card>
      </div>

      <div className="mb-5 grid grid-cols-3 gap-2 sm:gap-3">
        <Card className="text-center !p-3 sm:!p-5">
          <Users size={18} className="mx-auto mb-1 text-primary-600" />
          <p className="text-lg font-extrabold text-neutral-900 dark:text-white">
            {formatCount(payload?.participants || 0)}
          </p>
          <p className="text-[11px] text-neutral-500 dark:text-neutral-400">مشارك</p>
        </Card>
        <Card className="text-center !p-3 sm:!p-5">
          <Trophy size={18} className="mx-auto mb-1 text-yellow-500" />
          <p className="text-lg font-extrabold text-neutral-900 dark:text-white">
            {me ? `#${formatCount(me.rank)}` : '—'}
          </p>
          <p className="text-[11px] text-neutral-500 dark:text-neutral-400">ترتيبك</p>
        </Card>
        <Card className="text-center !p-3 sm:!p-5">
          <Zap size={18} className="mx-auto mb-1 text-accent-600" />
          <p className="text-lg font-extrabold text-neutral-900 dark:text-white">
            {me ? formatCount(me.score) : '—'}
          </p>
          <p className="text-[11px] text-neutral-500 dark:text-neutral-400">نقاطك</p>
        </Card>
      </div>

      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div className="flex gap-1 p-1 rounded-2xl bg-neutral-100 dark:bg-neutral-800/60">
          {TIMEFRAMES.map((frame) => (
            <button
              key={frame.value}
              type="button"
              onClick={() => setTimeframe(frame.value)}
              aria-pressed={timeframe === frame.value}
              className={`px-4 py-2 rounded-xl text-sm font-bold transition-all ${
                timeframe === frame.value
                  ? 'bg-white dark:bg-neutral-900 text-primary-600 shadow-sm'
                  : 'text-neutral-600 dark:text-neutral-400 hover:text-neutral-700 dark:hover:text-neutral-300'
              }`}
            >
              {frame.label}
            </button>
          ))}
        </div>
        <p className="text-xs text-neutral-500 dark:text-neutral-400">{activeHint}</p>
      </div>

      {error && (
        <Card className="mb-5 flex items-center gap-2 border-error-200 bg-error-50 text-error-700 dark:border-error-900 dark:bg-error-900/20 dark:text-error-300">
          <AlertCircle size={18} className="flex-shrink-0" />
          <span className="text-sm font-semibold">تعذّر تحميل الترتيب. حاول مرة أخرى.</span>
          <Button size="sm" variant="ghost" className="mr-auto" onClick={() => void loadData(timeframe, true)}>
            إعادة المحاولة
          </Button>
        </Card>
      )}

      {loading && !payload ? (
        <div className="flex flex-col items-center justify-center py-20 gap-3">
          <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
          <p className="text-sm text-neutral-500 dark:text-neutral-400">جارٍ ترتيب المتصدّرين...</p>
        </div>
      ) : (
        <>
          {me && (
            <Card className="mb-5 border border-primary-200 bg-primary-50/70 dark:border-primary-800 dark:bg-primary-900/20">
              <div className="flex flex-wrap items-center gap-4">
                <div className="w-12 h-12 rounded-2xl bg-primary-600 text-white flex items-center justify-center text-lg font-extrabold flex-shrink-0">
                  {me.rank}
                </div>
                <div className="min-w-[160px] flex-1">
                  <p className="font-bold text-neutral-900 dark:text-white">ترتيبك الحالي</p>
                  <div className="mt-1 flex flex-wrap gap-x-3 gap-y-1 text-xs font-semibold">
                    <span className="flex items-center gap-1 text-accent-600">
                      <Zap size={12} /> {formatCount(me.score)} نقطة
                    </span>
                    <span className="text-primary-700 dark:text-primary-300">{pluralArabic(me.missions, {
                      zero: 'لا مهام مكتملة',
                      one: 'مهمة مكتملة',
                      two: 'مهمتان مكتملتان',
                      few: 'مهام مكتملة',
                      many: 'مهمة مكتملة',
                    })}</span>
                    {me.streak > 0 && (
                      <span className="flex items-center gap-1 text-orange-600 dark:text-orange-400">
                        <Flame size={12} /> {pluralArabic(me.streak, {
                          zero: 'لا أيام',
                          one: 'يوم متتالي',
                          two: 'يومان متتاليان',
                          few: 'أيام متتالية',
                          many: 'يوماً متتالياً',
                        })}
                      </span>
                    )}
                  </div>
                </div>
                <Badge variant="primary" size="sm">
                  L{getLevelInfo(me.total_xp).level} · {getLevelInfo(me.total_xp).title}
                </Badge>
              </div>
            </Card>
          )}

          {optedOut && (
            <p className="mb-4 flex items-center gap-2 text-xs text-neutral-600 dark:text-neutral-400">
              <EyeOff size={14} /> اسمك مخفي عن باقي المستخدمين.
            </p>
          )}

          {entries.length > 0 ? (
            <>
              {entries.length >= 3 && (
                <ol className="mb-5 grid gap-3 sm:grid-cols-3">
                  {entries.slice(0, 3).map((entry) => (
                    <li
                      key={entry.user_id}
                      className={`rounded-2xl bg-gradient-to-br p-[1px] ${
                        entry.rank === 1
                          ? 'from-yellow-400 to-yellow-600'
                          : entry.rank === 2
                          ? 'from-slate-300 to-slate-500'
                          : 'from-orange-400 to-orange-600'
                      }`}
                    >
                      <Card className="h-full rounded-2xl p-3">
                        <div className="mb-2 flex items-center justify-center">
                          <RankBadge rank={entry.rank} />
                        </div>
                        <div className="flex justify-center">
                          <Avatar entry={entry} />
                        </div>
                        <p className="mt-2 text-center font-bold text-neutral-900 dark:text-white truncate">
                          {entry.name} {entry.is_me && '(أنت)'}
                        </p>
                        <p className="mt-1 text-center text-sm font-extrabold text-accent-600">
                          {formatCount(entry.score)} نقطة
                        </p>
                      </Card>
                    </li>
                  ))}
                </ol>
              )}

              <ul className="space-y-2">
                {entries.slice(entries.length >= 3 ? 3 : 0).map((entry) => (
                  <LeaderboardRow key={entry.user_id} entry={entry} />
                ))}
              </ul>

              <Card className="mt-5 flex items-start gap-2 border-neutral-100 bg-neutral-50/70 dark:border-neutral-800 dark:bg-neutral-900/40">
                <Info size={16} className="mt-0.5 flex-shrink-0 text-neutral-500 dark:text-neutral-400" />
                <p className="text-xs leading-relaxed text-neutral-600 dark:text-neutral-400">
                  الترتيب من بيانات حقيقية داخل صدى فقط. النقاط تُكتسب من المهام المعتمدة والاستماع
                  والتعلّم وعجلة الجوائز. من يختار إخفاء اسمه لا يظهر للآخرين، ويظل ترتيبه ظاهراً
                  له وحده.
                </p>
              </Card>
            </>
          ) : (
            <div className="flex flex-col items-center justify-center py-20 text-center">
              <div className="w-20 h-20 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-4">
                <Trophy size={36} />
              </div>
              <h3 className="text-lg font-bold text-neutral-700 dark:text-neutral-200">
                لا يوجد متسابقون بعد
              </h3>
              <p className="mt-1 text-sm text-neutral-500 dark:text-neutral-400">أكمل مهاماً لتظهر في اللوحة</p>
            </div>
          )}
        </>
      )}
    </Layout>
  );
}
