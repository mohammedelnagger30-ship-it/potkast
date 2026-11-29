import { Link } from 'react-router-dom';
import { Sparkles } from 'lucide-react';

const explore = [
  { label: 'البودكاست', to: '/podcasts' },
  { label: 'المقدمون والخبراء', to: '/hosts' },
  { label: 'المهام اليومية', to: '/missions' },
  { label: 'لوحة المتصدّرين', to: '/leaderboard' },
];

const account = [
  { label: 'تقدّمي', to: '/progress' },
  { label: 'مذكراتي', to: '/journal' },
  { label: 'عجلة الحياة', to: '/life-wheel' },
  { label: 'مسارات التعلّم', to: '/learning-paths' },
];

export function WebFooter() {
  return (
    <footer className="mt-auto border-t border-neutral-200 bg-white/60 dark:border-neutral-800 dark:bg-neutral-950/60">
      <div className="mx-auto max-w-[1400px] px-5 py-12 sm:px-8">
        <div className="grid gap-10 md:grid-cols-4">
          <div>
            <div className="flex items-center gap-2.5">
              <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-primary-600 text-white">
                <Sparkles size={19} />
              </span>
              <span className="text-lg font-extrabold text-neutral-900 dark:text-white">Sada</span>
            </div>
            <p className="mt-3 max-w-xs text-sm leading-relaxed text-neutral-500 dark:text-neutral-400">
              منصة عربية للبودكاست وتطوير الذات. استماعك ومهامك وتقدّمك محسوبة من أحداث حقيقية، مش أرقام تقديرية.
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
            <h2 className="mb-3 text-sm font-extrabold text-neutral-900 dark:text-white">رحلتك</h2>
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
            <Link to="/leaderboard" className="mt-3 inline-block text-sm font-bold text-primary-600 hover:underline dark:text-primary-400">
              اطّلع على لوحة المتصدّرين
            </Link>
          </div>
        </div>
        <div className="mt-10 flex flex-col gap-2 border-t border-neutral-200 pt-6 text-xs text-neutral-400 dark:border-neutral-800 sm:flex-row sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} Sada — تجربة ويب مستقلة عن تطبيق الأندرويد.</p>
          <p>البيانات المعروضة من سجلات استماع ومهام حقيقية.</p>
        </div>
      </div>
    </footer>
  );
}
