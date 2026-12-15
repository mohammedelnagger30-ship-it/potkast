import { useEffect, useState } from 'react';
import { useMediaQuery } from './useMediaQuery';

/** Lightweight number animation; unknown values stay as null (shown as «—»). */
export function useCountUp(value: number | null, duration = 850): number | null {
  const reducedMotion = useMediaQuery('(prefers-reduced-motion: reduce)');
  const [shown, setShown] = useState<number | null>(value === null ? null : 0);

  useEffect(() => {
    if (value === null || reducedMotion) {
      setShown(value);
      return;
    }

    let frame = 0;
    let startedAt: number | null = null;
    const tick = (time: number) => {
      if (startedAt === null) startedAt = time;
      const ratio = Math.min(1, (time - startedAt) / duration);
      setShown(Math.round(value * ratio));
      if (ratio < 1) frame = window.requestAnimationFrame(tick);
    };
    frame = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(frame);
  }, [value, duration, reducedMotion]);

  return shown;
}
