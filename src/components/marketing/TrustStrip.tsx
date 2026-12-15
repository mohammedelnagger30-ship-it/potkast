import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';
import { formatCount } from '@/lib/formatNumber';
import { useCountUp } from '@/hooks/useCountUp';

interface CatalogStats {
  episodes: number | null;
  podcasts: number | null;
  hosts: number | null;
}

function Stat({ label, value }: { label: string; value: number | null }) {
  const animated = useCountUp(value);
  return (
    <div className="text-center">
      <p className="font-display text-3xl font-extrabold tabular-nums text-neutral-900 dark:text-white sm:text-4xl" dir="ltr">
        {value === null ? (
          <span
            aria-label="جارٍ تحميل العدد"
            className="mx-auto block h-9 w-20 animate-pulse rounded-lg bg-neutral-200 dark:bg-neutral-800"
          />
        ) : formatCount(animated)}
      </p>
      <p className="mt-1 text-sm font-bold text-neutral-700 dark:text-neutral-300">{label}</p>
    </div>
  );
}

/** Live, honest catalogue numbers — moved out of the hero into a slim band. */
export function TrustStrip() {
  const [stats, setStats] = useState<CatalogStats>({ episodes: null, podcasts: null, hosts: null });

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
    });
    return () => { active = false; };
  }, []);

  return (
    <section
      aria-label="أرقام الكتالوج الحية"
      aria-busy={stats.episodes === null || stats.podcasts === null || stats.hosts === null}
      className="border-y border-neutral-200 bg-white/60 dark:border-neutral-800 dark:bg-neutral-900/40"
    >
      <div className="mx-auto grid max-w-[1280px] grid-cols-3 gap-4 px-5 py-7 sm:px-8 sm:py-8">
        <Stat label="حلقة" value={stats.episodes} />
        <Stat label="بودكاست" value={stats.podcasts} />
        <Stat label="مقدم" value={stats.hosts} />
      </div>
    </section>
  );
}
