import { Component, type ErrorInfo, type ReactNode } from 'react';
import { AlertTriangle, RefreshCw } from 'lucide-react';

interface ErrorBoundaryProps {
  children: ReactNode;
}

interface ErrorBoundaryState {
  hasError: boolean;
}

export class ErrorBoundary extends Component<ErrorBoundaryProps, ErrorBoundaryState> {
  state: ErrorBoundaryState = { hasError: false };

  static getDerivedStateFromError(): ErrorBoundaryState {
    return { hasError: true };
  }

  componentDidCatch(error: Error, info: ErrorInfo) {
    console.error('Sada route crashed', error, info);
  }

  render() {
    if (!this.state.hasError) return this.props.children;
    return (
      <main className="flex min-h-screen items-center justify-center bg-neutral-50 px-5 text-center dark:bg-neutral-950" dir="rtl">
        <div className="max-w-md rounded-3xl border border-neutral-200 bg-white p-8 shadow-xl dark:border-neutral-800 dark:bg-neutral-900">
          <AlertTriangle className="mx-auto mb-4 text-amber-600" size={36} />
          <h1 className="text-xl font-extrabold text-neutral-900 dark:text-white">تعذّر فتح الصفحة</h1>
          <p className="mt-2 text-sm leading-7 text-neutral-600 dark:text-neutral-300">
            حدث خطأ غير متوقع، لكن بيانات حسابك لم تُحذف.
          </p>
          <button
            type="button"
            onClick={() => window.location.reload()}
            className="mt-5 inline-flex items-center gap-2 rounded-xl bg-primary-600 px-5 py-3 text-sm font-bold text-white"
          >
            <RefreshCw size={17} />
            إعادة المحاولة
          </button>
        </div>
      </main>
    );
  }
}
