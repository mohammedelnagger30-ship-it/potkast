import { useEffect, useState } from 'react';
import { BookOpen, Headphones, UsersRound } from 'lucide-react';
import { supabase } from '@/lib/supabase';
import { formatCount } from '@/lib/formatNumber';
import { useCountUp } from '@/hooks/useCountUp';

export const SOCIAL_PROOF_SLOT_ID = 'social-proof';

interface ProofStats {
  episodes: number | null;
  podcasts: number | null;
  hosts: number | null;
}

function ProofValue({ value, label }: { value: number | null; label: string }) {
  const animated = useCountUp(value);
  return (
    <p className="mt-3 font-display text-3xl font-extrabold tabular-nums text-neutral-900 dark:text-white" dir="ltr">
      {value === null ? (
        <span aria-label={`جارٍ تحميل ${label}`} className="mx-auto block h-9 w-24 animate-pulse rounded-lg bg-neutral-200 dark:bg-neutral-800" />
      ) : formatCount(animated)}
    </p>
  );
}

export function SocialProofSection() {
  const [stats, setStats] = useState<ProofStats>({ episodes: null, podcasts: null, hosts: null });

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
    { icon: Headphones, label: 'حلقة متاحة للاستماع', value: stats.episodes },
    { icon: BookOpen, label: 'بودكاست في الكتالوج', value: stats.podcasts },
    { icon: UsersRound, label: 'مقدم ذي محتوى متاح', value: stats.hosts },
  ];

  return (
    <section
      id={SOCIAL_PROOF_SLOT_ID}
      aria-label="دليل من الكتالوج الحقيقي"
      className="mx-auto max-w-[1280px] px-5 pb-4 sm:px-8"
    >
      <div
        aria-busy={stats.episodes === null || stats.podcasts === null || stats.hosts === null}
        className="rounded-[28px] border border-neutral-200 bg-white px-5 py-7 shadow-card dark:border-neutral-800 dark:bg-neutral-900 sm:px-8"
      >
        <div className="mx-auto max-w-2xl text-center">
          <p className="text-sm font-extrabold text-primary-700 dark:text-primary-400">دليل من الكتالوج نفسه</p>
          <h2 className="mt-2 font-display text-2xl font-extrabold text-neutral-900 dark:text-white sm:text-3xl">
            محتوى حقيقي لا ادعاءات مضللة
          </h2>
          <p className="mt-3 text-sm leading-7 text-neutral-600 dark:text-neutral-300">
            تظهر الأرقام مباشرة من قاعدة الكتالوج؛ لا نضيف شهادات أو نسباً لم يسجلها المستخدمون.
          </p>
        </div>
        <div className="mt-7 grid grid-cols-1 gap-3 sm:grid-cols-3">
          {proofItems.map((item) => (
            <div key={item.label} className="rounded-2xl bg-neutral-50 px-4 py-5 text-center dark:bg-neutral-950/60">
              <item.icon className="mx-auto text-primary-600 dark:text-primary-400" size={22} aria-hidden="true" />
              <ProofValue value={item.value} label={item.label} />
              <p className="mt-2 text-sm font-bold text-neutral-600 dark:text-neutral-300">{item.label}</p>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
