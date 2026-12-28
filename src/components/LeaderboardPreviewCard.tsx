import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Crown, Medal, Trophy, Zap } from 'lucide-react';
import { Card } from '@/components/ui';
import { formatCount } from '@/lib/formatNumber';
import { pluralArabic } from '@/lib/arabicPlural';
import { loadLeaderboard, type LeaderboardPayload } from '@/lib/leaderboard';
import { useAuth } from '@/context/AuthContext';

function MiniRank({ rank }: { rank: number }) {
  if (rank === 1) return <Crown size={16} className="text-yellow-500" aria-label="المركز الأول" />;
  if (rank === 2) return <Medal size={16} className="text-slate-400" aria-label="المركز الثاني" />;
  if (rank === 3) return <Medal size={16} className="text-orange-600" aria-label="المركز الثالث" />;
  return <span className="text-xs font-extrabold text-neutral-500 dark:text-neutral-400">{rank}</span>;
}

export function LeaderboardPreviewCard({ className = '' }: { className?: string } = {}) {
  const { user } = useAuth();
  const [board, setBoard] = useState<LeaderboardPayload | null>(null);

  useEffect(() => {
    if (!user) return;
    let alive = true;
    loadLeaderboard('alltime')
      .then((data) => { if (alive) setBoard(data); })
      .catch(() => { if (alive) setBoard(null); });
    return () => { alive = false; };
  }, [user]);

  const top = board?.entries.slice(0, 3) || [];
  const me = board?.me;

  return (
    <Card className={`overflow-hidden border-primary-200 bg-gradient-to-br from-primary-50 to-white dark:border-primary-900/40 dark:from-primary-950/30 dark:to-neutral-900 ${className}`.trim()}>
      <div className="flex items-center justify-between gap-3">
        <div className="flex min-w-0 items-center gap-3">
          <div className="w-11 h-11 rounded-2xl bg-primary-600 text-white flex items-center justify-center flex-shrink-0">
            <Trophy size={22} />
          </div>
          <div className="min-w-0">
            <h3 className="font-extrabold text-neutral-900 dark:text-white">ترتيبك بين المتصدّرين</h3>
            <p className="text-sm text-neutral-600 dark:text-neutral-300">
              {board
                ? pluralArabic(board.participants, {
                    zero: 'لا مشاركين في اللوحة',
                    one: 'مشارك واحد في اللوحة',
                    two: 'مشاركان في اللوحة',
                    few: 'مشاركين في اللوحة',
                    many: 'مشاركاً في اللوحة',
                  })
                : 'تابع ترتيبك بين المتصدّرين'}
            </p>
          </div>
        </div>
        <Link
          to="/leaderboard"
          className="flex shrink-0 items-center gap-1 rounded-xl bg-white/80 dark:bg-neutral-800/70 px-3 py-2 text-xs font-bold text-primary-700 dark:text-primary-300 hover:bg-white dark:hover:bg-neutral-800 transition-all"
        >
          اللوحة كاملة <ArrowLeft size={14} />
        </Link>
      </div>

      {top.length > 0 ? (
        <div className="mt-4 grid gap-2 sm:grid-cols-3">
          {top.map((entry) => (
            <div
              key={entry.user_id}
              className={`flex items-center gap-2 rounded-xl bg-white/80 dark:bg-neutral-900/60 px-3 py-2 ${
                entry.is_me ? 'ring-1 ring-primary-400' : ''
              }`}
            >
              <MiniRank rank={entry.rank} />
              {entry.avatar ? (
                <img src={entry.avatar} alt="" className="w-7 h-7 rounded-full object-cover" />
              ) : (
                <span className="flex h-7 w-7 items-center justify-center rounded-full bg-primary-100 text-sm font-extrabold text-primary-700 dark:bg-primary-900/40 dark:text-primary-300">
                  {entry.name.charAt(0)}
                </span>
              )}
              <span className="min-w-0 flex-1 truncate text-sm font-bold text-neutral-900 dark:text-white">
                {entry.name}{entry.is_me && ' (أنت)'}
              </span>
              <span className="flex items-center gap-0.5 text-sm font-extrabold text-accent-700 dark:text-accent-300">
                <Zap size={10} /> {formatCount(entry.score)}
              </span>
            </div>
          ))}
        </div>
      ) : (
        <p className="mt-4 text-sm text-neutral-600 dark:text-neutral-400">جارٍ تجهيز الترتيب...</p>
      )}

      {me && (
        <div className="mt-3 flex items-center justify-between gap-3 rounded-xl bg-primary-600 px-3 py-2.5 text-white">
          <span className="text-sm font-bold">ترتيبك الحالي</span>
          <span className="flex items-center gap-2 text-base font-extrabold">
            المركز #{formatCount(me.rank)}
            <span className="flex items-center gap-0.5 text-yellow-200">
              <Zap size={12} /> {formatCount(me.score)}
            </span>
          </span>
        </div>
      )}
    </Card>
  );
}
