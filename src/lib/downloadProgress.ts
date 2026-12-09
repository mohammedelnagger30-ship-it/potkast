export function clampDownloadProgress(progress: number): number {
  if (!Number.isFinite(progress)) return 0;
  return Math.max(0, Math.min(1, progress));
}

export function calculateDownloadProgress(
  loadedBytes: number,
  totalBytes: number,
  previousProgress = 0,
): number {
  const loaded = Number.isFinite(loadedBytes) ? Math.max(0, loadedBytes) : 0;
  const total = Number.isFinite(totalBytes) ? Math.max(0, totalBytes) : 0;
  if (total <= 0) return clampDownloadProgress(previousProgress);
  return Math.max(
    clampDownloadProgress(previousProgress),
    clampDownloadProgress(loaded / total),
  );
}

export function formatDownloadBytes(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return '';
  const units = ['بايت', 'ك.ب', 'م.ب', 'ج.ب'];
  let value = bytes;
  let unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit += 1;
  }
  const digits = unit === 0 ? 0 : value >= 100 ? 0 : value >= 10 ? 1 : 2;
  const formatted = unit === 0
    ? value.toFixed(0)
    : (Number.isInteger(value) ? value.toFixed(0) : value.toFixed(digits));
  return `${formatted} ${units[unit]}`;
}
