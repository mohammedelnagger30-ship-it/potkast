import type { HTMLAttributes, ReactNode } from 'react';

interface CardProps extends HTMLAttributes<HTMLDivElement> {
  hover?: boolean;
  children: ReactNode;
}

export function Card({ hover = false, className = '', children, ...props }: CardProps) {
  return (
    <div
      className={`card-base p-5 min-w-0 ${hover ? 'card-hover' : ''} ${className}`}
      {...props}
    >
      {children}
    </div>
  );
}

export function CardHeader({
  title,
  subtitle,
  action,
  as: Heading = 'h2',
}: {
  title: string;
  subtitle?: string;
  action?: ReactNode;
  as?: 'h2' | 'h3' | 'h4';
}) {
  return (
    <div className="flex flex-wrap items-start justify-between gap-2 mb-4">
      <div className="min-w-0 flex-1">
        <Heading className="text-lg font-bold text-neutral-900 dark:text-neutral-100 break-words">{title}</Heading>
        {subtitle && (
          <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5 break-words">{subtitle}</p>
        )}
      </div>
      {action && <div className="shrink-0">{action}</div>}
    </div>
  );
}
