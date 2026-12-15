import { describe, expect, it } from 'vitest';
import { buildGuidedSessionPlan } from './guidedLearningSession';

describe('guided learning session planning', () => {
  it('fits listening, a mission, and reflection into a short session', () => {
    const plan = buildGuidedSessionPlan(15, 1800, 'حلقة الاختبار', true, 'مسار الثقة');
    expect(plan.listeningMinutes).toBe(8);
    expect(plan.missionMinutes).toBeGreaterThanOrEqual(5);
    expect(plan.reflectionMinutes).toBeGreaterThanOrEqual(2);
    expect(plan.partialListen).toBe(true);
    expect(plan.plannedMinutes).toBeGreaterThanOrEqual(15);
  });

  it('uses the full short episode and adjusts the reflection', () => {
    const plan = buildGuidedSessionPlan(30, 600, 'حلقة قصيرة', false, null);
    expect(plan.listeningMinutes).toBe(10);
    expect(plan.partialListen).toBe(false);
    expect(plan.missionMinutes).toBe(0);
    expect(plan.reflectionPrompt).toContain('خطوة عملية');
  });
});
