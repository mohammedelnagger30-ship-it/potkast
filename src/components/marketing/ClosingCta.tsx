import { Link } from 'react-router-dom';
import { ArrowLeft, CheckCircle2 } from 'lucide-react';
import { trackEvent } from '@/lib/analytics';

export function ClosingCta() {
  return (
    <section className="mx-auto max-w-[1280px] px-5 pb-20 sm:px-8">
      <div className="relative overflow-hidden rounded-[2rem] bg-gradient-to-br from-primary-800 via-primary-700 to-primary-900 px-6 py-12 shadow-[0_24px_70px_-32px_rgba(15,118,110,0.55)] sm:px-12 sm:py-14">
        <div className="pointer-events-none absolute -end-20 -top-20 h-64 w-64 rounded-full bg-white/10 blur-2xl" />
        <div className="relative grid gap-8 lg:grid-cols-[1.1fr_0.9fr] lg:items-center">
          <div>
            <p className="mb-3 text-sm font-extrabold text-primary-100">الخطوة الأولى</p>
            <h2 className="font-display text-3xl font-extrabold leading-tight text-white sm:text-4xl">ابدأ من حيث أنت، اليوم</h2>
            <p className="mt-4 max-w-xl text-base leading-arabic text-neutral-100">
              حسابك يبدأ من الصفر، وكل نقطة تجنيها لاحقاً لها سبب مسجّل. لا تحتاج خطة كبيرة؛ حلقة واحدة ومهمة صغيرة تكفيان للبداية.
            </p>
            <div className="mt-7 flex flex-wrap items-center gap-3">
              <Link
                to="/auth"
                onClick={() => trackEvent('cta_primary_click', { placement: 'closing' })}
                className="inline-flex min-h-12 items-center gap-2 rounded-xl bg-white px-5 py-3 text-base font-extrabold text-primary-800 shadow-lg transition hover:-translate-y-0.5 hover:bg-neutral-100 active:translate-y-0"
              >
                أنشئ حسابك مجاناً <ArrowLeft size={18} aria-hidden="true" />
              </Link>
              <Link
                to="/faq"
                className="inline-flex items-center gap-2 rounded-xl border border-white/30 px-5 py-3 text-base font-bold text-white transition hover:bg-white/10"
              >
                عندي سؤال أولاً
              </Link>
            </div>
          </div>
          <ul className="space-y-3 rounded-2xl border border-white/15 bg-white/5 p-5 sm:p-6">
            {[
              'التسجيل متاح الآن دون بيانات مالية',
              'اختر اهتماماتك في أربع خطوات قصيرة',
              'مهام يومية تساعدك على تطبيق ما سمعته',
            ].map((item) => (
              <li key={item} className="flex items-start gap-3 text-base leading-relaxed text-white">
                <CheckCircle2 size={19} className="mt-0.5 flex-shrink-0 text-accent-300" aria-hidden="true" />
                {item}
              </li>
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}
