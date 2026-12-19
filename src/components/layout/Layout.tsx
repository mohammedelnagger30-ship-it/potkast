import type { ReactNode } from 'react';
import { Sidebar } from './Sidebar';
import { BottomNav } from './BottomNav';
import { Header } from './Header';
import { AudioPlayer } from '@/components/AudioPlayer';
import { NativeOnly } from '@/components/platform/FeatureGate';
import { UpdatePrompt } from '@/components/updates/UpdatePrompt';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { useVideoPlayer } from '@/context/VideoPlayerContext';
import { useAppShell } from '@/hooks/useAppShell';
import { usePageMetadata } from '@/hooks/usePageMetadata';
import { WebLayout } from './WebLayout';
import { Breadcrumb } from './Breadcrumb';

interface LayoutProps {
  title: string;
  children: ReactNode;
  /** Use the full page width (default). */
  wide?: boolean;
  /** Hides the default page title bar (use when the page renders its own hero). */
  hideHeader?: boolean;
}

export function Layout({ title, children, wide = true, hideHeader = false }: LayoutProps) {
  const { currentEpisode } = useAudioPlayer();
  const { currentVideo } = useVideoPlayer();
  const shell = useAppShell();

  usePageMetadata(title, `${title} — منصة صدى للبودكاست وتطوير الذات، بتقدّم محسوب من أحداث حقيقية.`);

  // Desktop web gets the standalone website shell. The APK and phone-sized web
  // viewports share the mobile player shell, with web-only features still gated.
  if (shell === 'desktop') return <WebLayout title={title} wide={wide} hideHeader={hideHeader}>{children}</WebLayout>;

  // A YouTube video docks the same bottom bar in "audio only" mode, so the page
  // needs the same extra room as a podcast episode.
  const hasPlayer = !!currentEpisode || !!currentVideo;

  return (
    <div className="flex min-h-screen bg-neutral-50 dark:bg-neutral-950">
      <a
        href="#app-main"
        className="sr-only focus:not-sr-only focus:fixed focus:top-4 focus:start-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white"
      >
        تخطَّ إلى المحتوى
      </a>

      {/* Desktop sidebar — hidden by CSS on phone-sized viewports */}
      <Sidebar />

      {/* Main content area */}
      <div className="flex-1 flex flex-col min-w-0">
        <Header title={title} />
        <main
          id="app-main"
          tabIndex={-1}
          className={`flex-1 px-4 py-6 lg:px-8 lg:py-8 animate-fade-in outline-none ${
            hasPlayer ? 'pb-44 lg:pb-28' : 'pb-28 lg:pb-8'
          }`}
        >
          <div className="mx-auto w-full max-w-none">
            <Breadcrumb title={title} />
            {children}
          </div>
        </main>
      </div>

      {/* Mobile bottom navigation */}
      <BottomNav />

      {/* Persistent audio player (stays across page navigation) */}
      <AudioPlayer />

      {/* Release notes belong to the APK only; the website updates silently */}
      <NativeOnly><UpdatePrompt /></NativeOnly>
    </div>
  );
}
