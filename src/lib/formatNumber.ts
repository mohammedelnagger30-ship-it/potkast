/**
 * One numeral system across the whole product: Latin digits with grouping.
 * The database and every existing count query already use this convention, so
 * mixing Arabic-Indic digits into the same screen was the inconsistency.
 */
const countFormatter = new Intl.NumberFormat('en-US', { maximumFractionDigits: 0 });

/** Returns an em dash for unknown values — never a guessed number. */
export function formatCount(value: number | null | undefined): string {
  return typeof value === 'number' && Number.isFinite(value)
    ? countFormatter.format(value)
    : '—';
}

/** Percentages are facts from the listening engine, not decoration. */
export function formatPercent(value: number): string {
  return `${countFormatter.format(value)}%`;
}
