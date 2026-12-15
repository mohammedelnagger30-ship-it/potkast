import { describe, expect, it } from 'vitest';
import {
  episodeReviewProgress,
  isEpisodeReviewUnlocked,
  scoreEpisodeReview,
  type ReviewQuestion,
} from './episodeReview';

const questions: ReviewQuestion[] = [
  { prompt: 'س1', options: ['أ', 'ب', 'ج', 'د'], correctOption: 2, explanation: 'تفسير 1' },
  { prompt: 'س2', options: ['أ', 'ب', 'ج', 'د'], correctOption: 1, explanation: 'تفسير 2' },
  { prompt: 'س3', options: ['أ', 'ب', 'ج', 'د'], correctOption: 4, explanation: 'تفسير 3' },
];

describe('episode learning review', () => {
  it('unlocks only at the configured listening threshold with a valid duration', () => {
    expect(isEpisodeReviewUnlocked(89, 100, 90)).toBe(false);
    expect(isEpisodeReviewUnlocked(90, 100, 90)).toBe(true);
    expect(isEpisodeReviewUnlocked(90, 0, 90)).toBe(false);
    expect(isEpisodeReviewUnlocked(Number.NaN, 100, 90)).toBe(false);
    expect(isEpisodeReviewUnlocked(100, 100, 101)).toBe(false);
  });

  it('clamps progress to a percentage in the valid range', () => {
    expect(episodeReviewProgress(-5, 100)).toBe(0);
    expect(episodeReviewProgress(125, 100)).toBe(100);
    expect(episodeReviewProgress(1, Number.POSITIVE_INFINITY)).toBe(0);
  });

  it('scores all three answers and rejects incomplete attempts', () => {
    expect(scoreEpisodeReview(questions, [2, 1, 4])).toBe(3);
    expect(scoreEpisodeReview(questions, [2, 4, 1])).toBe(1);
    expect(scoreEpisodeReview(questions, [2, null, 1])).toBeNull();
    expect(scoreEpisodeReview(questions, [2, 1, 5])).toBeNull();
  });
});
