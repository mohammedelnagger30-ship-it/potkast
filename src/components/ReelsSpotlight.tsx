import { Link } from 'react-router-dom';
import { ArrowLeft, Clapperboard, Play, Sparkles, Zap } from 'lucide-react';
import { loadReelsFeed } from '@/lib/reelsFeed';
import { loadYouTubeApi } from '@/lib/youtubeApi';

let warmedReels = false;
function warmReels() {
  if (warmedReels) return;
  warmedReels = true;
  void import('@/pages/ReelsPage');
  void loadReelsFeed();
  void loadYouTubeApi().catch(() => undefined);
}

/**
 * Entry point for «ريلز صدى» — the vertical feed.
 *
 * Deliberately visual rather than another text card: three tilted "reel"
 * frames made from pure CSS (no remote images, so it can never show a broken
 * link) hint at the swipe-up experience before the user opens it.
 */
export function ReelsSpotlight({ compact = false }: { compact?: boolean }) {
  return (
    <section
      aria-labelledby="reels-spotlight-title"
      className={`relative overflow-hidden bg-neutral-950 text-white ${
        compact ? 'rounded-3xl' : 'rounded-3xl sm:rounded-[2rem]'
      }`}
    >
      <div aria-hidden="true" className="pointer-events-none absolute inset-0">
        <div className="absolute -right-20 -top-24 h-72 w-72 rounded-full bg-primary-500/25 blur-3xl" />
        <div className="absolute -bottom-28 -left-16 h-72 w-72 rounded-full bg-accent-500/20 blur-3xl" />
        <div
          className="absolute inset-0 opacity-[0.07]"
          style={{
            backgroundImage:
              'radial-gradient(circle at 1px 1px, white 1px, transparent 0)',
            backgroundSize: '22px 22px',
          }}
        />
      </div>

      <div className="relative grid items-center gap-8 px-5 py-8 sm:px-8 sm:py-10 lg:grid-cols-[1.05fr_0.95fr] lg:gap-6">
        <div className="order-2 min-w-0 lg:order-1">
          <p className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1.5 text-[11px] font-extrabold text-white/85 backdrop-blur">
            <Sparkles size={13} className="text-accent-300" />
            جديد · فيديو عمودي غامر
          </p>

          <h2
            id="reels-spotlight-title"
            className="mt-4 text-balance font-display text-2xl font-extrabold leading-[1.4] sm:text-3xl"
          >
            ريلز صدى
            <span className="mt-1 block text-lg font-bold text-white/70 sm:text-xl">
              اسحب، شاهد، واجمع النقاط.
            </span>
          </h2>

          <p className="mt-3 max-w-md text-sm leading-[1.9] text-white/65 sm:text-base">
            فيديوهات مختارة من مقدمي صدى بتجربة ملء الشاشة، مع احتساب نقاط
            الفيديو على الخادم من وقت المشاهدة الحقيقي — نقطة واحدة لكل دقيقة.
          </p>

          <div className="mt-5 flex flex-wrap items-center gap-3">
            <Link
              to="/reels"
              onMouseEnter={warmReels}
              onFocus={warmReels}
              onTouchStart={warmReels}
              className="group inline-flex min-h-11 items-center gap-2 rounded-xl bg-white px-5 py-2.5 text-sm font-extrabold text-neutral-900 shadow-lg transition hover:-translate-y-0.5 hover:shadow-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-neutral-950"
            >
              <Play size={16} fill="currentColor" />
              افتح الريلز
              <ArrowLeft
                size={16}
                className="transition-transform group-hover:-translate-x-0.5"
                aria-hidden="true"
              />
            </Link>
            <Link
              to="/hosts"
              className="inline-flex min-h-11 items-center gap-2 rounded-xl border border-white/15 bg-white/5 px-4 py-2.5 text-sm font-bold text-white/80 transition hover:bg-white/10 hover:text-white"
            >
              <Clapperboard size={16} />
              كل المقدمين
            </Link>
          </div>

          <p className="mt-4 inline-flex items-center gap-1.5 text-[11px] font-bold text-accent-200/80">
            <Zap size={12} fill="currentColor" />
            صوت فقط متاح أيضاً أثناء التصفح
          </p>
        </div>

        {/* Decorative reel frames. On a phone the compact version drops them so
            the teaser stays a short banner above today's plan. */}
        <div
          aria-hidden="true"
          className={`order-1 min-w-0 items-center justify-center gap-2 sm:gap-3 lg:order-2 lg:justify-end ${
            compact ? 'hidden sm:flex' : 'flex'
          }`}
        >
          <div className="hidden min-[360px]:block">
            <ReelFrame rotate="-rotate-6" scale="scale-90" delay="0s" accent="from-primary-500/70" />
          </div>
          <ReelFrame rotate="rotate-2" scale="scale-100" delay="0.15s" accent="from-accent-500/70" featured />
          <ReelFrame rotate="rotate-8" scale="scale-90" delay="0.3s" accent="from-primary-400/70" />
        </div>
      </div>
    </section>
  );
}

function ReelFrame({
  rotate,
  scale,
  delay,
  accent,
  featured = false,
}: {
  rotate: string;
  scale: string;
  delay: string;
  accent: string;
  featured?: boolean;
}) {
  return (
    <div
      className={`${rotate} ${scale} ${featured ? 'z-10' : ''} shrink-0 animate-fade-in-up`}
      style={{ animationDelay: delay, animationFillMode: 'both' }}
    >
      <div
        className={`relative overflow-hidden rounded-2xl border border-white/15 bg-gradient-to-b ${accent} to-neutral-900 shadow-[0_20px_60px_-20px_rgba(0,0,0,0.9)] ${
          featured ? 'h-44 w-28 sm:h-52 sm:w-32' : 'h-36 w-24 sm:h-44 sm:w-28'
        }`}
      >
        <div className="absolute inset-0 bg-gradient-to-t from-neutral-950 via-transparent to-transparent" />
        <span className="absolute left-1/2 top-1/2 flex h-9 w-9 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-full bg-white/90 text-neutral-900 shadow-lg">
          <Play size={14} fill="currentColor" className="mr-0.5" />
        </span>
        <div className="absolute inset-x-2 bottom-2 space-y-1.5">
          <span className="block h-1.5 w-3/4 rounded-full bg-white/60" />
          <span className="block h-1.5 w-1/2 rounded-full bg-white/30" />
        </div>
        <span className="absolute right-2 top-2 rounded-full bg-black/40 px-1.5 py-0.5 text-[8px] font-bold text-white/80 backdrop-blur">
          ريلز
        </span>
      </div>
    </div>
  );
}
