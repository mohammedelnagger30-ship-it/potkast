import { describe, expect, it } from 'vitest';
import {
  recommendLearningPath,
  scoreLearningDiagnostic,
  selfAssessmentQuestions,
  type DiagnosticQuestion,
} from './learningDiagnostic';

describe('learning diagnostics', () => {
  it('scores self-assessment answers and maps the score to a learning level', () => {
    expect(scoreLearningDiagnostic(selfAssessmentQuestions, [1, 1, 1]))
      .toEqual({ score: 0, level: 'beginner' });
    expect(scoreLearningDiagnostic(selfAssessmentQuestions, [2, 2, 2]))
      .toEqual({ score: 3, level: 'intermediate' });
    expect(scoreLearningDiagnostic(selfAssessmentQuestions, [3, 3, 3]))
      .toEqual({ score: 6, level: 'advanced' });
  });

  it('scores authored review questions and rejects incomplete or invalid answers', () => {
    const questions: DiagnosticQuestion[] = [
      { id: 'one', prompt: 'س1', options: ['أ', 'ب'], correctOption: 2 },
      { id: 'two', prompt: 'س2', options: ['أ', 'ب'], correctOption: 1 },
      { id: 'three', prompt: 'س3', options: ['أ', 'ب'], correctOption: 2 },
    ];

    expect(scoreLearningDiagnostic(questions, [2, 1, 1]))
      .toEqual({ score: 4, level: 'intermediate' });
    expect(scoreLearningDiagnostic(questions, [2, null, 2])).toBeNull();
    expect(scoreLearningDiagnostic(questions, [2, 3, 2])).toBeNull();
  });

  it('prefers the earliest selected interest, then the matching difficulty', () => {
    const paths = [
      { id: 'career-advanced', title: 'مسار متقدم', category_id: 'career', difficulty: 'advanced' },
      { id: 'science-beginner', title: 'علوم للمبتدئين', category_id: 'science', difficulty: 'beginner' },
      { id: 'career-intermediate', title: 'مسار متوسط', category_id: 'career', difficulty: 'intermediate' },
    ];

    expect(recommendLearningPath(paths, ['career', 'science'], 'intermediate')?.id)
      .toBe('career-intermediate');
    expect(recommendLearningPath(paths, ['unknown'], 'beginner')).toBeNull();
  });
});
