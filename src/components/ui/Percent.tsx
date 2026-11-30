import { formatPercent } from '@/lib/formatNumber';

/** One isolated, LTR-safe percentage everywhere it appears in the UI. */
export function Percent({ value, className = '' }: { value: number; className?: string }) {
  return <bdi className={className}>{formatPercent(Math.round(value))}</bdi>;
}
