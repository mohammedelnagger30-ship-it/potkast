import { PublicInfoPage } from '@/components/marketing/PublicInfoPage';

export default function PrivacyPage() {
  return (
    <PublicInfoPage
      title="سياسة الخصوصية"
      eyebrow="شفافية"
      description="ما الذي تجمعه صدى، ولماذا، وكيف تتحكم فيه."
      lead="صدى تُبقي بياناتك داخل حسابك، وتستخدمها لحساب تقدّمك فقط. لا نبيع بياناتك، ولا نعرض إعلانات، ولا نستخدم طرفاً ثالثاً للتحليلات."
    >
      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">ما نجمعه</h2>
        <ul className="list-disc space-y-2 ps-6 marker:text-primary-600">
          <li>الاسم والبريد الإلكتروني عند إنشاء الحساب أو تسجيل الدخول.</li>
          <li>بيانات الاستماع: معرّف الحلقة، الثواني المُستمع إليها، وأقصى موضع وصلت إليه، ووقت اكتمال الحلقة.</li>
          <li>المهام والنقاط وسجلّ الإنجازات، والملاحظات التي تكتبها في مذكراتك.</li>
          <li>الإشعارات: لا تُرسل إشعارات متصفح إلا بعد منحك الإذن، ويمكنك إيقافها من الإعدادات.</li>
          <li>التفضيلات المحلية مثل الوضع الليلي وحجم الخط، وتُحفظ على جهازك.</li>
        </ul>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">لماذا نجمعها</h2>
        <p>لحساب وقت الاستماع الفعلي، وتحويله إلى تقدّم ومهام، ولإرسال التذكيرات التي تختارها. الخادم هو من يتحقق من صحة أحداث الاستماع قبل احتسابها؛ المتصفح وحده لا يمنح نقاطاً.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">من يصل إلى البيانات</h2>
        <p>تُخزَّن البيانات في مشروع Supabase الخاص بصدى ولا تُعرض للعموم. روابط المقدمين والمنصات الأصلية تفتح مواقع تلك الجهات، ولا تنقل إليها بيانات حسابك. أحداث القياس على صفحة الهبوط تُحفظ داخل جلسة المتصفح فقط، ولا تُرسل إلى أي طرف ثالث حالياً.</p>
      </section>

      <section>
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">تحكّمك</h2>
        <p>يمكنك تعديل إعدادات الإشعارات والمظهر، وحذف ملاحظاتك من داخل التطبيق، والابتعاد عن لوحة المتصدّرين من الإعدادات. الخدمة موجّهة للبالغين 18 عاماً فأكثر.</p>
      </section>

      <section id="contact" className="scroll-mt-24">
        <h2 className="mb-3 font-display text-2xl font-extrabold text-neutral-900 dark:text-white">طلبات الخصوصية وحذف الحساب</h2>
        <p>لطلب الوصول إلى بياناتك أو تصحيحها أو حذف الحساب بالكامل، استخدم قناة التواصل الرسمية.</p>
        <p className="mt-3 rounded-xl border border-warning-200 bg-warning-50 px-4 py-3 text-sm font-semibold text-warning-800 dark:border-warning-900/40 dark:bg-warning-900/20 dark:text-warning-300">
          TODO قبل النشر: إضافة البريد الرسمي أو نموذج التواصل، وتوفير حذف ذاتي للحساب داخل الإعدادات.
        </p>
      </section>
    </PublicInfoPage>
  );
}
