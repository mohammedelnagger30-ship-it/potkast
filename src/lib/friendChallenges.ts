export interface PrivateChallengeMember {
  displayName: string;
  completedTasks: number | null;
  activityHidden: boolean;
  rank: number | null;
  isMe: boolean;
}

export interface PrivateChallengeGroup {
  id: string;
  name: string;
  weeklyTaskGoal: number;
  inviteCode: string;
  isCreator: boolean;
  isActive: boolean;
  weekStart: string;
  weekEnd: string;
  memberCount: number;
  completedTasks: number;
  members: PrivateChallengeMember[];
}

export interface PrivateChallengeInvite {
  found: boolean;
  name: string | null;
  weeklyTaskGoal: number | null;
  memberCount: number | null;
  isMember: boolean;
  isFull: boolean;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function requiredText(value: unknown, label: string): string {
  if (typeof value !== 'string' || value.trim() === '') {
    throw new Error(`بيانات ${label} غير مكتملة.`);
  }
  return value;
}

function requiredCount(value: unknown, label: string): number {
  if (typeof value !== 'number' || !Number.isInteger(value) || value < 0) {
    throw new Error(`قيمة ${label} غير صالحة.`);
  }
  return value;
}

function requireSuccess(value: unknown): Record<string, unknown> {
  if (!isRecord(value) || value.success !== true) {
    throw new Error('تعذّر إكمال طلب التحدي. حاول مرة أخرى.');
  }
  return value;
}

export function parsePrivateChallenges(value: unknown): PrivateChallengeGroup[] {
  const response = requireSuccess(value);
  if (!Array.isArray(response.groups)) {
    throw new Error('لم تصل بيانات مجموعات التحدي بشكل صحيح.');
  }

  return response.groups.map((value) => {
    if (!isRecord(value) || !Array.isArray(value.members)) {
      throw new Error('بيانات إحدى مجموعات التحدي غير مكتملة.');
    }

    const members = value.members.map((member): PrivateChallengeMember => {
      if (!isRecord(member) || typeof member.activityHidden !== 'boolean' || typeof member.isMe !== 'boolean') {
        throw new Error('بيانات أحد أعضاء المجموعة غير مكتملة.');
      }
      const completedTasks = member.completedTasks === null
        ? null
        : requiredCount(member.completedTasks, 'المهام المكتملة');
      const rank = member.rank === null ? null : requiredCount(member.rank, 'الترتيب');
      if (member.activityHidden && (completedTasks !== null || rank !== null)) {
        throw new Error('بيانات خصوصية نشاط أحد الأعضاء غير متسقة.');
      }
      return {
        displayName: requiredText(member.displayName, 'اسم العضو'),
        completedTasks,
        activityHidden: member.activityHidden,
        rank,
        isMe: member.isMe,
      };
    });

    if (typeof value.isCreator !== 'boolean' || typeof value.isActive !== 'boolean') {
      throw new Error('بيانات صلاحيات المجموعة غير مكتملة.');
    }

    return {
      id: requiredText(value.id, 'المجموعة'),
      name: requiredText(value.name, 'اسم المجموعة'),
      weeklyTaskGoal: requiredCount(value.weeklyTaskGoal, 'الهدف الأسبوعي'),
      inviteCode: requiredText(value.inviteCode, 'رابط الدعوة'),
      isCreator: value.isCreator,
      isActive: value.isActive,
      weekStart: requiredText(value.weekStart, 'بداية الأسبوع'),
      weekEnd: requiredText(value.weekEnd, 'نهاية الأسبوع'),
      memberCount: requiredCount(value.memberCount, 'عدد الأعضاء'),
      completedTasks: requiredCount(value.completedTasks, 'المهام المكتملة'),
      members,
    };
  });
}

export function parsePrivateChallengeInvite(value: unknown): PrivateChallengeInvite {
  const response = requireSuccess(value);
  if (typeof response.found !== 'boolean') {
    throw new Error('تعذّر التحقق من رابط الدعوة.');
  }
  if (!response.found) {
    return {
      found: false,
      name: null,
      weeklyTaskGoal: null,
      memberCount: null,
      isMember: false,
      isFull: false,
    };
  }
  if (typeof response.isMember !== 'boolean' || typeof response.isFull !== 'boolean') {
    throw new Error('بيانات رابط الدعوة غير مكتملة.');
  }
  return {
    found: true,
    name: requiredText(response.name, 'اسم المجموعة'),
    weeklyTaskGoal: requiredCount(response.weeklyTaskGoal, 'الهدف الأسبوعي'),
    memberCount: requiredCount(response.memberCount, 'عدد الأعضاء'),
    isMember: response.isMember,
    isFull: response.isFull,
  };
}

export function parsePrivateChallengeAction(value: unknown): Record<string, unknown> {
  return requireSuccess(value);
}

export function privateChallengeProgress(completedTasks: number, weeklyTaskGoal: number): number {
  if (!Number.isFinite(completedTasks) || !Number.isFinite(weeklyTaskGoal) || weeklyTaskGoal <= 0) {
    return 0;
  }
  return Math.min(100, Math.max(0, Math.round((completedTasks / weeklyTaskGoal) * 100)));
}
