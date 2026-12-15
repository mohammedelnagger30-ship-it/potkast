import type { DownloadRecord } from '@/lib/downloads';

export const SMART_DOWNLOADS_KEY = 'sada:smart-downloads:v1';
export const DEFAULT_LEARNING_BUDGET_BYTES = 500 * 1024 * 1024;
export const MINIMUM_FREE_SPACE_BYTES = 100 * 1024 * 1024;

export interface SmartDownloadSettings {
  enabled: boolean;
  budgetBytes: number;
}

export interface SmartDownloadConditions {
  online: boolean;
  wifi: boolean;
  charging: boolean;
  availableBytes: number | null;
  supported: boolean;
}

export interface LearningPathEpisodeStep {
  id: string;
  pathId: string;
  pathTitle: string;
  stepOrder: number;
  stepType: string;
  episodeId: string | null;
}

export interface ReachedEpisode {
  episodeId: string;
  progressSeconds: number;
  completed: boolean;
}

export const defaultSmartDownloadSettings: SmartDownloadSettings = {
  enabled: false,
  budgetBytes: DEFAULT_LEARNING_BUDGET_BYTES,
};

export function readSmartDownloadSettings(): SmartDownloadSettings {
  try {
    const raw = localStorage.getItem(SMART_DOWNLOADS_KEY);
    if (!raw) return defaultSmartDownloadSettings;
    const parsed = JSON.parse(raw) as Partial<SmartDownloadSettings>;
    const budgetBytes = parsed.budgetBytes;
    return {
      enabled: parsed.enabled === true,
      budgetBytes: typeof budgetBytes === 'number' && Number.isFinite(budgetBytes) && budgetBytes > 0
        ? budgetBytes
        : DEFAULT_LEARNING_BUDGET_BYTES,
    };
  } catch {
    return defaultSmartDownloadSettings;
  }
}

export function isSmartDownloadEligible(conditions: SmartDownloadConditions | null): boolean {
  return Boolean(
    conditions?.supported
    && conditions.online
    && conditions.wifi
    && conditions.charging,
  );
}

export function estimateAudioBytes(
  durationSeconds: number,
  knownBytes = 0,
): number {
  if (Number.isFinite(knownBytes) && knownBytes > 0) return Math.ceil(knownBytes);
  if (!Number.isFinite(durationSeconds) || durationSeconds <= 0) return 50 * 1024 * 1024;
  return Math.ceil(durationSeconds * 14_000 * 1.15);
}

export function learningDownloadFootprint(record: DownloadRecord): number {
  if (record.status === 'error' || record.status === 'canceled') return 0;
  if (!record.autoDownload && !record.protectedForPaths?.length) return 0;

  const estimate = record.expectedBytes || estimateAudioBytes(
    record.durationSeconds,
    record.totalBytes || record.size,
  );
  if (record.status === 'done') return record.size || record.totalBytes || estimate;
  return Math.max(record.downloadedBytes || 0, estimate);
}

export function learningStorageUsage(records: DownloadRecord[]): number {
  return records.reduce((sum, record) => sum + learningDownloadFootprint(record), 0);
}

export function canReserveLearningDownload(
  records: DownloadRecord[],
  episodeId: string,
  expectedBytes: number,
  budgetBytes: number,
  availableBytes: number | null,
): boolean {
  if (records.some((record) => record.id === episodeId && record.status === 'done')) return true;
  const used = records
    .filter((record) => record.id !== episodeId)
    .reduce((sum, record) => sum + learningDownloadFootprint(record), 0);
  const deviceHasRoom = availableBytes === null
    || availableBytes - expectedBytes >= MINIMUM_FREE_SPACE_BYTES;
  return used + expectedBytes <= budgetBytes && deviceHasRoom;
}

export function latestReachedEpisodes(
  steps: LearningPathEpisodeStep[],
  history: ReachedEpisode[],
  forcedEpisodeId?: string,
): Map<string, Array<{ id: string; title: string }>> {
  const historyById = new Map(history.map((row) => [row.episodeId, row]));
  const latestByPath = new Map<string, LearningPathEpisodeStep>();
  for (const step of steps) {
    if (!step.episodeId) continue;
    const reached = historyById.get(step.episodeId);
    if (!reached?.completed && !(reached && reached.progressSeconds > 0) && step.episodeId !== forcedEpisodeId) continue;
    const previous = latestByPath.get(step.pathId);
    if (!previous || step.stepOrder > previous.stepOrder) latestByPath.set(step.pathId, step);
  }

  const byEpisode = new Map<string, Array<{ id: string; title: string }>>();
  for (const step of latestByPath.values()) {
    if (!step.episodeId) continue;
    const paths = byEpisode.get(step.episodeId) || [];
    paths.push({ id: step.pathId, title: step.pathTitle });
    byEpisode.set(step.episodeId, paths);
  }
  return byEpisode;
}

export function nextLearningEpisodes(
  steps: LearningPathEpisodeStep[],
  completedStepIds: Set<string>,
  downloadedEpisodeIds: Set<string>,
  afterEpisodeId?: string,
): Map<string, Array<{ id: string; title: string }>> {
  const orderedByPath = new Map<string, LearningPathEpisodeStep[]>();
  for (const step of steps) {
    const pathSteps = orderedByPath.get(step.pathId) || [];
    pathSteps.push(step);
    orderedByPath.set(step.pathId, pathSteps);
  }

  const result = new Map<string, Array<{ id: string; title: string }>>();
  for (const pathSteps of orderedByPath.values()) {
    pathSteps.sort((a, b) => a.stepOrder - b.stepOrder);
    const afterStepIndex = afterEpisodeId
      ? pathSteps.findIndex((step) => step.episodeId === afterEpisodeId)
      : -1;
    const firstIncomplete = pathSteps.findIndex((step) => !completedStepIds.has(step.id));
    const startIndex = Math.max(firstIncomplete, afterStepIndex + 1);
    if (firstIncomplete < 0 || startIndex < 0) continue;

    const next = pathSteps
      .slice(startIndex)
      .find((step) => {
        const episodeId = step.episodeId;
        return step.stepType === 'podcast'
          && episodeId !== null
          && !downloadedEpisodeIds.has(episodeId);
      });
    if (!next?.episodeId) continue;
    const paths = result.get(next.episodeId) || [];
    paths.push({ id: next.pathId, title: next.pathTitle });
    result.set(next.episodeId, paths);
  }
  return result;
}
