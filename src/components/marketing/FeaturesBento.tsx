import { BellRing, CheckCircle2, Clock3, Headphones, ListChecks, Trophy } from 'lucide-react';
import { Percent } from '@/components/ui';

/** Four capabilities at four visual weights — no four identical white cards. */
export function FeaturesBento() {
  return (
    <section id="features" className="mx-auto max-w-[1280px] scroll-mt-24 px-5 py-20 sm:px-8 sm:py-24">
      <div className="mb-10 max-w-2xl">
        <p className="mb-3 text-sm font-extrabold text-primary-700 dark:text-primary-400">المزايا</p>
        <h2 className="font-display text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">أدوات صغيرة، أثر يمكن رؤيته</h2>
        <p className="mt-3 text-base leading-arabic text-neutral-700 dark:text-neutral-300">
          كل ميزة هنا مبنية على حدث حقيقي في حسابك: استماع، مهمة، إنجاز، أو تذكير اخترته أنت.
        </p>
      </div>

      <div className="grid gap-4 lg:grid-cols-4">
        {/* Notifications — the largest tile */}
        <article className="rounded-3xl border border-primary-200 bg-gradient-to-bl from-primary-50 to-white p-6 shadow-card transition duration-300 hover:-translate-y-0.5 hover:shadow-card-hover dark:border-primary-900 dark:from-primary-950/40 dark:to-neutral-900 sm:p-8 lg:col-span-2 lg:row-span-2">
          <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-primary-600 text-white">
            <BellRing size={22} aria-hidden="true" />
          </span>
          <h3 className="mt-6 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">إشعارات تصل فعلاً</h3>
          <p className="mt-3 max-w-md text-base leading-arabic text-neutral-700 dark:text-neutral-300">
            تنبيهات المتصفح والتطبيق مبنية على أحداث حقيقية، وتفتح الصفحة التي يمكنك أن تتحرك فيها مباشرة.
          </p>
          <div className="mt-7 rounded-2xl border border-neutral-200 bg-white p-4 shadow-card dark:border-neutral-700 dark:bg-neutral-800" aria-hidden="true">
            <div className="flex items-center gap-3">
              <img src="/brand/sada-icon.svg" alt="" width={32} height={32} className="h-8 w-8" />
              <p className="text-sm font-extrabold text-neutral-900 dark:text-white">صدى</p>
              <span className="text-xs text-neutral-500 dark:text-neutral-400">الآن</span>
            </div>
            <p className="mt-3 font-display text-base font-extrabold text-neutral-900 dark:text-white">تذكير: مهامك اليومية</p>
            <p className="mt-1 text-sm text-neutral-700 dark:text-neutral-300">افتح الإشعار لتنتقل إلى صفحة المهام.</p>
          </div>
          <p className="mt-4 text-sm text-neutral-600 dark:text-neutral-400">نص التذكير مأخوذ من نصوص الإشعارات المستخدمة في التطبيق.</p>
        </article>

        {/* Leaderboard */}
        <article className="rounded-3xl border border-neutral-200 bg-white p-6 shadow-card transition duration-300 hover:-translate-y-0.5 hover:shadow-card-hover dark:border-neutral-800 dark:bg-neutral-900 sm:p-7 lg:col-span-2">
          <div className="flex items-start justify-between gap-4">
            <div>
              <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-accent-100 text-accent-800 dark:bg-accent-900/30 dark:text-accent-300">
                <Trophy size={20} aria-hidden="true" />
              </span>
              <h3 className="mt-4 font-display text-xl font-extrabold text-neutral-900 dark:text-white">ترتيب من نقاط حقيقية فقط</h3>
            </div>
          </div>
          <p className="mt-2 text-base leading-arabic text-neutral-700 dark:text-neutral-300">الترتيب من نقاط مسجّلة، والأسبوعي من آخر سبعة أيام.</p>
          <div className="mt-5 space-y-2" aria-hidden="true">
            <div className="flex items-center justify-between rounded-xl bg-neutral-50 px-4 py-2.5 dark:bg-neutral-800/70">
              <span className="text-sm font-bold text-neutral-700 dark:text-neutral-300">1 — مشارك</span>
              <span className="text-sm font-bold text-primary-700 dark:text-primary-400">نقاط من أحداث</span>
            </div>
            <div className="flex items-center justify-between rounded-xl bg-neutral-50 px-4 py-2.5 dark:bg-neutral-800/70">
              <span className="text-sm font-bold text-neutral-700 dark:text-neutral-300">2 — مشارك</span>
              <span className="text-sm font-bold text-primary-700 dark:text-primary-400">نقاط من أحداث</span>
            </div>
          </div>
        </article>

        {/* Mission with proof */}
        <article className="rounded-3xl border border-neutral-200 bg-white p-6 shadow-card transition duration-300 hover:-translate-y-0.5 hover:shadow-card-hover dark:border-neutral-800 dark:bg-neutral-900 lg:col-span-1">
          <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
            <ListChecks size={20} aria-hidden="true" />
          </span>
          <h3 className="mt-4 font-display text-lg font-extrabold text-neutral-900 dark:text-white">مهمة بإثبات</h3>
          <p className="mt-2 text-base leading-arabic text-neutral-700 dark:text-neutral-300">خطوة صغيرة مرتبطة بما سمعته، لا مجرد ضغط زر.</p>
          <div className="mt-5 flex flex-wrap gap-2" aria-hidden="true">
            <span className="rounded-lg bg-primary-50 px-2.5 py-1 text-sm font-bold text-primary-700 dark:bg-primary-900/20 dark:text-primary-300">متى</span>
            <span className="rounded-lg bg-primary-50 px-2.5 py-1 text-sm font-bold text-primary-700 dark:bg-primary-900/20 dark:text-primary-300">أين</span>
            <span className="rounded-lg bg-accent-100 px-2.5 py-1 text-sm font-bold text-accent-800 dark:bg-accent-900/30 dark:text-accent-300">إثبات</span>
          </div>
        </article>

        {/* Listening log */}
        <article className="rounded-3xl border border-neutral-200 bg-white p-6 shadow-card transition duration-300 hover:-translate-y-0.5 hover:shadow-card-hover dark:border-neutral-800 dark:bg-neutral-900 lg:col-span-1">
          <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-100 text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
            <Headphones size={20} aria-hidden="true" />
          </span>
          <h3 className="mt-4 font-display text-lg font-extrabold text-neutral-900 dark:text-white">سجل استماع مفهوم</h3>
          <p className="mt-2 text-base leading-arabic text-neutral-700 dark:text-neutral-300">ترى أين وصلت، ومتى اكتملت الحلقة.</p>
          <div className="mt-5 space-y-3" aria-hidden="true">
            <div className="flex items-center gap-2 text-sm font-bold text-neutral-700 dark:text-neutral-300">
              <CheckCircle2 size={16} className="text-success-600" />
              <span>مكتملة</span>
              <span className="ms-auto"><Percent value={90} />+</span>
            </div>
            <div className="flex items-center gap-2 text-sm font-bold text-neutral-700 dark:text-neutral-300">
              <Clock3 size={16} className="text-accent-700 dark:text-accent-300" />
              <span>قيد الاستماع</span>
              <span className="ms-auto text-neutral-500 dark:text-neutral-400">موضع محفوظ</span>
            </div>
          </div>
        </article>
      </div>
    </section>
  );
}
