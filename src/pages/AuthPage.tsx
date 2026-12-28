import { useEffect, useState } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { Mail, Lock, User as UserIcon, Eye, EyeOff, Loader2, Moon, Sun, Headphones } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { useTheme } from '@/context/ThemeContext';
import { Button } from '@/components/ui';
import { BrandMark } from '@/components/BrandMark';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { trackEvent } from '@/lib/analytics';

function isAlreadyRegistered(message: string) {
  const text = message.toLowerCase();
  return text.includes('already registered')
    || text.includes('already exists')
    || text.includes('already been registered')
    || text.includes('موجود');
}

function friendlyError(message: string) {
  if (isAlreadyRegistered(message)) {
    return 'هذا الحساب موجود بالفعل. سجّل الدخول بدلاً من إنشاء حساب جديد.';
  }
  if (message.toLowerCase().includes('invalid login credentials')) {
    return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
  }
  if (message.toLowerCase().includes('email not confirmed')) {
    return 'يجب تأكيد بريدك الإلكتروني قبل تسجيل الدخول. افتح رسالة التأكيد ثم حاول مجددًا.';
  }
  if (/failed to fetch|network|timeout|load failed/i.test(message)) {
    return 'تعذّر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مرة أخرى.';
  }
  return message;
}

function getPostAuthDestination(search: string): string {
  const returnTo = new URLSearchParams(search).get('returnTo');
  if (!returnTo) return '/';
  try {
    const destination = new URL(returnTo, window.location.origin);
    if (destination.origin !== window.location.origin) {
      return '/';
    }
    const allowedPaths = new Set([
      '/missions',
      '/challenges',
      '/progress',
      '/downloads',
      '/favorites',
      '/notifications',
      '/profile',
      '/settings',
      '/notifications/settings',
      '/journal',
      '/life-wheel',
      '/learning-paths',
      '/leaderboard',
      '/achievements',
      '/admin',
      '/player',
      '/onboarding',
    ]);
    if (!allowedPaths.has(destination.pathname)) return '/';
    if (destination.pathname === '/challenges') {
      const invite = destination.searchParams.get('invite');
      if (!invite) return '/challenges';
      if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(invite)) {
        return '/';
      }
      return `/challenges?invite=${encodeURIComponent(invite)}`;
    }
    return `${destination.pathname}${destination.search}`;
  } catch {
    return '/';
  }
}

export default function AuthPage() {
  const { signIn, signUp, resetPassword, updatePassword, session } = useAuth();
  const { theme, toggleTheme } = useTheme();
  const navigate = useNavigate();
  const location = useLocation();

  const [mode, setMode] = useState<'login' | 'signup' | 'forgot' | 'reset'>(() => {
    const params = new URLSearchParams(location.search);
    if (params.get('mode') === 'reset' || location.hash.includes('type=recovery')) return 'reset';
    if (params.get('mode') === 'login') return 'login';
    return 'signup';
  });
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  usePageMetadata(
    mode === 'signup'
      ? 'إنشاء حساب'
      : mode === 'forgot'
        ? 'استعادة كلمة المرور'
        : mode === 'reset'
          ? 'تعيين كلمة مرور جديدة'
          : 'تسجيل الدخول',
    'صدى — ابدأ رحلتك في تطوير الذات مع بودكاست ومهام حقيقية.',
  );
  const postAuthDestination = getPostAuthDestination(location.search);

  useEffect(() => {
    if (!session || mode === 'reset' || !new URLSearchParams(location.search).has('returnTo')) return;
    navigate(postAuthDestination, { replace: true });
  }, [location.search, mode, navigate, postAuthDestination, session]);

  useEffect(() => {
    if (mode === 'signup') trackEvent('signup_form_view');
  }, [mode]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setNotice(null);

    const normalizedEmail = email.trim();
    if (mode === 'forgot') {
      if (!normalizedEmail) {
        setError('أدخل بريدك الإلكتروني.');
        return;
      }
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)) {
        setError('أدخل بريدًا إلكترونيًا بصيغة صحيحة، مثل name@example.com.');
        return;
      }
    } else if (mode === 'reset') {
      if (newPassword.length < 6) {
        setError('كلمة المرور الجديدة يجب أن تتكون من 6 أحرف على الأقل.');
        return;
      }
    } else {
      if (mode === 'signup' && !name.trim()) {
        setError('أدخل اسمك قبل إنشاء الحساب.');
        return;
      }
      if (!normalizedEmail) {
        setError('أدخل بريدك الإلكتروني.');
        return;
      }
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)) {
        setError('أدخل بريدًا إلكترونيًا بصيغة صحيحة، مثل name@example.com.');
        return;
      }
      if (password.length < 6) {
        setError('كلمة المرور يجب أن تتكون من 6 أحرف على الأقل.');
        return;
      }
    }

    setSubmitting(true);

    try {
      if (mode === 'forgot') {
        if (!email.trim()) {
          setError('أدخل بريدك الإلكتروني.');
          return;
        }
        const { error: resetError } = await resetPassword(normalizedEmail);
        if (resetError) setError(friendlyError(resetError));
        else setNotice('أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.');
      } else if (mode === 'reset') {
        if (newPassword.length < 6) {
          setError('كلمة المرور الجديدة يجب أن تتكون من 6 أحرف على الأقل.');
          return;
        }
        const { error: updateError } = await updatePassword(newPassword);
        if (updateError) setError(friendlyError(updateError));
        else {
          setNotice('تم تحديث كلمة المرور بنجاح.');
          setMode('login');
          setNewPassword('');
        }
      } else if (mode === 'signup') {
        if (!name.trim()) {
          setError('الرجاء إدخال الاسم');
          return;
        }
        trackEvent('signup_start');
        const { error: signUpError, needsConfirmation } = await signUp(
          normalizedEmail,
          password,
          name.trim(),
          postAuthDestination === '/' ? undefined : postAuthDestination,
        );
        if (signUpError) {
          setError(friendlyError(signUpError));
          if (isAlreadyRegistered(signUpError)) setMode('login');
        } else if (needsConfirmation) {
          setNotice(`تم إنشاء حسابك (${email}) بنجاح. افتح بريدك الإلكتروني واضغط رابط التأكيد، ثم سجّل الدخول.`);
          setMode('login');
        } else {
          // Email confirmation is off: Supabase already signed the user in.
          // Go straight into the app (OnboardingGuard handles first-time setup).
          navigate(postAuthDestination, { replace: true });
        }
      } else {
        const { error: signInError } = await signIn(normalizedEmail, password);
        if (signInError) {
          setError(friendlyError(signInError));
        } else {
          navigate(postAuthDestination, { replace: true });
        }
      }
    } catch (submitError) {
      const message = submitError instanceof Error ? submitError.message : '';
      setError(friendlyError(message || 'تعذّر تسجيل الدخول. تحقق من بياناتك واتصال الإنترنت ثم حاول مجددًا.'));
    } finally {
      setSubmitting(false);
    }
  };


  return (
    <div className="min-h-screen flex flex-col bg-gradient-to-br from-neutral-50 to-primary-50 dark:from-neutral-950 dark:to-neutral-900">
      {/* Top bar */}
      <div className="flex items-center justify-between px-6 py-4 pt-[calc(1rem+env(safe-area-inset-top))]">
        <button
          type="button"
          onClick={() => navigate('/')}
          className="flex h-11 items-center rounded-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
          aria-label="العودة إلى الصفحة الرئيسية"
        >
          <BrandMark size="sm" />
        </button>
        <button
          onClick={toggleTheme}
          className="w-11 h-11 rounded-xl flex items-center justify-center text-neutral-600 hover:bg-neutral-100 dark:text-neutral-400 dark:hover:bg-neutral-800 transition-all"
          aria-label="تبديل الوضع"
        >
          {theme === 'light' ? <Moon size={19} /> : <Sun size={19} />}
        </button>
      </div>

      {/* Auth card */}
      <main className="flex-1 flex items-center justify-center px-4 pb-[calc(3rem+env(safe-area-inset-bottom))]">
        <div className="w-full max-w-md animate-fade-in-up">
          <div className="text-center mb-8">
            <h1 className="text-2xl font-extrabold text-neutral-900 dark:text-white mb-2">
              {mode === 'signup'
                ? 'ابدأ رحلتك مع صدى'
                : mode === 'forgot'
                  ? 'استعادة كلمة المرور'
                  : mode === 'reset'
                    ? 'تعيين كلمة مرور جديدة'
                    : 'مرحباً بعودتك'}
            </h1>
            <p className="text-neutral-500 dark:text-neutral-400">
              {mode === 'signup'
                ? 'أنشئ حسابك وابدأ في تطوير ذاتك اليوم'
                : mode === 'forgot'
                  ? 'سنرسل إليك رابطًا آمنًا لإعادة التعيين'
                  : mode === 'reset'
                    ? 'اختر كلمة مرور قوية للحساب'
                    : 'سجّل الدخول لمتابعة تقدّمك'}
            </p>
          </div>

          <div className="card-base p-6 lg:p-8">
            {/* Form */}
            <form onSubmit={handleSubmit} noValidate className="space-y-4">
              {mode === 'signup' && (
                <div>
                  <label htmlFor="auth-name" className="block text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-1.5">
                    الاسم
                  </label>
                  <div className="relative">
                    <UserIcon size={18} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
                    <input
                      id="auth-name"
                      type="text"
                      value={name}
                      onChange={(e) => setName(e.target.value)}
                      placeholder="أدخل اسمك"
                      className="w-full pr-11 pl-4 py-3 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20 transition-all"
                      disabled={submitting}
                      aria-required="true"
                      aria-invalid={!!error}
                      aria-describedby={error ? 'auth-form-error' : undefined}
                    />
                  </div>
                </div>
              )}

              {mode !== 'reset' && <div>
                <label htmlFor="auth-email" className="block text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-1.5">
                  البريد الإلكتروني
                </label>
                <div className="relative">
                  <Mail size={18} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
                  <input
                    id="auth-email"
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    placeholder="example@email.com"
                    required
                    className="w-full pr-11 pl-4 py-3 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20 transition-all"
                    disabled={submitting}
                    dir="ltr"
                    autoComplete="email"
                    aria-required="true"
                    aria-invalid={!!error}
                    aria-describedby={error ? 'auth-form-error' : undefined}
                  />
                </div>
              </div>}

              {mode === 'reset' ? (
                <div>
                  <label htmlFor="auth-new-password" className="block text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-1.5">
                    كلمة المرور الجديدة
                  </label>
                  <input
                    id="auth-new-password"
                    type="password"
                    value={newPassword}
                    onChange={(e) => setNewPassword(e.target.value)}
                    placeholder="••••••••"
                    required
                    minLength={6}
                    className="w-full px-4 py-3 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20"
                    disabled={submitting}
                    dir="ltr"
                    autoComplete="new-password"
                    aria-required="true"
                    aria-invalid={!!error}
                    aria-describedby={error ? 'auth-form-error' : undefined}
                  />
                </div>
              ) : mode !== 'forgot' && <div>
                <label htmlFor="auth-password" className="block text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-1.5">
                  كلمة المرور
                </label>
                <div className="relative">
                  <Lock size={18} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
                  <input
                    id="auth-password"
                    type={showPassword ? 'text' : 'password'}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="••••••••"
                    required
                    minLength={6}
                    className="w-full pr-11 pl-11 py-3 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20 transition-all"
                    disabled={submitting}
                    dir="ltr"
                    autoComplete={mode === 'signup' ? 'new-password' : 'current-password'}
                    aria-required="true"
                    aria-invalid={!!error}
                    aria-describedby={error ? 'auth-form-error' : undefined}
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword(!showPassword)}
                    aria-label={showPassword ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'}
                    className="absolute left-1.5 top-1/2 flex h-11 w-11 -translate-y-1/2 items-center justify-center text-neutral-500 dark:text-neutral-400 hover:text-neutral-600 dark:hover:text-neutral-300"
                  >
                    {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                  </button>
                </div>
              </div>}

              {notice && (
                <div role="status" aria-live="polite" className="px-4 py-3 rounded-xl bg-primary-50 dark:bg-primary-900/20 text-primary-700 dark:text-primary-300 text-sm font-medium leading-relaxed">
                  {notice}
                </div>
              )}

              {error && (
                <div id="auth-form-error" role="alert" aria-live="assertive" className="px-4 py-3 rounded-xl bg-error-50 dark:bg-error-900/20 text-error-600 dark:text-error-400 text-sm font-medium">
                  {error}
                </div>
              )}

              <Button type="submit" fullWidth size="lg" disabled={submitting}>
                {submitting ? (
                  <Loader2 size={20} className="animate-spin" />
                ) : mode === 'forgot' ? (
                  'إرسال رابط الاستعادة'
                ) : mode === 'reset' ? (
                  'تحديث كلمة المرور'
                ) : mode === 'signup' ? (
                  'إنشاء حساب'
                ) : (
                  'تسجيل الدخول'
                )}
              </Button>
            </form>

            {mode === 'login' && (
              <button
                type="button"
                onClick={() => {
                  setMode('forgot');
                  setError(null);
                  setNotice(null);
                }}
                className="mt-4 w-full text-center text-sm font-bold text-primary-600 hover:underline dark:text-primary-400"
              >
                نسيت كلمة المرور؟
              </button>
            )}
            {mode === 'forgot' || mode === 'reset' ? (
              <button
                type="button"
                onClick={() => {
                  setMode('login');
                  setError(null);
                  setNotice(null);
                }}
                className="mt-6 w-full text-center text-sm font-bold text-primary-600 hover:underline dark:text-primary-400"
              >
                العودة لتسجيل الدخول
              </button>
            ) : (
              <p className="text-center text-sm text-neutral-500 dark:text-neutral-400 mt-6">
                {mode === 'signup' ? 'لديك حساب بالفعل؟' : 'ليس لديك حساب؟'}{' '}
                <button
                  onClick={() => {
                    setMode(mode === 'signup' ? 'login' : 'signup');
                    setError(null);
                    setNotice(null);
                  }}
                  className="font-bold text-primary-600 dark:text-primary-400 hover:underline"
                >
                  {mode === 'signup' ? 'سجّل الدخول' : 'أنشئ حساباً'}
                </button>
              </p>
            )}
          </div>

          <div className="mt-5 text-center">
            <Link
              to="/podcasts"
              className="inline-flex items-center justify-center gap-2 rounded-xl px-4 py-2.5 text-sm font-bold text-neutral-600 hover:bg-white/70 hover:text-primary-700 dark:text-neutral-300 dark:hover:bg-neutral-800/70 transition-colors"
            >
              <Headphones size={16} />
              أو تصفّح البودكاست واستمع مجاناً بدون حساب
            </Link>
          </div>
        </div>
      </main>
    </div>
  );
}
