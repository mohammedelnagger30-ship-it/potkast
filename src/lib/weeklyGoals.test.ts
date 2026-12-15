import { describe, expect, it } from 'vitest';
import { adjustedWeeklyTarget, weeklyGoalPercent } from './weeklyGoals';

describe('flexible weekly goals', () => {
  it('lowers each active target proportionally to elapsed inactive days', () => {
    expect(adjustedWeeklyTarget(120, 0)).toBe(120);
    expect(adjustedWeeklyTarget(120, 2)).toBe(85);
    expect(adjustedWeeklyTarget(5, 1)).toBe(4);
    expect(adjustedWeeklyTarget(2, 1)).toBe(1);
  });

  it('keeps small goals achievable and disabled goals off', () => {
    expect(adjustedWeeklyTarget(1, 1)).toBe(0);
    expect(adjustedWeeklyTarget(0, 3)).toBe(0);
    expect(adjustedWeeklyTarget(-2, 1)).toBe(0);
    expect(adjustedWeeklyTarget(7, 99)).toBe(1);
  });

  it('clamps progress percentages and ignores disabled targets', () => {
    expect(weeklyGoalPercent(30, 60)).toBe(50);
    expect(weeklyGoalPercent(80, 60)).toBe(100);
    expect(weeklyGoalPercent(-2, 60)).toBe(0);
    expect(weeklyGoalPercent(10, 0)).toBe(0);
  });
});
