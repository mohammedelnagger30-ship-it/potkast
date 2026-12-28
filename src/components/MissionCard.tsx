import { useState, useEffect } from 'react';
import { Check, Target, Zap, Clock, Mic, ChevronDown, ChevronUp, Play, Pause, ShieldCheck, Link2, AlertCircle } from 'lucide-react';
import { Card, Badge, Button } from '@/components/ui';
import {
  type UserMission,
  type UserMissionStatus,
  type MissionRequestStatus,
  type MissionReviewStatus,
  difficultyLabels,
  difficultyBadgeVariant,
  formatDurationShort,
  reviewStatusLabels,
} from '@/types/mission';
import { useAudioPlayer } from '@/context/AudioPlayerContext';

interface MissionCardProps {
  userMission: UserMission;
  onComplete: (userMissionId: string, note: string, proofUrl: string) => Promise<void> | void;
  onStart: (userMissionId: string) => void;
  onAccept?: (missionId: string) => void;
  saving?: boolean;
}

export function MissionCard({ userMission, onComplete, onStart, onAccept, saving }: MissionCardProps) {
  const { playEpisode, currentEpisode, isPlaying, togglePlay } = useAudioPlayer();
  const [showProof, setShowProof] = useState(false);
  const [notes, setNotes] = useState(userMission.notes || '');
  const [proofUrl, setProofUrl] = useState(userMission.proof_url || '');
  const [justSubmitted, setJustSubmitted] = useState(false);

  const mission = userMission.mission;
  const status = userMission.status as UserMissionStatus;
  const requestStatus = (userMission.request_status || 'auto') as MissionRequestStatus;
  const reviewStatus = (userMission.review_status || 'none') as MissionReviewStatus;
  const isCompleted = status === 'completed';
  const isInProgress = status === 'in_progress';
  const isExpired = status === 'expired';
  const isAccepted = requestStatus === 'auto' || requestStatus === 'approved';
  const canStart = status === 'pending' && isAccepted;
  const awaitingReview = reviewStatus === 'pending';
  const needsAccept = status === 'pending' && requestStatus === 'pending';
  const canSubmit = isInProgress && isAccepted && !awaitingReview;

  // Sync proof fields if they change externally (e.g. after a reload).
  useEffect(() => {
    setNotes(userMission.notes || '');
    setProofUrl(userMission.proof_url || '');
  }, [userMission.notes, userMission.proof_url]);

  useEffect(() => {
    if (isInProgress && isAccepted && !awaitingReview) setShowProof(true);
  }, [isInProgress, isAccepted, awaitingReview]);

  if (!mission) return null;

  const handleSubmit = async () => {
    if (notes.trim().length < 10) {
      setShowProof(true);
      return;
    }
    try {
      await onComplete(userMission.id, notes.trim(), proofUrl.trim());
      setJustSubmitted(true);
      window.setTimeout(() => setJustSubmitted(false), 2500);
    } catch {
      // The page owns error display; keep the form open so the user can retry.
    }
  };

  const handlePlayEpisode = () => {
    if (!mission.linked_episode) return;
    if (currentEpisode?.id === mission.linked_episode!.id) {
      togglePlay();
    } else {
      playEpisode(mission.linked_episode);
    }
  };

  const isEpisodePlaying = currentEpisode?.id === mission.linked_episode?.id && isPlaying;
  const noteValid = notes.trim().length >= 10;

  return (
    <div className="animate-fade-in-up">
      <Card className={`${isCompleted ? 'opacity-75' : ''} ${justSubmitted ? 'ring-2 ring-primary-500' : ''}`}>
        <div className="flex items-start gap-3">
          {/* Status indicator */}
          <button
            onClick={() => {
              if (isCompleted || isExpired || saving) return;
              if (needsAccept) onAccept?.(mission.id);
              else if (!isInProgress && canStart) onStart(userMission.id);
              else if (isInProgress) setShowProof(true);
            }}
            disabled={isCompleted || isExpired || saving}
            className={`flex-shrink-0 flex w-11 h-11 items-center justify-center rounded-full transition-all active:scale-90 ${
              isCompleted
                ? 'bg-success-500 text-white'
                : isExpired
                ? 'bg-neutral-200 dark:bg-neutral-700 text-neutral-600 dark:text-neutral-400'
                : isInProgress
                ? 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400'
                : !canStart && !needsAccept
                ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-500 dark:text-neutral-400'
                : 'bg-primary-600 text-white shadow-md shadow-primary-600/20 ring-4 ring-primary-100 hover:bg-primary-700 dark:ring-primary-900/30'
            }`}
            aria-label={isCompleted ? 'مكتملة' : isInProgress ? 'إرسال الإثبات' : needsAccept ? 'قبول المهمة' : canStart ? 'ابدأ المهمة' : 'غير متاحة'}
          >
            {isCompleted || isInProgress ? <Check size={20} strokeWidth={3} /> : <Target size={20} strokeWidth={2.5} />}
          </button>

          {/* Content */}
          <div className="flex-1 min-w-0">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <h3
                  className={`font-bold text-neutral-900 dark:text-neutral-100 ${
                    isCompleted ? 'line-through text-neutral-500 dark:text-neutral-400' : ''
                  }`}
                >
                  {mission.title}
                </h3>
                {mission.description && (
                  <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-0.5 line-clamp-2">
                    {mission.description}
                  </p>
                )}
              </div>
            </div>

            {/* Tags */}
            <div className="flex items-center gap-1.5 mt-2 flex-wrap">
              <Badge variant={difficultyBadgeVariant[mission.difficulty]} size="sm">
                {difficultyLabels[mission.difficulty]}
              </Badge>
              <span className="flex items-center gap-0.5 text-xs text-accent-600 dark:text-accent-400 font-semibold">
                <Zap size={12} />
                {mission.xp_reward} نقطة
              </span>
              {mission.duration_minutes > 0 && (
                <span className="flex items-center gap-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                  <Clock size={12} />
                  {formatDurationShort(mission.duration_minutes)}
                </span>
              )}
              {!!mission.min_level && mission.min_level > 1 && (
                <span className="text-xs text-neutral-500 dark:text-neutral-400">المستوى {mission.min_level}+</span>
              )}
              {isCompleted && (
                <Badge variant="success" size="sm">
                  {reviewStatus === 'approved' ? 'مكتملة ومعتمدة' : 'مكتملة (سابقة)'}
                </Badge>
              )}
              {isExpired && <Badge variant="neutral" size="sm">منتهية</Badge>}
              {requestStatus === 'pending' && <Badge variant="warning" size="sm">بانتظار قبول المهمة</Badge>}
              {requestStatus === 'rejected' && <Badge variant="error" size="sm">طلب القبول مرفوض</Badge>}
              {awaitingReview && <Badge variant="warning" size="sm">الإثبات تحت المراجعة</Badge>}
              {reviewStatus === 'rejected' && <Badge variant="error" size="sm">أعد إرسال الإثبات</Badge>}
            </div>

            {reviewStatus === 'rejected' && userMission.review_notes && (
              <p className="mt-2 text-xs text-error-600 dark:text-error-400 flex items-start gap-1">
                <AlertCircle size={14} className="flex-shrink-0 mt-0.5" />
                سبب الرفض: {userMission.review_notes}
              </p>
            )}

            {justSubmitted && (
              <p className="mt-2 text-xs font-semibold text-primary-600 dark:text-primary-400">
                تم إرسال الإثبات — النقاط تُصرف بعد مراجعة الأدمن.
              </p>
            )}

            {/* Linked episode */}
            {mission.linked_episode && (
              <button
                onClick={handlePlayEpisode}
                className="mt-3 flex items-center gap-2 px-3 py-2 rounded-xl bg-primary-50 dark:bg-primary-900/20 hover:bg-primary-100 dark:hover:bg-primary-900/40 transition-all w-full text-right"
              >
                <div className="flex items-center justify-center w-8 h-8 rounded-lg bg-primary-600 text-white flex-shrink-0">
                  {isEpisodePlaying ? <Pause size={16} fill="currentColor" /> : <Play size={16} fill="currentColor" className="mr-0.5" />}
                </div>
                <div className="min-w-0">
                  <p className="text-xs font-bold text-primary-700 dark:text-primary-300 truncate">
                    {mission.linked_episode.title}
                  </p>
                  <p className="text-[10px] text-primary-600 dark:text-primary-400">حلقة مرتبطة — استمع قبل إرسال الإثبات</p>
                </div>
                <Mic size={14} className="text-primary-400 mr-auto flex-shrink-0" />
              </button>
            )}

            {/* Proof section (required for approval) */}
            {!isCompleted && !isExpired && (
              <div className="mt-3">
                <button
                  onClick={() => setShowProof(!showProof)}
                  className="flex min-h-9 items-center gap-1 text-xs font-semibold text-neutral-500 hover:text-primary-600 dark:text-neutral-400 transition-all"
                >
                  {showProof ? <ChevronUp size={14} /> : <ChevronDown size={14} />}
                  إثبات الإنجاز (مطلوب)
                </button>
                {showProof && (
                  <div className="mt-2 space-y-2 animate-fade-in">
                    <textarea
                      value={notes}
                      onChange={(e) => setNotes(e.target.value)}
                      placeholder="اكتب ما أنجزته في هذه المهمة (١٠ أحرف على الأقل)..."
                      rows={3}
                      className="w-full px-3 py-2 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-sm text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500 focus:ring-2 focus:ring-primary-500/20 transition-all resize-none"
                    />
                    <div className="relative">
                      <Link2 size={14} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
                      <input
                        value={proofUrl}
                        onChange={(e) => setProofUrl(e.target.value)}
                        placeholder="رابط إثبات اختياري"
                        type="url"
                        className="w-full px-3 py-2 pr-9 rounded-xl bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 text-sm text-neutral-900 dark:text-white placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:outline-none focus:border-primary-500"
                      />
                    </div>
                    <p className="text-[11px] leading-relaxed text-neutral-500 dark:text-neutral-400 flex items-start gap-1">
                      <ShieldCheck size={13} className="flex-shrink-0 mt-0.5" />
                      التحقق التلقائي يراجع وقت المهمة{mission.linked_episode ? ' واستماعك للحلقة المرتبطة' : ''} قبل إرسالها للأدمن. النقاط لا تُصرف إلا بعد الاعتماد.
                    </p>
                  </div>
                )}
              </div>
            )}

            {isCompleted && userMission.notes && (
              <div className="mt-2 p-3 rounded-xl bg-neutral-50 dark:bg-neutral-800/50 animate-fade-in">
                <p className="text-xs font-semibold text-neutral-500 dark:text-neutral-400 mb-1">إثباتك المعتمد:</p>
                <p className="text-sm text-neutral-600 dark:text-neutral-400">{userMission.notes}</p>
              </div>
            )}

            {/* Actions */}
            {!isCompleted && !isExpired && requestStatus === 'rejected' && (
              <Button size="sm" variant="outline" className="mt-3" disabled>
                <ShieldCheck size={16} />
                تم رفض طلب القبول
              </Button>
            )}
            {!isCompleted && !isExpired && needsAccept && (
              <Button size="sm" variant="outline" className="mt-3" onClick={() => onAccept?.(mission.id)} disabled={saving}>
                <Target size={16} />
                قبول وبدء المهمة
              </Button>
            )}
            {!isCompleted && !isExpired && canStart && (
              <Button size="sm" variant="outline" className="mt-3" onClick={() => onStart(userMission.id)} disabled={saving}>
                <Target size={16} />
                ابدأ المهمة
              </Button>
            )}
            {canSubmit && (
              <div className="mt-3 space-y-2">
                <Button size="sm" variant="primary" onClick={handleSubmit} disabled={saving || !noteValid || awaitingReview}>
                  <Check size={16} />
                  {saving ? 'جارٍ الإرسال...' : 'إرسال الإثبات للمراجعة'}
                </Button>
                {!noteValid && (
                  <p className="text-[11px] text-neutral-500 dark:text-neutral-400">اكتب إثباتاً من ١٠ أحرف على الأقل لتفعيل الزر.</p>
                )}
              </div>
            )}
            {isInProgress && awaitingReview && (
              <p className="mt-3 text-xs font-semibold text-warning-600 dark:text-warning-400 flex items-center gap-1">
                <ShieldCheck size={15} />
                {reviewStatusLabels[reviewStatus]} — سيظهر الإشعار عند اعتماد الأدمن.
              </p>
            )}
          </div>
        </div>
      </Card>
    </div>
  );
}
