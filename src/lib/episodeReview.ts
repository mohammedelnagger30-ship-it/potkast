export interface ReviewQuestion {
  prompt: string;
  options: string[];
  correctOption: number;
  explanation: string;
}

export function episodeReviewProgress(currentTime: number, duration: number): number {
  if (!Number.isFinite(currentTime) || !Number.isFinite(duration) || duration <= 0) return 0;
  return Math.min(100, Math.max(0, (currentTime / duration) * 100));
}

export function isEpisodeReviewUnlocked(
  currentTime: number,
  duration: number,
  threshold: number,
): boolean {
  return Number.isFinite(threshold)
    && threshold >= 0
    && threshold <= 100
    && episodeReviewProgress(currentTime, duration) >= threshold;
}

export function scoreEpisodeReview(
  questions: ReviewQuestion[],
  answers: Array<number | null>,
): number | null {
  if (
    questions.length !== answers.length
    || answers.some((answer, index) =>
      answer === null
      || !Number.isInteger(answer)
      || answer < 1
      || answer > questions[index].options.length)
  ) return null;

  return questions.reduce(
    (score, question, index) => score + (answers[index] === question.correctOption ? 1 : 0),
    0,
  );
}
