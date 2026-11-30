import { ArrowLeft, Headphones, PenLine } from 'lucide-react';

/** Honest framing: a behaviour gap, with no unverified statistics. */
export function ProblemSection() {
  return (
    <section className="mx-auto max-w-[1280px] px-5 py-20 sm:px-8 sm:py-24">
      <div className="grid items-center gap-10 lg:grid-cols-[0.9fr_1.1fr]">
        <div>
          <p className="mb-4 text-sm font-extrabold text-primary-700 dark:text-primary-400">المشكلة التي نعرفها جميعاً</p>
          <h2 className="font-display text-3xl font-extrabold leading-tight tracking-tight text-neutral-900 dark:text-white sm:text-4xl">
            نسمع كثيراً،
            <span className="mt-1 block text-primary-700 dark:text-primary-400">ونطبّق قليلاً.</span>
          </h2>
          <p className="mt-6 max-w-xl text-lg leading-arabic text-neutral-700 dark:text-neutral-300">
            تمرّ أفكار جيدة أمامنا كل يوم. ننتهي من حلقة، ونشعر أننا تعلّمنا شيئاً، ثم يعود اليوم كما كان. الفجوة ليست في كمّ الاستماع، بل في تحويل ما سمعناه إلى خطوة صغيرة نستطيع فعلها.
          </p>
          <p className="mt-4 max-w-xl text-base leading-arabic text-neutral-600 dark:text-neutral-400">
            لا نزعم أننا نعرف كم عدد من يعاني هذا الأمر؛ لم نضع رقماً هنا لأننا لا نملك مصدراً موثقاً له.
          </p>
        </div>

        <div className="relative rounded-3xl border border-neutral-200 bg-white p-6 shadow-card dark:border-neutral-800 dark:bg-neutral-900 sm:p-8">
          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-3 rounded-2xl bg-primary-50 px-4 py-3 dark:bg-primary-900/20">
              <Headphones size={20} className="text-primary-700 dark:text-primary-400" aria-hidden="true" />
              <span className="font-bold text-neutral-900 dark:text-white">استماع</span>
            </div>
            <ArrowLeft size={22} className="text-neutral-400" aria-hidden="true" />
            <div className="flex items-center gap-3 rounded-2xl bg-accent-50 px-4 py-3 dark:bg-accent-900/20">
              <PenLine size={20} className="text-accent-700 dark:text-accent-300" aria-hidden="true" />
              <span className="font-bold text-neutral-900 dark:text-white">تطبيق</span>
            </div>
          </div>
          <div className="mt-7 rounded-2xl border border-dashed border-neutral-300 p-5 dark:border-neutral-700">
            <p className="text-sm font-extrabold text-neutral-700 dark:text-neutral-300">صدى تعمل في هذه الفجوة بالتحديد</p>
            <p className="mt-2 text-base leading-arabic text-neutral-700 dark:text-neutral-300">
              تسجّل ما استمعته فعلاً، ثم تضع أمامك مهمة صغيرة مرتبطة به، في وقت ومكان تختارهما أنت.
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}
