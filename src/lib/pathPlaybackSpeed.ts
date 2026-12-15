export type PathPlaybackSpeeds = Record<string, number>;

export function parsePathPlaybackSpeeds(value: unknown): PathPlaybackSpeeds {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) return {};
  return Object.fromEntries(
    Object.entries(value).filter((entry): entry is [string, number] =>
      typeof entry[1] === 'number'
      && Number.isFinite(entry[1])
      && entry[1] >= 0.5
      && entry[1] <= 2,
    ),
  );
}

export function playbackRateForPath(
  pathId: string | null,
  speeds: PathPlaybackSpeeds,
  fallback: number,
): number {
  return pathId && typeof speeds[pathId] === 'number' ? speeds[pathId] : fallback;
}
