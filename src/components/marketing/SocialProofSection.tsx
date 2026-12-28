import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';
import { formatCount } from '@/lib/formatNumber';
import { useCountUp } from '@/hooks/useCountUp';

export const SOCIAL_PROOF_SLOT_ID = 'social-proof';

interface CatalogStats {
  episodes: number | null;
  podcasts: number | null;
  hosts: number | null;
}

function ProofValue({ value }: { value: number | null }) {
  const animated = useCountUp(value);
  return (
    <p
      className="font-display text-2xl font-extrabold tabular-nums text-neutral-900 dark:text-white sm:text-3xl"
      dir="ltr"
    >
      {formatCount(animated)}
    </p>
  );
}

/**
 * مصادر الأرقام (موثّقة في SOURCES.md §1):
 * - episodes / podcasts / visible_host_count(): استعلامات Count حية على جداول
 *   الكتالوج العام، متاحة بمفتاح anon، وهي نفس مصادر TrustStrip. هذه أرقام حقيقية.
 * - completedListening («حلقات أُكملت باستماع فعلي»): البيانات موجودة فعلاً في
 *   listening_history (عمود completed) وuser_missions، لكن كلا الجدولين محميان
 *   بـ RLS ولا يمنحان anon صلاحية القراءة، ولا توجد دالة RPC عامة تُجمعهما
 *   للزائر (get_leaderboard مخصصة للمصادقين فقط). لذلك نُبقي القيمة null فتُعرض
 *   «—» عبر formatCount: لا نخترع رقم مستخدمين، ولا نعرض صفراً كأنه حقيقة.
 *   متى وُجدت دالة عامة موثّقة، تُقرأ هنا ويُضاف مصدرها إلى SOURCES.md.
 */
const completedListening: number | null = null;

export function SocialProofSection() {
  const [stats, setStats] = useState<CatalogStats>({ episodes: null, podcasts: null, hosts: null });

  useEffect(() => {
    let active = true;
    void Promise.all([
      supabase.from('episodes').select('id', { count: 'exact', head: true }),
      supabase.from('podcasts').select('id', { count: 'exact', head: true }),
      supabase.rpc('visible_host_count'),
    ]).then(([episodes, podcasts, hosts]) => {
      if (!active) return;
      setStats({
        episodes: episodes.error ? null : episodes.count,
        podcasts: podcasts.error ? null : podcasts.count,
        hosts: hosts.error ? null : (hosts.data as number | null),
      });
    });
    return () => { active = false; };
  }, []);

  const proofItems = [
    { label: 'حلقة متاحة للاستماع', value: stats.episodes },
    { label: 'بودكاست في الكتالوج', value: stats.podcasts },
    { label: 'مقدم ذي محتوى متاح', value: stats.hosts },
    { label: 'حلقات أُكملت باستماع فعلي', value: completedListening },
  ];

  return (
    <section
      id={SOCIAL_PROOF_SLOT_ID}
      aria-label="أرقام حية من الكتالوج"
      className="border-y border-neutral-200 bg-white/60 dark:border-neutral-800 dark:bg-neutral-900/40"
    >
      <div className="mx-auto max-w-[1280px] px-5 py-6 sm:px-8">
        <p className="text-center text-xs font-bold text-neutral-500 dark:text-neutral-400">
          أرقام حية من كتالوج صدى — ولا ننشر أرقام مستخدمين بلا مصدر موثّق
        </p>
        <div
          aria-busy={stats.episodes === null || stats.podcasts === null || stats.hosts === null}
          className="mt-4 grid grid-cols-2 gap-0 divide-x divide-neutral-200 dark:divide-neutral-800 sm:grid-cols-4"
        >
          {proofItems.map((item) => (
            <div key={item.label} className="text-center">
              <ProofValue value={item.value} />
              <p className="mt-1 text-xs font-bold text-neutral-600 dark:text-neutral-300 sm:text-sm">
                {item.label}
              </p>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
