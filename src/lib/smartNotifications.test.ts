import { describe, expect, it } from 'vitest';
import { isNotificationPaused, isReminderDue } from './smartNotifications';

describe('smart notification preferences', () => {
  it('stops reminders while paused or snoozed', () => {
    const now = new Date('2026-12-11T10:00:00.000Z');
    expect(isNotificationPaused({
      paused_until: '2026-12-12T10:00:00.000Z',
    }, now)).toBe(true);
    expect(isNotificationPaused({
      snooze_until: '2026-12-11T09:30:00.000Z',
    }, now)).toBe(false);
  });

  it('supports fixed and flexible reminder windows', () => {
    const fixed = {
      reminder_time: '08:30',
      flexible_reminders: false,
      flexible_window_minutes: 60,
    };
    expect(isReminderDue(fixed, 510)).toBe(true);
    expect(isReminderDue(fixed, 525)).toBe(false);

    const flexible = {
      reminder_time: '08:30',
      flexible_reminders: true,
      flexible_window_minutes: 90,
    };
    expect(isReminderDue(flexible, 540)).toBe(true);
    expect(isReminderDue(flexible, 601)).toBe(false);
  });
});
