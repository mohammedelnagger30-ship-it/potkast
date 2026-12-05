import type { ReactNode } from 'react';
import { WebHeader } from './WebHeader';
import { WebFooter } from './WebFooter';
import { AudioPlayer } from '@/components/AudioPlayer';
import { useAudioPlayer } from '@/context/AudioPlayerContext';
import { useVideoPlayer } from '@/context/VideoPlayerContext';

interface WebLayoutProps {
  title: string;
  children: ReactNode;
  wide?: boolean;
}

/**
 * The website shell: a persistent horizontal navigation, a centred reading
 * column, a real footer and a floating player. Deliberately different from the
 * APK shell (fixed sidebar + bottom tabs + in-app update prompt).
 */
export function WebLayout({ title, children, wide = false }: WebLayoutProps) {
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
        className={`mx-auto w-full flex-1 px-5 pb-16 pt-8 outline-none sm:px-8 sm:pt-10 ${
          hasPlayer ? 'pb-40' : ''
        } ${wide ? 'max-w-[1600px]' : 'max-w-[1400px]'}`}
      >
        <div className="mb-8 border-b border-neutral-200 pb-6 dark:border-neutral-800">
          <p className="mb-2 text-[11px] font-extrabold uppercase tracking-[0.18em] text-primary-600 dark:text-primary-400">
            Sada · مساحتك للتطوير الذاتي
          </p>
          <h1 className="text-3xl font-extrabold tracking-tight text-neutral-900 dark:text-white sm:text-4xl">
            {title}
          </h1>
        </div>
        <div className="animate-fade-in">{children}</div>
      </main>
      <WebFooter />
      <AudioPlayer />
    </div>
  );
}
