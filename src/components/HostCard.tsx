import { Link } from 'react-router-dom';
import { BadgeCheck } from 'lucide-react';
import { OptimizedImage } from '@/components/OptimizedImage';
import { hostCoverUrl, hostPhotoUrl } from '@/lib/hostPhotos';
import type { Host } from '@/types/podcast';

interface HostCardProps {
  host: Host;
  compact?: boolean;
  badge?: string;
  followerLabel?: string;
  followerSource?: string;
  showVerifiedBadge?: boolean;
  className?: string;
  priority?: boolean;
}

export function HostCard({
  host,
  compact = false,
  badge,
  followerLabel,
  followerSource,
  showVerifiedBadge = true,
  className = '',
  priority = false,
}: HostCardProps) {
  const name = host.name_ar;
  const title = host.title_ar ? `${host.title_ar} ${name}` : name;
  const photoUrl = hostPhotoUrl(host);
  const coverFallback = hostCoverUrl(host);

  if (compact) {
    return (
      <Link to={`/hosts/${host.slug}`} className={`w-36 flex-shrink-0 group text-center sm:w-40 ${className}`}>
        <div className="relative mx-auto mb-2 h-28 w-28 sm:h-32 sm:w-32">
          <div className="w-full h-full rounded-full p-[3px] bg-gradient-to-br from-primary-500 to-accent-500 group-hover:scale-105 transition-transform duration-300">
            <div className="relative w-full h-full rounded-full overflow-hidden bg-neutral-200 dark:bg-neutral-800">
              <div className="absolute inset-0 flex items-center justify-center bg-gradient-to-br from-primary-100 to-accent-100 text-primary-700 dark:from-primary-900/50 dark:to-accent-900/40 dark:text-primary-200 text-2xl font-extrabold" aria-hidden="true">
                {name.charAt(0)}
              </div>
              {photoUrl ? (
                <OptimizedImage
                  src={photoUrl}
                  fallbackSrc={coverFallback}
                  alt={name}
                  width={160}
                priority={priority}
                sizes="160px"
                  className="relative w-full h-full object-cover"
                />
              ) : (
                <div className="w-full h-full flex items-center justify-center text-2xl font-extrabold text-primary-600">
                  {name.charAt(0)}
                </div>
              )}
            </div>
          </div>
          {host.is_verified && showVerifiedBadge && (
            <span className="absolute bottom-1 left-1 w-6 h-6 rounded-full bg-primary-600 text-white flex items-center justify-center border-2 border-white dark:border-neutral-900">
              <BadgeCheck size={13} />
            </span>
          )}
        </div>
        <p className="min-h-[2.75rem] text-sm font-bold leading-snug text-neutral-900 dark:text-white line-clamp-2">{name}</p>
        {host.specialty_ar && (
          <p className="text-sm leading-snug text-neutral-500 dark:text-neutral-400 line-clamp-2">{host.specialty_ar}</p>
        )}
      </Link>
    );
  }

  return (
    <Link
      to={`/hosts/${host.slug}`}
      className={`card-base p-6 card-hover group flex h-full flex-col items-center text-center animate-fade-in-up ${className}`}
    >
      <div className="relative mb-4">
        <div className="w-24 h-24 rounded-full p-[3px] bg-gradient-to-br from-primary-500 to-accent-500 shadow-[0_10px_30px_-14px_rgba(15,118,110,0.55)] group-hover:scale-105 transition-transform duration-300">
          <div className="relative w-full h-full rounded-full overflow-hidden bg-neutral-200 dark:bg-neutral-800">
            <div className="absolute inset-0 flex items-center justify-center bg-gradient-to-br from-primary-100 to-accent-100 text-primary-700 dark:from-primary-900/50 dark:to-accent-900/40 dark:text-primary-200 text-2xl font-extrabold" aria-hidden="true">
              {name.charAt(0)}
            </div>
            {photoUrl ? (
              <OptimizedImage
                src={photoUrl}
                fallbackSrc={coverFallback}
                alt={name}
                width={160}
                priority={priority}
                sizes="160px"
                className="relative w-full h-full object-cover"
              />
            ) : (
              <div className="w-full h-full flex items-center justify-center text-2xl font-extrabold text-primary-600">
                {name.charAt(0)}
              </div>
            )}
          </div>
        </div>
        {host.is_verified && showVerifiedBadge && (
          <span className="absolute bottom-0 left-0 w-6 h-6 rounded-full bg-primary-600 text-white flex items-center justify-center border-2 border-white dark:border-neutral-900">
            <BadgeCheck size={13} />
          </span>
        )}
      </div>

      <h3 className="font-bold leading-snug text-neutral-900 dark:text-white line-clamp-2">{title}</h3>
      {host.specialty_ar && (
        <p className="mt-0.5 text-sm leading-snug text-neutral-600 dark:text-neutral-300 line-clamp-2">
          {host.specialty_ar}
        </p>
      )}
      {host.country && (
        <p className="mt-0.5 text-sm text-neutral-500 dark:text-neutral-400">{host.country}</p>
      )}
      {badge && (
        <span className="mt-2 inline-flex items-center rounded-full bg-primary-50 px-2.5 py-0.5 text-sm font-bold text-primary-700 dark:bg-primary-900/30 dark:text-primary-300">
          {badge}
        </span>
      )}
      {followerLabel && (
        <p
          className="mt-1 text-sm font-semibold text-neutral-600 dark:text-neutral-300"
          title={followerSource ? `عدد المتابعين موثّق من: ${followerSource}` : undefined}
        >
          {followerLabel} متابع
        </p>
      )}
    </Link>
  );
}
