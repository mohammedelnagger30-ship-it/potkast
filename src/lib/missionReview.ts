import { supabase } from '@/lib/supabase';

/** Everything that changes mission state goes through a validating RPC.
 * The client can no longer mark a mission complete and pay itself XP. */

export interface MissionVerification {
  elapsedMinutes: number;
  requiredMinutes: number;
  listenedSeconds: number;
  requiredListenSeconds: number;
}

export interface MissionProofResult {
  success: boolean;
  reviewStatus: 'pending';
  verification: MissionVerification;
}

export interface MissionRequestResult {
  success: boolean;
  id: string;
  requestStatus: string;
  message: string;
}

export interface MissionReviewItem {
  id: string;
  userId: string;
  userName: string;
  userEmail: string;
  title: string;
  difficulty: string;
  xpReward: number;
  minLevel?: number;
  type: string;
  reason?: string | null;
  proofNote?: string | null;
  proofUrl?: string | null;
  submittedAt?: string | null;
  startedAt?: string | null;
  dueAt?: string | null;
  createdAt?: string | null;
}

export interface MissionReviewQueue {
  requests: MissionReviewItem[];
  submissions: MissionReviewItem[];
}

async function callMissionRpc<T>(name: string, args: Record<string, unknown>): Promise<T> {
  const { data, error } = await supabase.rpc(name, args);
  if (error) throw new Error(error.message);
  return data as T;
}

export function requestMissionApproval(missionId: string) {
  return callMissionRpc<MissionRequestResult>('request_mission_approval', {
    p_mission_id: missionId,
  });
}

export function startMission(userMissionId: string) {
  return callMissionRpc<{ success: boolean; alreadyStarted?: boolean; alreadyCompleted?: boolean }>('start_mission', {
    p_user_mission_id: userMissionId,
  });
}

export function submitMissionProof(userMissionId: string, note: string, proofUrl: string) {
  return callMissionRpc<MissionProofResult>('submit_mission_proof', {
    p_user_mission_id: userMissionId,
    p_note: note,
    p_proof_url: proofUrl || null,
  });
}

export function getMissionReviewQueue() {
  return callMissionRpc<MissionReviewQueue>('admin_list_mission_reviews', {});
}

export function reviewMissionRequest(id: string, approve: boolean, reason: string) {
  return callMissionRpc<{ success: boolean }>('admin_review_mission_request', {
    p_user_mission_id: id,
    p_approve: approve,
    p_reason: reason || null,
  });
}

export function reviewMissionCompletion(id: string, approve: boolean, reason: string) {
  return callMissionRpc<{ success: boolean; xp: number }>('admin_review_mission_completion', {
    p_user_mission_id: id,
    p_approve: approve,
    p_reason: reason || null,
  });
}
