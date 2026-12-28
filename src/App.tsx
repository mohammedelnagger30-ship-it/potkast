import { lazy, Suspense, useEffect } from 'react';
import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { App as CapacitorApp } from '@capacitor/app';
import { useAuth } from '@/context/AuthContext';
import { syncMyTimezone } from '@/lib/appDate';
import { supabase } from '@/lib/supabase';
import { isNativeApp } from '@/lib/platform';
import { ProtectedRoute } from '@/components/ProtectedRoute';
import { AdminRoute } from '@/components/AdminRoute';
import { AppLoading } from '@/components/AppLoading';
import { VideoPlayer } from '@/components/VideoPlayer';
import type { ReactNode } from 'react';
import { AudioPlayerProvider } from '@/context/AudioPlayerContext';
import { VideoPlayerProvider } from '@/context/VideoPlayerContext';
import { DownloadProvider } from '@/context/DownloadContext';
import { ProgressProvider } from '@/context/ProgressContext';
import { UpdateProvider } from '@/context/UpdateContext';
import { ErrorBoundary } from '@/components/ErrorBoundary';

// Everything that is not needed for the first paint is loaded on demand.
// This keeps the startup bundle small and the app responsive on low-end phones.
const PodcastsPage = lazy(() => import('@/pages/PodcastsPage'));
const HomePage = lazy(() => import('@/pages/HomePage'));
const LandingPage = lazy(() => import('@/pages/LandingPage'));
const AuthPage = lazy(() => import('@/pages/AuthPage'));
const OnboardingPage = lazy(() => import('@/pages/OnboardingPage'));
const PodcastDetailPage = lazy(() => import('@/pages/PodcastDetailPage'));
const HostsPage = lazy(() => import('@/pages/HostsPage'));
const HostProfilePage = lazy(() => import('@/pages/HostProfilePage'));
const MissionsPage = lazy(() => import('@/pages/MissionsPage'));
const PrivateChallengesPage = lazy(() => import('@/pages/PrivateChallengesPage'));
const ProgressPage = lazy(() => import('@/pages/ProgressPage'));
const NotificationsPage = lazy(() => import('@/pages/NotificationsPage'));
const ProfilePage = lazy(() => import('@/pages/ProfilePage'));
const SettingsPage = lazy(() => import('@/pages/SettingsPage'));
const NotificationSettingsPage = lazy(() => import('@/pages/NotificationSettingsPage'));
const JournalPage = lazy(() => import('@/pages/JournalPage'));
const LifeWheelPage = lazy(() => import('@/pages/LifeWheelPage'));
const LearningPathsPage = lazy(() => import('@/pages/LearningPathsPage'));
const LeaderboardPage = lazy(() => import('@/pages/LeaderboardPage'));
const AchievementsPage = lazy(() => import('@/pages/AchievementsPage'));
const DownloadsPage = lazy(() => import('@/pages/DownloadsPage'));
const FavoritesPage = lazy(() => import('@/pages/FavoritesPage'));
const UpdatesPage = lazy(() => import('@/pages/UpdatesPage'));
const PlayerPage = lazy(() => import('@/pages/PlayerPage'));
const ReelsPage = lazy(() => import('@/pages/ReelsPage'));
const AdminPage = lazy(() => import('@/pages/AdminPage'));
const FaqPage = lazy(() => import('@/pages/FaqPage'));
const PrivacyPage = lazy(() => import('@/pages/PrivacyPage'));
const TermsPage = lazy(() => import('@/pages/TermsPage'));
const NotFoundPage = lazy(() => import('@/pages/NotFoundPage'));

function OnboardingGuard({
  children,
  preserveReturnTo = false,
}: {
  children: ReactNode;
  preserveReturnTo?: boolean;
}) {
  const { profile, loading } = useAuth();
  const location = useLocation();

  if (loading) {
    return <AppLoading fullScreen label="جارٍ تجهيز رحلتك..." />;
  }

  if (profile && !profile.onboarded) {
    const returnTo = preserveReturnTo
      ? `${location.pathname}${location.search}`
      : undefined;
    return (
      <Suspense fallback={<AppLoading fullScreen label="جارٍ تجهيز رحلتك..." />}>
        <OnboardingPage returnTo={returnTo} />
      </Suspense>
    );
  }

  return <>{children}</>;
}

function HomeRoute() {
  const { user, loading } = useAuth();
  if (loading) return <AppLoading fullScreen label="جارٍ تجهيز صدى..." />;
  if (!user) {
    // The landing page is the public web surface on every screen size.
    // The native APK remains an app: it still opens straight into sign-in.
    return isNativeApp ? <Navigate to="/auth" replace /> : <LandingPage />;
  }
  return (
    <ProtectedRoute>
      <OnboardingGuard>
        <HomePage />
      </OnboardingGuard>
    </ProtectedRoute>
  );
}

function RouteFallback() {
  return <AppLoading label="جارٍ فتح الصفحة..." />;
}

function PlayerRoute() {
  const { user, loading } = useAuth();

  if (loading) return <AppLoading fullScreen label="جارٍ تجهيز المشغّل..." />;
  if (!user) return <PlayerPage />;
  return (
    <OnboardingGuard>
      <PlayerPage />
    </OnboardingGuard>
  );
}

function TimezoneSync() {
  const { user } = useAuth();
  const userId = user?.id;

  useEffect(() => {
    if (!userId) return;
    let cancelled = false;
    void (async () => {
      // Never write settings for a token whose account has been deleted.
      const { error } = await supabase.auth.getUser();
      if (error || cancelled) return;
      await syncMyTimezone();
    })().catch((error: unknown) => {
      if (!cancelled) console.error('Syncing timezone failed', error);
    });
    return () => {
      cancelled = true;
    };
  }, [userId]);

  return null;
}

function AndroidBackButtonHandler() {
  const location = useLocation();

  useEffect(() => {
    if (!isNativeApp) return undefined;
    const handlePromise = CapacitorApp.addListener('backButton', ({ canGoBack }) => {
      const event = new CustomEvent('sada:back-button', { cancelable: true });
      if (!window.dispatchEvent(event)) return;

      const atRoot = location.pathname === '/' || location.pathname === '/auth';
      if (!atRoot && canGoBack) {
        window.history.back();
        return;
      }
      void CapacitorApp.minimizeApp().catch(() => {
        void CapacitorApp.exitApp().catch(() => undefined);
      });
    });

    return () => {
      void handlePromise.then((handle) => handle.remove()).catch(() => undefined);
    };
  }, [location.pathname]);

  return null;
}

function AuthenticatedProviders({ children }: { children: ReactNode }) {
  return (
    <UpdateProvider>
      <DownloadProvider>
        <ProgressProvider>
          {children}
        </ProgressProvider>
      </DownloadProvider>
    </UpdateProvider>
  );
}

function App() {
  return (
    <ErrorBoundary>
    <>
    <TimezoneSync />
    <AndroidBackButtonHandler />
    <AudioPlayerProvider>
      <VideoPlayerProvider>
        <AuthenticatedProviders>
          <Suspense fallback={<RouteFallback />}>
          <Routes>
      {/* Public routes */}
      <Route path="/auth" element={<AuthPage />} />
      <Route path="/faq" element={<FaqPage />} />
      <Route path="/privacy" element={<PrivacyPage />} />
      <Route path="/terms" element={<TermsPage />} />

      {/* Protected routes */}
      <Route
        path="/onboarding"
        element={
          <ProtectedRoute>
            <Suspense fallback={<AppLoading fullScreen label="جارٍ تجهيز رحلتك..." />}>
              <OnboardingPage />
            </Suspense>
          </ProtectedRoute>
        }
      />
      {/* The website has a public home page; the APK opens straight into the app. */}
      <Route path="/" element={<HomeRoute />} />
      <Route
        path="/podcasts"
        element={<PodcastsPage />}
      />
      <Route
        path="/podcasts/:id"
        element={<PodcastDetailPage />}
      />
      {/* Public like the rest of the catalogue: watching is open to everyone,
          points are only credited to a signed-in account. */}
      <Route path="/reels" element={<ReelsPage />} />
      <Route
        path="/hosts"
        element={<HostsPage />}
      />
      <Route
        path="/hosts/:slug"
        element={<HostProfilePage />}
      />
      <Route
        path="/missions"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <MissionsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/challenges"
        element={
          <ProtectedRoute>
            <OnboardingGuard preserveReturnTo>
              <PrivateChallengesPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/progress"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <ProgressPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/downloads"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <DownloadsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/favorites"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <FavoritesPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/player"
        element={<PlayerRoute />}
      />
      <Route
        path="/notifications"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <NotificationsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/profile"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <ProfilePage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/settings"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <SettingsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      {/* APK release notes only. The website updates silently on each deploy. */}
      <Route
        path="/updates"
        element={isNativeApp ? (
          <ProtectedRoute>
            <OnboardingGuard>
              <UpdatesPage />
            </OnboardingGuard>
          </ProtectedRoute>
        ) : <Navigate to="/settings" replace />}
      />
      <Route
        path="/notifications/settings"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <NotificationSettingsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/journal"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <JournalPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/life-wheel"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <LifeWheelPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/learning-paths"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <LearningPathsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/leaderboard"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <LeaderboardPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />
      <Route
        path="/achievements"
        element={
          <ProtectedRoute>
            <OnboardingGuard>
              <AchievementsPage />
            </OnboardingGuard>
          </ProtectedRoute>
        }
      />

      {/* Admin-only — access is checked against the Supabase JWT email */}
      <Route
        path="/admin"
        element={
          <ProtectedRoute>
            <AdminRoute>
              <AdminPage />
            </AdminRoute>
          </ProtectedRoute>
        }
      />

      {/* Fallback */}
      <Route path="*" element={<NotFoundPage />} />
          </Routes>
          </Suspense>
        </AuthenticatedProviders>
        <VideoPlayer />
      </VideoPlayerProvider>
    </AudioPlayerProvider>
    </>
    </ErrorBoundary>
  );
}

export default App;
