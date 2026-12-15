import { describe, expect, it } from 'vitest';
import {
  canReserveLearningDownload,
  estimateAudioBytes,
  isSmartDownloadEligible,
  learningStorageUsage,
  latestReachedEpisodes,
  nextLearningEpisodes,
  type LearningPathEpisodeStep,
  type SmartDownloadConditions,
} from './smartDownloads';
import type { DownloadRecord } from './downloads';

const record = (overrides: Partial<DownloadRecord> = {}): DownloadRecord => ({
  id: 'episode-1',
  episodeId: 'episode-1',
  podcastId: 'podcast-1',
  episodeTitle: 'Episode',
  podcastTitle: 'Podcast',
  audioUrl: 'https://example.com/audio.mp3',
  durationSeconds: 600,
  mime: 'audio/mpeg',
  size: 0,
  progress: 0,
  status: 'queued',
  createdAt: 1,
  autoDownload: true,
  expectedBytes: 2_000_000,
  ...overrides,
});

describe('smart offline downloads', () => {
  it('starts automatic work only when online, on Wi-Fi, and charging are verified', () => {
    const eligible: SmartDownloadConditions = {
      online: true,
      wifi: true,
      charging: true,
      availableBytes: 2_000_000_000,
      supported: true,
    };
    expect(isSmartDownloadEligible(eligible)).toBe(true);
    expect(isSmartDownloadEligible({ ...eligible, wifi: false })).toBe(false);
    expect(isSmartDownloadEligible({ ...eligible, charging: false })).toBe(false);
    expect(isSmartDownloadEligible({ ...eligible, supported: false })).toBe(false);
    expect(isSmartDownloadEligible(null)).toBe(false);
  });

  it('estimates file size conservatively when the server does not report it', () => {
    expect(estimateAudioBytes(60)).toBe(966_000);
    expect(estimateAudioBytes(60, 2_000)).toBe(2_000);
  });

  it('reserves one learning budget for queued and saved smart episodes', () => {
    const records = [
      record(),
      record({ id: 'episode-2', episodeId: 'episode-2', status: 'done', size: 3_000_000 }),
      record({ id: 'manual', episodeId: 'manual', autoDownload: false }),
    ];
    expect(learningStorageUsage(records)).toBe(5_000_000);
    expect(canReserveLearningDownload(records, 'new-episode', 2_000_000, 10_000_000, null)).toBe(true);
    expect(canReserveLearningDownload(records, 'new-episode', 6_000_000, 10_000_000, null)).toBe(false);
    expect(canReserveLearningDownload(records, 'new-episode', 2_000_000, 10_000_000, 101_000_000)).toBe(false);
  });

  it('protects the latest reached episode and schedules the next unfinished path episode', () => {
    const steps: LearningPathEpisodeStep[] = [
      { id: 'step-1', pathId: 'path-a', pathTitle: 'المسار أ', stepOrder: 1, stepType: 'podcast', episodeId: 'ep-1' },
      { id: 'step-2', pathId: 'path-a', pathTitle: 'المسار أ', stepOrder: 2, stepType: 'tip', episodeId: null },
      { id: 'step-3', pathId: 'path-a', pathTitle: 'المسار أ', stepOrder: 3, stepType: 'podcast', episodeId: 'ep-2' },
    ];

    expect(latestReachedEpisodes(steps, [{ episodeId: 'ep-1', progressSeconds: 100, completed: false }]))
      .toEqual(new Map([['ep-1', [{ id: 'path-a', title: 'المسار أ' }]]]));
    expect(nextLearningEpisodes(steps, new Set(['step-1', 'step-2']), new Set(['ep-1']), 'ep-1'))
      .toEqual(new Map([['ep-2', [{ id: 'path-a', title: 'المسار أ' }]]]));
  });
});
