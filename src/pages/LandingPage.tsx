import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowLeft, BellRing, CheckCircle2, Headphones, Mic2, Moon, Sparkles,
  Sun, Target, Trophy,
} from 'lucide-react';
import { WebFooter } from '@/components/layout/WebFooter';
import { supabase } from '@/lib/supabase';
import { hostPhotoUrl } from '@/lib/hostPhotos';
import { useTheme } from '@/context/ThemeContext';

interface CatalogStats {
  episodes: number | null;
  podcasts: number | null;
  hosts: number | null;
}

const features = [
  {
    icon: Headphones,
    title: 'استماع يُحسب فعلياً',
    body: 'كل ثانية استماع تُسجّل في دفتر أحداث مستقل، وتنتقل إلى تقدّمك فقط عند تجاوز ٩٠٪ من الحلقة.',
  },
  {
    icon: Target,
    title: 'مهام بإثبات',
    body: 'مهام يومية وأسبوعية مرتبطة بمحتوى حقيقي، مع طلب إثبات إنجاز بدل النقر العشوائي على الأزرار.',
  },
  {
    icon: Trophy,
    title: 'متصدّرون بلا تقدير',
    body: 'الترتيب يخرج من نقاط الخبرة المسجّلة، والأسبوعي من آخر سبعة أيام — لا أرقام مُخترعة ولا عدّادات وهمية.',
  },
  {
    icon: BellRing,
    title: 'إشعارات تصل فعلاً',
    body: 'تنبيهات المتصفح والتطبيق مبنية على أحداث حقيقية: تذكير، مهمة، إنجاز، أو حلقة جديدة.',
  },
];

const steps = [
  { n: '٠١', title: 'أنشئ حسابك', body: 'اختر اهتماماتك وهدفك اليومي في أربع خطوات سريعة.' },
  { n: '٠٢', title: 'استمع وتقدّم', body: 'افتتح أي حلقة؛ استماعك يُحتسب تلقائياً وينعكس في مستواك.' },
  { n: '٠٣', title: 'طبّق ما سمعته', body: 'أنجز المهام المرتبطة بالمحتوى، وسجّل ملاحظاتك في مذكراتك.' },
];

function PublicHeader() {
  const { theme, toggleTheme } = useTheme();
  return (
    <header className="sticky top-0 z-40 border-b border-neutral-200/70 bg-white/85 backdrop-blur-xl dark:border-neutral-800/70 dark:bg-neutral-950/85">
      <div className="mx-auto flex h-[72px] max-w-[1400px] items-center justify-between px-5 sm:px-8">
        <Link to="/" className="flex items-center gap-2.5" aria-label="سدى — الرئيسية">
          <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-primary-600 text-white shadow-glow">
            <Sparkles size={21} />
          </span>
          <span className="leading-tight">
            <span className="block text-lg font-extrabold text-neutral-900 dark:text-white">Sada</span>
            <span className="block text-[10px] font-semibold text-neutral-500 dark:text-neutral-400">تطوير الذات</span>
          </span>
        </Link>
        <div className="flex items-center gap-2">
          <button
            onClick={toggleTheme}
            className="flex h-10 w-10 items-center justify-center rounded-xl text-neutral-500 transition hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800"
            aria-label={theme === 'light' ? 'تفعيل الوضع الليلي' : 'تفعيل الوضع النهاري'}
          >
            {theme === 'light' ? <Moon size={19} /> : <Sun size={19} />}
          </button>
          <Link to="/auth" className="hidden rounded-xl px-4 py-2.5 text-sm font-bold text-neutral-700 transition hover:bg-neutral-100 dark:text-neutral-300 dark:hover:bg-neutral-800 sm:block">
            تسجيل الدخول
          </Link>
          <Link to="/auth" className="rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white transition hover:bg-primary-700">
            ابدأ الآن
          </Link>
        </div>
      </div>
    </header>
  );
}

export default function LandingPage() {
  const [stats, setStats] = useState<CatalogStats>({ episodes: null, podcasts: null, hosts: null });
  const [hosts, setHosts] = useState<Array<{ id: string; name_ar: string; slug: string; photo_url: string | null; title_ar: string | null }>>([]);

  useEffect(() => {
    let active = true;
    void Promise.all([
      supabase.from('episodes').select('id', { count: 'exact', head: true }),
      supabase.from('podcasts').select('id', { count: 'exact', head: true }),
      supabase.from('hosts').select('id,name_ar,slug,photo_url,title_ar').order('is_verified', { ascending: false }).limit(6),
    ]).then(([episodes, podcasts, featured]) => {
      if (!active) return;
      setStats({
        episodes: episodes.error ? null : episodes.count,
        podcasts: podcasts.error ? null : podcasts.count,
        hosts: featured.error ? null : featured.data?.length ?? null,
      });
      if (!featured.error && featured.data) setHosts(featured.data);
    });
    return () => { active = false; };
  }, []);

  const statItems = [
    { label: 'حلقة متاحة', value: stats.episodes },
    { label: 'بودكاست', value: stats.podcasts },
    { label: 'مقدم وخبير', value: stats.hosts },
  ];

  return (
    <div className="flex min-h-screen flex-col bg-neutral-50 dark:bg-neutral-950">
      <a href="#landing-main" className="sr-only focus:not-sr-only focus:fixed focus:right-4 focus:top-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white">
        تخطَّ إلى المحتوى
      </a>
      <PublicHeader />

      <main id="landing-main" tabIndex={-1} className="outline-none">
        {/* Hero */}
        <section className="relative overflow-hidden">
          <div className="pointer-events-none absolute -left-40 -top-40 h-[520px] w-[520px] rounded-full bg-primary-500/15 blur-3xl" />
          <div className="pointer-events-none absolute -bottom-52 -right-40 h-[520px] w-[520px] rounded-full bg-accent-500/10 blur-3xl" />
          <div className="relative mx-auto grid max-w-[1400px] items-center gap-14 px-5 py-16 sm:px-8 sm:py-24 lg:grid-cols-[1.05fr_0.95fr]">
            <div>
              <p className="mb-5 inline-flex items-center gap-2 rounded-full border border-primary-200 bg-primary-50 px-3 py-1.5 text-xs font-bold text-primary-700 dark:border-primary-800 dark:bg-primary-900/20 dark:text-primary-300">
                <span className="h-1.5 w-1.5 rounded-full bg-primary-600" />
                منصة عربية للتطوير الذاتي
              </p>
              <h1 className="text-balance text-4xl font-extrabold leading-[1.18] tracking-tight text-neutral-900 dark:text-white sm:text-5xl lg:text-[56px]">
                استماع حقيقي،
                <span className="block bg-gradient-to-l from-primary-600 to-accent-600 bg-clip-text text-transparent dark:from-primary-300 dark:to-accent-300">
                  وتقدّم يُقاس.
                </span>
              </h1>
              <p className="mt-6 max-w-xl text-base leading-relaxed text-neutral-600 dark:text-neutral-300 sm:text-lg">
                بودكاست ملهم، مهام عملية، ومسار تعلّم واضح. كل رقم تراه في سدى مشتق من أحداث استماع ومهام فعلية — حتى لو كان صغيراً.
              </p>
              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Link to="/auth" className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-bold text-white shadow-lg shadow-primary-600/20 transition hover:bg-primary-700">
                  ابدأ رحلتك مجاناً <ArrowLeft size={17} />
                </Link>
                <Link to="/auth" className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-5 py-3 text-sm font-bold text-neutral-700 transition hover:border-primary-400 hover:text-primary-700 dark:border-neutral-700 dark:text-neutral-300 dark:hover:border-primary-600 dark:hover:text-primary-300">
                  سجّل الدخول
                </Link>
              </div>
              <p className="mt-6 flex items-center gap-2 text-xs font-semibold text-neutral-500 dark:text-neutral-400">
                <CheckCircle2 size={15} className="text-success-600" />
                لا أرقام تقديرية، ولا عدّادات مُصنّعة لجذب الانتباه.
              </p>
            </div>

            <div className="relative">
              <div className="absolute -inset-3 rounded-[2rem] bg-gradient-to-br from-primary-500/20 via-transparent to-accent-500/20 blur-2xl" />
              <div className="relative rounded-3xl border border-neutral-200 bg-white p-6 shadow-2xl dark:border-neutral-800 dark:bg-neutral-900 sm:p-8">
                <div className="flex items-center justify-between">
                  <div>
                    <p className="text-xs font-bold text-neutral-500 dark:text-neutral-400">الكتالوج الحالي</p>
                    <p className="mt-1 text-lg font-extrabold text-neutral-900 dark:text-white">مكتبة تنمو باستمرار</p>
                  </div>
                  <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-300">
                    <Mic2 size={19} />
                  </span>
                </div>
                <div className="mt-6 space-y-3">
                  {statItems.map((item) => (
                    <div key={item.label} className="flex items-center justify-between rounded-2xl border border-neutral-100 bg-neutral-50 px-4 py-3 dark:border-neutral-800 dark:bg-neutral-800/50">
                      <span className="text-sm font-semibold text-neutral-600 dark:text-neutral-300">{item.label}</span>
                      <span className="text-lg font-extrabold tabular-nums text-neutral-900 dark:text-white" dir="ltr">
                        {item.value === null ? '—' : item.value.toLocaleString('en-US')}
                      </span>
                    </div>
                  ))}
                </div>
                <p className="mt-5 border-t border-neutral-100 pt-4 text-[11px] leading-relaxed text-neutral-500 dark:border-neutral-800 dark:text-neutral-400">
                  تُقرأ هذه الأرقام مباشرة من قاعدة البيانات عند فتح الصفحة. لو تعذّر القراءة نعرض «—» بدل رقم غير مؤكد.
                </p>
              </div>
            </div>
          </div>
        </section>

        {/* Features */}
        <section className="mx-auto max-w-[1400px] px-5 py-16 sm:px-8">
          <div className="mb-10 max-w-2xl">
            <h2 className="text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white">مبني على أربع فكرات واضحة</h2>
            <p className="mt-3 text-sm leading-relaxed text-neutral-600 dark:text-neutral-400">تجربة ويب مصمّمة للتصفّح والاستماع الجاد، مش نسخة مكبّرة من تطبيق جوال.</p>
          </div>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {features.map(({ icon: Icon, title, body }) => (
              <article key={title} className="rounded-2xl border border-neutral-200 bg-white p-6 shadow-card transition hover:-translate-y-0.5 hover:shadow-card-hover dark:border-neutral-800 dark:bg-neutral-900">
                <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-300">
                  <Icon size={21} />
                </span>
                <h3 className="mt-5 text-base font-extrabold text-neutral-900 dark:text-white">{title}</h3>
                <p className="mt-2 text-sm leading-relaxed text-neutral-500 dark:text-neutral-400">{body}</p>
              </article>
            ))}
          </div>
        </section>

        {/* How it works */}
        <section className="border-y border-neutral-200 bg-white/70 py-16 dark:border-neutral-800 dark:bg-neutral-900/40">
          <div className="mx-auto max-w-[1400px] px-5 sm:px-8">
            <h2 className="text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white">ثلاث خطوات، وبدون تعقيد</h2>
            <div className="mt-10 grid gap-6 md:grid-cols-3">
              {steps.map((step) => (
                <div key={step.n} className="relative rounded-2xl border border-neutral-200 bg-white p-6 dark:border-neutral-800 dark:bg-neutral-900">
                  <span className="text-3xl font-extrabold text-primary-200 dark:text-primary-800" dir="ltr">{step.n}</span>
                  <h3 className="mt-3 text-lg font-extrabold text-neutral-900 dark:text-white">{step.title}</h3>
                  <p className="mt-2 text-sm leading-relaxed text-neutral-500 dark:text-neutral-400">{step.body}</p>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* Real hosts */}
        {hosts.length > 0 && (
          <section className="mx-auto max-w-[1400px] px-5 py-16 sm:px-8">
            <div className="mb-8 flex items-end justify-between gap-4">
              <div>
                <h2 className="text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white">أصوات من الكتالوج</h2>
                <p className="mt-2 text-sm text-neutral-500 dark:text-neutral-400">صور وأسماء من سجل المقدمين العام.</p>
              </div>
              <Link to="/auth" className="hidden text-sm font-bold text-primary-600 hover:underline dark:text-primary-400 sm:block">استكشف كل المقدمين ←</Link>
            </div>
            <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {hosts.map((host) => {
                const photo = hostPhotoUrl(host);
                return (
                  <Link key={host.id} to="/auth" className="flex items-center gap-4 rounded-2xl border border-neutral-200 bg-white p-4 transition hover:border-primary-300 hover:shadow-card dark:border-neutral-800 dark:bg-neutral-900 dark:hover:border-primary-700">
                    {photo ? (
                      <img src={photo} alt="" loading="lazy" className="h-14 w-14 flex-shrink-0 rounded-xl object-cover" />
                    ) : (
                      <span className="flex h-14 w-14 flex-shrink-0 items-center justify-center rounded-xl bg-primary-100 text-lg font-extrabold text-primary-600 dark:bg-primary-900/30 dark:text-primary-300">
                        {host.name_ar.charAt(0)}
                      </span>
                    )}
                    <span className="min-w-0">
                      <span className="block truncate font-extrabold text-neutral-900 dark:text-white">{host.name_ar}</span>
                      <span className="mt-0.5 block truncate text-xs text-neutral-500 dark:text-neutral-400">{host.title_ar || 'مقدم بودكاست'}</span>
                    </span>
                  </Link>
                );
              })}
            </div>
          </section>
        )}

        {/* Closing CTA */}
        <section className="mx-auto max-w-[1400px] px-5 pb-20 sm:px-8">
          <div className="relative overflow-hidden rounded-3xl bg-primary-700 px-6 py-12 text-center sm:px-12">
            <div className="pointer-events-none absolute -right-20 -top-20 h-64 w-64 rounded-full bg-white/10 blur-2xl" />
            <h2 className="relative text-3xl font-extrabold text-white">ابدأ من حيث أنت، اليوم</h2>
            <p className="relative mx-auto mt-3 max-w-xl text-sm leading-relaxed text-white/80">حسابك يبدأ من الصفر، وكل نقطة تجنيها لاحقاً لها سبب مسجّل.</p>
            <Link to="/auth" className="relative mt-7 inline-flex items-center gap-2 rounded-xl bg-white px-5 py-3 text-sm font-extrabold text-primary-800 transition hover:bg-neutral-100">
              أنشئ حسابك <ArrowLeft size={17} />
            </Link>
          </div>
        </section>
      </main>

      <WebFooter />
    </div>
  );
}
