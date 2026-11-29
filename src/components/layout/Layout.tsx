import type { ReactNode } from 'react';
import { Sidebar } from './Sidebar';
import { BottomNav } from './BottomNav';
import { Header } from './Header';
import { AudioPlayer } from '@/components/AudioPlayer';
import { UpdatePrompt } from '@/components/updates/UpdatePrompt';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { isWebApp } from '@/lib/platform';
import { WebLayout } from './WebLayout';

interface LayoutProps {
  title: string;
  children: ReactNode;
  /** Dashboards need the full width; reading pages stay comfortably narrow. */
  wide?: boolean;
}

export function Layout({ title, children, wide = false }: LayoutProps) {
  const { currentEpisode } = useAudioPlayer();

  // One page contract, two shells. The website gets a desktop-first layout;
  // the APK keeps the mobile shell it was designed for.
  if (isWebApp) return <WebLayout title={title} wide={wide}>{children}</WebLayout>;

  const hasPlayer = !!currentEpisode;

  return (
    <div className="flex min-h-screen bg-neutral-50 dark:bg-neutral-950">
      {/* Desktop sidebar */}
      <Sidebar />

      {/* Main content area */}
      <div className="flex-1 flex flex-col min-w-0">
        <Header title={title} />
        <main
          className={`flex-1 px-4 py-6 lg:px-8 lg:py-8 animate-fade-in ${
            hasPlayer ? 'pb-44 lg:pb-28' : 'pb-28 lg:pb-8'
          }`}
        >
          <div className={wide ? 'max-w-[1400px] mx-auto w-full' : 'max-w-5xl mx-auto w-full'}>{children}</div>
        </main>
      </div>

      {/* Mobile bottom navigation */}
      <BottomNav />

      {/* Persistent audio player (stays across page navigation) */}
      <AudioPlayer />

      {/* One-time prompt when a newer release is published */}
      <UpdatePrompt />
    </div>
  );
}
