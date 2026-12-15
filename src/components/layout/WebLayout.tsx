import type { ReactNode } from 'react';
import { WebHeader } from './WebHeader';
import { WebFooter } from './WebFooter';
import { AudioPlayer } from '@/components/AudioPlayer';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { useVideoPlayer } from '@/context/VideoPlayerContext';
import { Breadcrumb } from './Breadcrumb';

interface WebLayoutProps {
  title: string;
  children: ReactNode;
  wide?: boolean;
  /** Hides the default page title bar (use when the page renders its own hero). */
  hideHeader?: boolean;
}

/**
 * The website shell: a persistent horizontal navigation, a centred reading
 * column, a real footer and a floating player. Deliberately different from the
 * APK shell (fixed sidebar + bottom tabs + in-app update prompt).
 */
export function WebLayout({ title, children, wide = true, hideHeader = false }: WebLayoutProps) {
  const { currentEpisode } = useAudioPlayer();
  const { currentVideo } = useVideoPlayer();
  const hasPlayer = !!currentEpisode || !!currentVideo;

  return (
    <div className="flex min-h-screen flex-col bg-neutral-50 dark:bg-neutral-950">
      <a
        href="#web-main"
        className="sr-only focus:not-sr-only focus:fixed focus:right-4 focus:top-4 focus:z-[100] focus:rounded-xl focus:bg-primary-600 focus:px-4 focus:py-2 focus:text-sm focus:font-bold focus:text-white"
      >
        تخطَّ إلى المحتوى
      </a>
      <WebHeader />
      <main
        id="web-main"
        tabIndex={-1}
        className={`mx-auto w-full ${wide ? 'max-w-[1440px]' : 'max-w-[1280px]'} flex-1 px-4 pb-16 pt-6 outline-none sm:px-6 lg:px-8 sm:pt-8 ${
          hasPlayer ? 'pb-40' : ''
        }`}
      >
        <Breadcrumb title={title} />
        {!hideHeader && (
          <div className="mb-8 border-b border-neutral-200 pb-6 dark:border-neutral-800">
            <h1 className="text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">
              {title}
            </h1>
          </div>
        )}
        <div className="animate-fade-in">{children}</div>
      </main>
      <WebFooter />
      <AudioPlayer />
    </div>
  );
}
