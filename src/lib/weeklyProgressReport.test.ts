import { describe, expect, it } from 'vitest';
import { getNextWeekPlan, parseWeeklyProgressReport } from './weeklyProgressReport';

const report = {
  weekStart: '2026-12-01',
  weekEnd: '2026-12-07',
  listeningSeconds: 1800,
  topEpisode: { title: 'حلقة', podcastTitle: null, seconds: 900 },
  completedMissions: ['مهمة'],
  journalEntriesCount: 1,
  episodeNotesCount: 2,
  learningPaths: [],
};

describe('weekly progress report', () => {
  it('suggests a small start when the previous week had no listening', () => {
    expect(getNextWeekPlan({ ...report, listeningSeconds: 0 })).toContain('جلستان');
  });

  it('prioritizes one manageable mission when none were completed', () => {
    expect(getNextWeekPlan({ ...report, completedMissions: [] })).toContain('مهمة واحدة');
  });

  it('suggests continuing a learning path when there was no path progress', () => {
    expect(getNextWeekPlan({
      ...report,
      learningPaths: [{
        title: 'مسار',
        stepsCompletedThisWeek: 0,
        completedSteps: 2,
        totalSteps: 5,
      }],
    })).toContain('مسار تعلّم');
  });

  it('keeps note contents out and normalizes counts from an RPC response', () => {
    const parsed = parseWeeklyProgressReport({
      success: true,
      weekStart: '2026-12-01',
      weekEnd: '2026-12-07',
      listeningSeconds: 1800,
      topEpisode: { title: 'حلقة', seconds: 900 },
      completedMissions: ['مهمة', null],
      journalEntriesCount: -1,
      episodeNotesCount: 2,
      learningPaths: [],
      journalContents: ['محتوى خاص'],
    });

    expect(parsed.journalEntriesCount).toBe(0);
    expect(parsed.completedMissions).toEqual(['مهمة']);
    expect(parsed).not.toHaveProperty('journalContents');
  });

  it('rejects unsuccessful or malformed report responses', () => {
    expect(() => parseWeeklyProgressReport({ success: false })).toThrow();
    expect(() => parseWeeklyProgressReport({ success: true })).toThrow('فترة تقرير الأسبوع');
  });
});
