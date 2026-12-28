import { Link } from 'react-router-dom';
import { ArrowLeft, Ban, CheckCircle2, LockKeyhole, Timer } from 'lucide-react';
import { Percent } from '@/components/ui';

const RULES = [
  {
    id: 'seconds',
    icon: Timer,
    title: 'الثواني تُسجّل كما حدثت',
    body: 'المشغّل يرسل وقت الاستماع الفعلي إلى دفتر أحداث مستقل، لا إلى عدّاد في الواجهة.',
  },
  {
    id: 'threshold',
    icon: CheckCircle2,
    title: <>العتبة <Percent value={90} /> من الحلقة</>,
    body: <>تُعتبر الحلقة مكتملة عند بلوغ <Percent value={90} /> من مدتها، ويبقى الإنجاز محفوظاً عند إعادة الاستماع.</>,
  },
  {
    id: 'seek',
    icon: Ban,
    title: 'القفز لا يضيف وقتاً',
    body: 'الانتقال للأمام أو إعادة تشغيل مقطع لا يُحتسب استماعاً جديداً؛ الخادم يتحقق من الموضع والزمن.',
  },
  {
    id: 'server',
    icon: LockKeyhole,
    title: 'القرار النهائي على الخادم',
    body: 'المتصفح لا يمنح نقاطاً بنفسه. التحقق والاحتساب يتمان في إجراء موثوق على قاعدة البيانات.',
  },
];

/** The strongest differentiator, explained plainly and without invention. */
export function MeasuredListening() {
  return (
    <section id="measured" className="relative scroll-mt-24 overflow-hidden bg-primary-900 py-20 text-white dark:bg-primary-950 sm:py-24">
      <div className="pointer-events-none absolute inset-0 opacity-30 [background-image:radial-gradient(circle_at_1px_1px,rgba(255,255,255,0.14)_1px,transparent_0)] [background-size:24px_24px]" aria-hidden="true" />
      <div className="mx-auto grid max-w-[1280px] gap-12 px-5 sm:px-8 lg:grid-cols-[0.85fr_1.15fr] lg:gap-16">
        <div className="relative">
          <p className="mb-3 inline-flex min-h-7 items-center rounded-full border border-primary-300/20 bg-white/10 px-3 text-sm font-extrabold text-primary-100">الاستماع المحسوب</p>
          <h2 className="font-display text-3xl font-extrabold leading-tight tracking-tight sm:text-4xl">لا عدّاد يتحرك من تلقاء نفسه</h2>
          <p className="mt-6 text-lg leading-arabic text-white">
            نقول لك بالضبط كيف نحسب الاستماع، لأن هذه هي القاعدة التي تُبنى عليها كل رقم في حسابك.
          </p>
          <p className="mt-4 text-base leading-arabic text-white/90">
            إن كانت الحلقة قصيرة أو طويلة، فالعتبة دائماً <Percent value={90} /> من مدتها الفعلية — لا رقماً ثابتاً نختاره للعرض.
          </p>
          <Link
            to="/faq"
            className="mt-7 inline-flex items-center gap-2 rounded-xl bg-white px-5 py-3 text-base font-extrabold text-primary-800 transition hover:bg-neutral-100"
          >
            اقرأ الأسئلة الشائعة <ArrowLeft size={18} aria-hidden="true" />
          </Link>
        </div>

        <ol className="grid gap-3 sm:grid-cols-2">
          {RULES.map((rule, index) => {
            const Icon = rule.icon;
            return (
              <li key={rule.id} className="rounded-2xl border border-white/15 bg-white/5 p-5 sm:p-6">
                <div className="flex items-center justify-between">
                  <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-white/10 text-primary-100">
                    <Icon size={19} aria-hidden="true" />
                  </span>
                  <span className="text-sm font-bold tabular-nums text-primary-200" dir="ltr">0{index + 1}</span>
                </div>
                <h3 className="mt-4 font-display text-lg font-extrabold">{rule.title}</h3>
                <p className="mt-2 text-base leading-arabic text-white/90">{rule.body}</p>
              </li>
            );
          })}
        </ol>
      </div>
    </section>
  );
}
