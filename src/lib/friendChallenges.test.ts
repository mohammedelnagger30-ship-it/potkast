import { describe, expect, it } from 'vitest';
import {
  parsePrivateChallenges,
  parsePrivateChallengeInvite,
  privateChallengeProgress,
} from './friendChallenges';

describe('private friend challenges', () => {
  it('keeps hidden members free of scores and ranks in the client payload', () => {
    const groups = parsePrivateChallenges({
      success: true,
      groups: [{
        id: 'group-1',
        name: 'رفاق القراءة',
        weeklyTaskGoal: 8,
        inviteCode: 'invite-1',
        isCreator: true,
        isActive: true,
        weekStart: '2026-12-07',
        weekEnd: '2026-12-13',
        memberCount: 2,
        completedTasks: 3,
        members: [
          {
            displayName: 'ندى',
            completedTasks: 3,
            activityHidden: false,
            rank: 1,
            isMe: true,
          },
          {
            displayName: 'ضيف',
            completedTasks: null,
            activityHidden: true,
            rank: null,
            isMe: false,
          },
        ],
      }],
    });

    expect(groups[0].members[1]).toMatchObject({
      activityHidden: true,
      completedTasks: null,
      rank: null,
    });
  });

  it('parses valid and expired invitation previews', () => {
    expect(parsePrivateChallengeInvite({ success: true, found: false }).found).toBe(false);
    expect(parsePrivateChallengeInvite({
      success: true,
      found: true,
      name: 'رفاق القراءة',
      weeklyTaskGoal: 8,
      memberCount: 4,
      isMember: false,
      isFull: false,
    })).toMatchObject({ name: 'رفاق القراءة', memberCount: 4, isFull: false });
  });

  it('rejects inconsistent privacy payloads and unsuccessful RPC responses', () => {
    expect(() => parsePrivateChallenges({
      success: true,
      groups: [{
        id: 'group',
        name: 'مجموعة',
        weeklyTaskGoal: 4,
        inviteCode: 'invite',
        isCreator: false,
        isActive: true,
        weekStart: '2026-12-07',
        weekEnd: '2026-12-13',
        memberCount: 1,
        completedTasks: 0,
        members: [{
          displayName: 'مخفي',
          completedTasks: 2,
          activityHidden: true,
          rank: null,
          isMe: false,
        }],
      }],
    })).toThrow('خصوصية نشاط');
    expect(() => parsePrivateChallengeInvite({ success: false })).toThrow();
  });

  it('bounds challenge completion percentages', () => {
    expect(privateChallengeProgress(2, 8)).toBe(25);
    expect(privateChallengeProgress(9, 8)).toBe(100);
    expect(privateChallengeProgress(-1, 8)).toBe(0);
    expect(privateChallengeProgress(2, 0)).toBe(0);
  });
});
