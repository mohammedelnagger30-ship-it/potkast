import { useEffect, useState, type ImgHTMLAttributes } from 'react';
import { optimizedImageUrl, optimizedImageSrcSet, type ImageAspect } from '@/lib/imageUrls';

interface OptimizedImageProps extends Omit<ImgHTMLAttributes<HTMLImageElement>, 'src' | 'srcSet'> {
  src?: string | null;
  fallbackSrc?: string | null;
  /** Rendered width in CSS pixels. The 2x candidate is generated automatically. */
  width?: number;
  /** Explicit intrinsic height (CSS px) to reserve layout and reduce CLS. */
  height?: number;
  aspect?: ImageAspect;
  priority?: boolean;
  sizes?: string;
}

function inferHeight(width: number, aspect: ImageAspect, explicit?: number): number | undefined {
  if (typeof explicit === 'number') return explicit;
  if (aspect === 'square') return width;
  if (aspect === 'wide') return Math.round((width * 9) / 16);
  return undefined;
}

/**
 * <img> that requests a small, cacheable artwork variant and falls back to the
 * original URL if the proxy is unavailable. Every remote image in lists uses
 * this so opening a page no longer downloads multi-megabyte feed artwork.
 */
export function OptimizedImage({
  src,
  fallbackSrc,
  width = 400,
  height,
  aspect = 'square',
  priority = false,
  sizes = '(max-width: 640px) 45vw, 220px',
  loading,
  fetchPriority,
  onError,
  style,
  ...rest
}: OptimizedImageProps) {
  const [current, setCurrent] = useState(() => optimizedImageUrl(src, width, aspect));
  const [usedFallback, setUsedFallback] = useState(false);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    setCurrent(optimizedImageUrl(src, width, aspect));
    setUsedFallback(false);
    setFailed(false);
  }, [src, width, aspect]);

  if (failed || !current) return null;

  const intrinsicHeight = inferHeight(width, aspect, height);

  return (
    <img
      {...rest}
      src={current}
      srcSet={optimizedImageSrcSet(src, width, aspect)}
      sizes={sizes}
      width={width}
      height={intrinsicHeight}
      loading={loading ?? (priority ? 'eager' : 'lazy')}
      decoding="async"
      // @ts-expect-error -- fetchpriority is valid in modern browsers but not
      // yet in React's ImgHTMLAttributes typing.
      fetchpriority={fetchPriority ?? (priority ? 'high' : 'low')}
      onError={(event) => {
        // A proxy/CDN failure should not blank out artwork the original host
        // can still serve. Fall back to the original once, then to a real
        // podcast-cover fallback when that is provided.
        if (!usedFallback) {
          setUsedFallback(true);
          setCurrent((fallbackSrc || src || '').trim());
          return;
        }
        if (fallbackSrc) {
          const next = fallbackSrc.trim();
          if (next && next !== current) {
            setCurrent(next);
            return;
          }
        }
        setFailed(true);
        onError?.(event);
      }}
      style={style}
    />
  );
}
