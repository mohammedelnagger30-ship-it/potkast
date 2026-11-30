import { PublicInfoPage } from '@/components/marketing/PublicInfoPage';

export default function TermsPage() {
  return (
    <PublicInfoPage
      title="شروط الاستخدام"
      eyebrow="دليل صدى"
      description="القواعد الأساسية لاستخدام صدى، وحقوق المحتوى، وحدود المسؤولية."
      lead="باستخدامك صدى فإنك توافق على هذه الشروط. كُتبت بلغة واضحة، وأي تعديل جوهري سيُعلن في الموقع."
    >
      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">الحساب</h2>
        <p>تستخدم بيانات دخولك أنت، وتتحمل مسؤولية الحفاظ على كلمة المرور. لا تشارك حسابك مع الآخرين، لأن تقدّمك ومهامك مرتبطان به.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">المحتوى وحقوقه</h2>
        <p>الحلقات وأغلفة البرامج وصور المقدمين مملوكة لأصحابها الأصليين أو للمنصات التي نشرتهم. توفّر صدى فهرسة وروابط إلى مصادر عامة، ولا تدّعي ملكية هذا المحتوى. إذا كنت صاحب حقّ وتريد تعديل ظهورك في الكتالوج، تواصل معنا عبر القناة الرسمية.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">الاستخدام المقبول</h2>
        <p>لا تستخدم الخدمة لإرسال إشعارات مزعجة، أو لمحاولة التلاعب بأرقام الاستماع والنقاط، أو لرفع محتوى لا تملك حق نشره. تُحتسب الإنجازات من أحداث موثّقة، وأي تلاعب يُبطلها.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">حدود المسؤولية</h2>
        <p>المحتوى متاح كما هو، وتوفّر صدى أدوات للتنظيم والتعلّم لا ضمانات طبية أو نفسية. استمرارية الخدمة وتوفر الحلقات مرهونان بمصادرها الأصلية.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">التواصل</h2>
        <p>أي استفسار حول هذه الشروط يُرسل عبر القناة الرسمية الموضحة في صفحة الخصوصية.</p>
        <p className="mt-3 rounded-xl border border-warning-200 bg-warning-50 px-4 py-3 text-sm font-semibold text-warning-800 dark:border-warning-900/40 dark:bg-warning-900/20 dark:text-warning-300">
          TODO قبل النشر: مراجعة الشروط قانونياً، وتحديد جهة الاختصاص والطريقة الرسمية للإخطار.
        </p>
      </section>
    </PublicInfoPage>
  );
}
