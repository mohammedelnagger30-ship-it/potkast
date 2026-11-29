import type { ReactNode } from 'react';
import { isNativeApp, isWebApp } from '@/lib/platform';

interface GateProps {
  children: ReactNode;
  fallback?: ReactNode;
}

/** Website-only surface. Never rendered inside the APK. */
export function WebOnly({ children, fallback = null }: GateProps) {
  return isWebApp ? <>{children}</> : <>{fallback}</>;
}

/** APK-only surface. Never rendered on the website. */
export function NativeOnly({ children, fallback = null }: GateProps) {
  return isNativeApp ? <>{children}</> : <>{fallback}</>;
}
