interface BrandMarkProps {
  size?: 'sm' | 'md';
  tagline?: boolean;
  className?: string;
}

/** One brand lockup: the existing wave mark plus the confirmed Arabic name. */
export function BrandMark({ size = 'md', tagline = false, className = '' }: BrandMarkProps) {
  const pixels = size === 'sm' ? 36 : 40;

  return (
    <span className={`inline-flex items-center gap-2.5 ${className}`}>
      <img
        src="/brand/sada-icon.svg"
        alt=""
        width={pixels}
        height={pixels}
        className={`${size === 'sm' ? 'h-9 w-9' : 'h-10 w-10'} flex-shrink-0`}
      />
      <span className="leading-tight">
        <span className="block font-display text-lg font-extrabold tracking-tight text-neutral-900 dark:text-white">صدى</span>
        {tagline && (
          <span className="block text-xs font-semibold text-neutral-500 dark:text-neutral-400">تطوير الذات بالبودكاست</span>
        )}
      </span>
    </span>
  );
}
