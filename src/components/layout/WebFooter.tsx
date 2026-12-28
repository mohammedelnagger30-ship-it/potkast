import { Link } from 'react-router-dom';
import { BrandMark } from '@/components/BrandMark';

const explore = [
  { label: 'البودكاست', to: '/podcasts' },
  { label: 'المقدمون والخبراء', to: '/hosts' },
  { label: 'ريلز صدى', to: '/reels' },
  { label: 'لوحة المتصدّرين', to: '/leaderboard' },
];

const account = [
  { label: 'ابدأ مجاناً', to: '/auth?mode=signup' },
  { label: 'تسجيل الدخول', to: '/auth?mode=login' },
  { label: 'الأسئلة الشائعة', to: '/faq' },
  { label: 'الخصوصية', to: '/privacy' },
];

export function WebFooter() {
  return (
    <footer className="mt-auto border-t border-neutral-200 bg-white/60 dark:border-neutral-800 dark:bg-neutral-950/60">
      <div className="mx-auto w-full max-w-none px-4 py-12 sm:px-6 lg:px-8">
        <div className="grid gap-10 md:grid-cols-4">
          <div>
            <div className="flex items-center gap-2.5">
              <BrandMark size="sm" />
            </div>
            <p className="mt-3 max-w-xs text-sm leading-relaxed text-neutral-500 dark:text-neutral-400">
              منصة عربية للبودكاست وتطوير الذات. استماعك ومهامك وتقدّمك محسوبة من أحداث حقيقية، وليس أرقاماً تقديرية.
            </p>
          </div>
          <nav aria-label="روابط الاستكشاف">
            <h2 className="mb-3 text-sm font-extrabold text-neutral-900 dark:text-white">استكشف</h2>
            <ul className="space-y-2.5">
              {explore.map((item) => (
                <li key={item.to}>
                  <Link to={item.to} className="text-sm text-neutral-500 transition hover:text-primary-600 dark:text-neutral-400 dark:hover:text-primary-400">{item.label}</Link>
                </li>
              ))}
            </ul>
          </nav>
          <nav aria-label="روابط الحساب">
            <h2 className="mb-3 text-sm font-extrabold text-neutral-900 dark:text-white">حسابك وروابط</h2>
            <ul className="space-y-2.5">
              {account.map((item) => (
                <li key={item.to}>
                  <Link to={item.to} className="text-sm text-neutral-500 transition hover:text-primary-600 dark:text-neutral-400 dark:hover:text-primary-400">{item.label}</Link>
                </li>
              ))}
            </ul>
          </nav>
          <div>
            <h2 className="mb-3 text-sm font-extrabold text-neutral-900 dark:text-white">شفافية الأرقام</h2>
            <p className="text-sm leading-relaxed text-neutral-500 dark:text-neutral-400">
              المتصدّرين يُحتسبون من نقاط الخبرة المسجّلة فعلياً. متابعة المقدمين تظهر فقط حين تكون من مصدر عام موثّق ومسمّى.
            </p>
            <div className="mt-3 flex flex-wrap gap-3">
              <Link to="/leaderboard" className="inline-block text-sm font-bold text-primary-600 hover:underline dark:text-primary-400">
                اطّلع على لوحة المتصدّرين
              </Link>
              <Link to="/terms" className="inline-block text-sm font-bold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 dark:hover:text-primary-400">
                الشروط
              </Link>
            </div>
          </div>
        </div>
        <div className="mt-10 flex flex-col gap-2 border-t border-neutral-200 pt-6 text-xs text-neutral-500 dark:text-neutral-400 dark:border-neutral-800 sm:flex-row sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} صدى — Sada. جميع الحقوق محفوظة.</p>
          <p>البيانات المعروضة من سجلات استماع ومهام حقيقية.</p>
        </div>
      </div>
    </footer>
  );
}
