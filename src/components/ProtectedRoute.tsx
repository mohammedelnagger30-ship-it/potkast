import type { ReactNode } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { AppLoading } from './AppLoading';

export function ProtectedRoute({
  children,
  preserveReturnTo = false,
}: {
  children: ReactNode;
  preserveReturnTo?: boolean;
}) {
  const { session, loading } = useAuth();
  const location = useLocation();

  if (loading) {
    return <AppLoading fullScreen label="جارٍ تجهيز حسابك..." />;
  }

  if (!session) {
    const destination = preserveReturnTo
      ? `/auth?returnTo=${encodeURIComponent(`${location.pathname}${location.search}`)}`
      : '/auth';
    return <Navigate to={destination} replace />;
  }

  return <>{children}</>;
}
