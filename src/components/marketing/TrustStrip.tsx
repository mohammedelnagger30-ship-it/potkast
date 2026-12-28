import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';
import { formatCount } from '@/lib/formatNumber';
import { useCountUp } from '@/hooks/useCountUp';

interface CatalogStats {
  episodes: number | null;
  podcasts: number | null;
  hosts: number | null;
}

function Stat({ label, value, loading }: { label: string; value: number | null; loading: boolean }) {
  const animated = useCountUp(value);
  return (
    <div className="text-center">
      <p className="font-display text-3xl font-extrabold tabular-nums text-neutral-900 dark:text-white sm:text-4xl" dir="ltr">
        {value === null ? (
          loading ? (
            <span
              aria-label="جارٍ تحميل العدد"
              className="mx-auto block h-9 w-20 animate-pulse rounded-lg bg-neutral-200 dark:bg-neutral-800"
            />
          ) : (
            <span aria-label="العدد غير متاح">—</span>
          )
        ) : formatCount(animated)}
      </p>
      <p className="mt-1 text-sm font-bold text-neutral-700 dark:text-neutral-300">{label}</p>
    </div>
  );
}

/** Live, honest catalogue numbers — moved out of the hero into a slim band. */
export function TrustStrip() {
  const [stats, setStats] = useState<CatalogStats>({ episodes: null, podcasts: null, hosts: null });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    void Promise.all([
      supabase.from('episodes').select('id', { count: 'exact', head: true }),
      supabase.from('podcasts').select('id', { count: 'exact', head: true }),
      // Count only presenters with something real to play. A raw hosts count
      // includes old empty seed rows that /hosts deliberately hides.
      supabase.rpc('visible_host_count').then(({ data, error }) => (
        error ? null : (data as number | null)
      )),
    ]).then(([episodes, podcasts, hosts]) => {
      if (!active) return;
      setStats({
        episodes: episodes.error ? null : episodes.count,
        podcasts: podcasts.error ? null : podcasts.count,
        hosts,
      });
    }).finally(() => {
      // Only after the attempt settles does a remaining null mean failure,
      // not a still-loading number — that case gets the «—» fallback.
      if (active) setLoading(false);
    });
    return () => { active = false; };
  }, []);

  return (
    <section
      aria-label="أرقام الكتالوج الحية"
      aria-busy={loading}
      className="border-y border-neutral-200 bg-white/60 dark:border-neutral-800 dark:bg-neutral-900/40"
    >
      <div className="mx-auto grid max-w-[1280px] grid-cols-3 px-5 py-7 sm:px-8 sm:py-8">
        <div className="border-e border-neutral-200 dark:border-neutral-800">
          <Stat label="حلقة" value={stats.episodes} loading={loading} />
        </div>
        <div className="border-e border-neutral-200 dark:border-neutral-800">
          <Stat label="بودكاست" value={stats.podcasts} loading={loading} />
        </div>
        <div>
          <Stat label="مقدم" value={stats.hosts} loading={loading} />
        </div>
      </div>
    </section>
  );
}
