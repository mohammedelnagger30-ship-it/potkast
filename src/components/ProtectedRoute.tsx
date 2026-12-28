import type { ReactNode } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { AppLoading } from './AppLoading';

export function ProtectedRoute({
  children,
}: {
  children: ReactNode;
}) {
  const { session, loading } = useAuth();
  const location = useLocation();

  if (loading) {
    return <AppLoading fullScreen label="جارٍ تجهيز حسابك..." />;
  }

  if (!session) {
    const destination = `/auth?returnTo=${encodeURIComponent(`${location.pathname}${location.search}`)}`;
    return <Navigate to={destination} replace />;
  }

  return <>{children}</>;
}
