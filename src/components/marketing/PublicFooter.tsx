import { Link } from 'react-router-dom';

const productLinks = [
  { label: 'كيف تعمل', to: '/#how' },
  { label: 'المزايا', to: '/#features' },
  { label: 'الاستماع المحسوب', to: '/#measured' },
  { label: 'الكتالوج', to: '/#catalog' },
];

const guideLinks = [
  { label: 'الأسئلة الشائعة', to: '/faq' },
  { label: 'سياسة الخصوصية', to: '/privacy' },
  { label: 'شروط الاستخدام', to: '/terms' },
  { label: 'تواصل', to: '/privacy#contact' },
];

/** Public footer: only links a visitor can open without signing in. */
export function PublicFooter() {
  return (
    <footer className="mt-auto border-t border-neutral-200 bg-white/70 dark:border-neutral-800 dark:bg-neutral-950/70">
      <div className="mx-auto max-w-[1280px] px-5 py-12 sm:px-8">
        <div className="grid gap-10 md:grid-cols-4">
          <div>
            <div className="flex items-center gap-2.5">
              <img src="/brand/sada-icon.svg" alt="" width={36} height={36} className="h-9 w-9" />
              <span className="font-display text-lg font-extrabold text-neutral-900 dark:text-white">صدى</span>
            </div>
            <p className="mt-3 max-w-xs text-base leading-relaxed text-neutral-700 dark:text-neutral-300">
              منصة عربية للتطوير الذاتي عبر البودكاست. نحسب الاستماع الفعلي ونحوّله إلى مهام قابلة للتطبيق.
            </p>
          </div>
          <nav aria-label="روابط المنتج">
            <h2 className="mb-3 text-base font-extrabold text-neutral-900 dark:text-white">المنصة</h2>
            <ul className="space-y-3">
              {productLinks.map((item) => (
                <li key={item.to}>
                  <Link to={item.to} className="text-base text-neutral-700 transition hover:text-primary-700 dark:text-neutral-300 dark:hover:text-primary-400">{item.label}</Link>
                </li>
              ))}
            </ul>
          </nav>
          <nav aria-label="روابط الدليل">
            <h2 className="mb-3 text-base font-extrabold text-neutral-900 dark:text-white">الدليل</h2>
            <ul className="space-y-3">
              {guideLinks.map((item) => (
                <li key={item.to}>
                  <Link to={item.to} className="text-base text-neutral-700 transition hover:text-primary-700 dark:text-neutral-300 dark:hover:text-primary-400">{item.label}</Link>
                </li>
              ))}
            </ul>
          </nav>
          <div>
            <h2 className="mb-3 text-base font-extrabold text-neutral-900 dark:text-white">شفافية الأرقام</h2>
            <p className="text-base leading-relaxed text-neutral-700 dark:text-neutral-300">
              أرقام الكتالوج تُقرأ من قاعدة البيانات عند فتح الصفحة. إن تعذّر القراءة نعرض «—» بدل رقم غير مؤكد.
            </p>
          </div>
        </div>
        <div className="mt-10 flex flex-col gap-2 border-t border-neutral-200 pt-6 text-sm text-neutral-700 dark:border-neutral-800 dark:text-neutral-400 sm:flex-row sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} صدى — Sada. جميع الحقوق محفوظة.</p>
          <p>حقوق الحلقات والصور لأصحابها الأصليين، وتُعرض عبر روابط مصادرها العامة.</p>
        </div>
      </div>
    </footer>
  );
}
