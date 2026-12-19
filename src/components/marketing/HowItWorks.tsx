import { useEffect, useRef, useState } from 'react';
import { ClipboardCheck, Headphones, UserPlus } from 'lucide-react';
import { Percent } from '@/components/ui';

const STEPS = [
  {
    title: 'أنشئ حسابك',
    body: 'الاسم والبريد وكلمة المرور، ثم أربع خطوات قصيرة لاختيار اهتماماتك وهدفك. لا نطلب أكثر مما تحتاجه للبداية.',
    icon: UserPlus,
  },
  {
    title: 'استمع، ونحسب ما استمعته',
    body: 'شغّل أي حلقة من الكتالوج. يُسجّل وقت الاستماع في دفتر أحداث على الخادم، وتكتمل الحلقة عند بلوغ 90% من مدتها.',
    icon: Headphones,
  },
  {
    title: 'طبّق ما سمعته',
    body: 'اكتب لنفسك متى وأين ستنفّذ الفكرة، ثم سجّل الإثبات في مذكراتك. هكذا يتحول الاستماع إلى أثر تراه بعد أيام.',
    icon: ClipboardCheck,
  },
];

function StepPreview({ index }: { index: number }) {
  if (index === 0) {
    return (
      <div className="space-y-3" aria-hidden="true">
        <div className="rounded-xl border border-neutral-200 bg-white p-3 dark:border-neutral-700 dark:bg-neutral-800">
          <p className="mb-2 text-xs font-bold text-neutral-500 dark:text-neutral-400">الاسم</p>
          <div className="h-2.5 w-2/3 rounded-full bg-neutral-200 dark:bg-neutral-600" />
        </div>
        <div className="rounded-xl border border-neutral-200 bg-white p-3 dark:border-neutral-700 dark:bg-neutral-800">
          <p className="mb-2 text-xs font-bold text-neutral-500 dark:text-neutral-400">البريد الإلكتروني</p>
          <div className="h-2.5 w-1/2 rounded-full bg-neutral-200 dark:bg-neutral-600" />
        </div>
        <p className="text-sm font-bold text-primary-700 dark:text-primary-400">4 خطوات للاهتمامات والهدف</p>
      </div>
    );
  }

  if (index === 1) {
    return (
      <div aria-hidden="true">
        <div className="flex items-center justify-between text-sm font-bold text-neutral-700 dark:text-neutral-300">
          <span>تقدّم الحلقة</span>
          <Percent value={90} />
        </div>
        <div className="mt-3 h-3 w-full overflow-hidden rounded-full bg-neutral-200 dark:bg-neutral-700">
          <div className="h-full w-[90%] rounded-full bg-primary-600" />
        </div>
        <p className="mt-3 rounded-xl bg-primary-50 px-3 py-2 text-sm font-bold text-primary-700 dark:bg-primary-900/20 dark:text-primary-300">
          اكتملت الحلقة — أُضيف وقت الاستماع
        </p>
      </div>
    );
  }

  return (
    <div className="rounded-xl border border-neutral-200 bg-white p-4 dark:border-neutral-700 dark:bg-neutral-800" aria-hidden="true">
      <p className="text-sm font-extrabold text-neutral-900 dark:text-white">مهمة اليوم</p>
      <p className="mt-2 text-sm leading-relaxed text-neutral-700 dark:text-neutral-300">اكتب متى وأين ستنفّذ الفكرة، ثم أضف إثباتاً صغيراً.</p>
      <div className="mt-3 flex gap-2">
        <span className="rounded-lg bg-primary-100 px-2 py-1 text-xs font-bold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">متى</span>
        <span className="rounded-lg bg-primary-100 px-2 py-1 text-xs font-bold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">أين</span>
        <span className="rounded-lg bg-accent-100 px-2 py-1 text-xs font-bold text-accent-800 dark:bg-accent-900/30 dark:text-accent-300">إثبات</span>
      </div>
    </div>
  );
}

/** Scroll-driven story: one sticky preview follows the step in view. */
export function HowItWorks() {
  const [active, setActive] = useState(0);
  const stepRefs = useRef<Array<HTMLLIElement | null>>([]);

  useEffect(() => {
    const observer = new IntersectionObserver((entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          setActive(Number((entry.target as HTMLElement).dataset.step || 0));
        }
      }
    }, { rootMargin: '-35% 0px -45% 0px' });

    stepRefs.current.forEach((element) => { if (element) observer.observe(element); });
    return () => observer.disconnect();
  }, []);

  return (
    <section id="how" className="scroll-mt-24 border-y border-neutral-200 bg-white/70 py-20 dark:border-neutral-800 dark:bg-neutral-900/40 sm:py-24">
      <div className="mx-auto max-w-[1280px] px-5 sm:px-8">
        <div className="max-w-2xl">
          <p className="mb-3 text-sm font-extrabold text-primary-700 dark:text-primary-400">الطريقة</p>
          <h2 className="font-display text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">من الاستماع إلى الأثر — في ثلاث محطات</h2>
        </div>

        <div className="mt-12 grid gap-10 lg:grid-cols-[0.9fr_1.1fr] lg:gap-16">
          <div className="hidden lg:sticky lg:top-28 lg:block lg:self-start">
            <div className="rounded-3xl border border-neutral-200 bg-neutral-50 p-6 shadow-card dark:border-neutral-800 dark:bg-neutral-900 sm:p-8">
              <p className="text-sm font-extrabold text-neutral-600 dark:text-neutral-400">المحطة {active + 1} من 3</p>
              <h3 className="mt-2 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">{STEPS[active].title}</h3>
              <div key={active} className="mt-6 animate-fade-in">
                <StepPreview index={active} />
              </div>
            </div>
          </div>

          <ol className="space-y-6">
            {STEPS.map((step, index) => {
              const Icon = step.icon;
              const isActive = active === index;
              return (
                <li
                  key={step.title}
                  ref={(element) => { stepRefs.current[index] = element; }}
                  data-step={index}
                  className={`rounded-2xl border p-6 transition-colors sm:p-7 ${
                    isActive
                      ? 'border-primary-300 bg-primary-50/70 dark:border-primary-700 dark:bg-primary-900/15'
                      : 'border-neutral-200 bg-white dark:border-neutral-800 dark:bg-neutral-900'
                  }`}
                >
                  <div className="flex items-start gap-4">
                    <span className={`flex h-11 w-11 flex-shrink-0 items-center justify-center rounded-xl ${isActive ? 'bg-primary-600 text-white' : 'bg-neutral-100 text-neutral-600 dark:bg-neutral-800 dark:text-neutral-400'}`}>
                      <Icon size={20} aria-hidden="true" />
                    </span>
                    <div>
                      <p className="text-sm font-bold tabular-nums text-primary-700 dark:text-primary-400" dir="ltr">0{index + 1}</p>
                      <h3 className="mt-1 font-display text-xl font-extrabold text-neutral-900 dark:text-white">{step.title}</h3>
                      <p className="mt-2 text-base leading-arabic text-neutral-700 dark:text-neutral-300">{step.body}</p>
                    </div>
                  </div>
                  {/* On phones the sticky preview is off-screen, so show the
                      active step's preview inline where the user is reading. */}
                  {isActive && (
                    <div className="mt-5 animate-fade-in lg:hidden">
                      <StepPreview index={index} />
                    </div>
                  )}
                </li>
              );
            })}
          </ol>
        </div>
      </div>
    </section>
  );
}
