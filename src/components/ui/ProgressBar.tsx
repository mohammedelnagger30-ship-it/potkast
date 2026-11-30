import { Percent } from './Percent';

interface ProgressBarProps {
  value: number;
  max?: number;
  size?: 'sm' | 'md' | 'lg';
  variant?: 'primary' | 'accent' | 'success' | 'warning';
  showLabel?: boolean;
  className?: string;
}

const sizes = {
  sm: 'h-2',
  md: 'h-3',
  lg: 'h-4',
};

const variants = {
  primary: 'bg-primary-600',
  accent: 'bg-accent-500',
  success: 'bg-success-500',
  warning: 'bg-warning-500',
};

export function ProgressBar({
  value,
  max = 100,
  size = 'md',
  variant = 'primary',
  showLabel = false,
  className = '',
}: ProgressBarProps) {
  const percentage = Math.min(Math.max((value / max) * 100, 0), 100);

  return (
    <div className={className}>
      {showLabel && (
        <div className="flex justify-between mb-1.5">
          <span className="text-sm font-medium text-neutral-600 dark:text-neutral-400">التقدّم</span>
          <span className="text-sm font-bold text-neutral-900 dark:text-neutral-100">
            <Percent value={percentage} />
          </span>
        </div>
      )}
      <div
        className={`w-full ${sizes[size]} bg-neutral-300 dark:bg-neutral-700 rounded-full overflow-hidden`}
        role="progressbar"
        aria-label="التقدّم"
        aria-valuenow={value}
        aria-valuemin={0}
        aria-valuemax={max}
        aria-valuetext={`${Math.round(percentage)}٪`}
      >
        <div
          className={`${sizes[size]} ${variants[variant]} rounded-full transition-all duration-500 ease-out`}
          style={{ width: `${percentage}%` }}
        />
      </div>
    </div>
  );
}
