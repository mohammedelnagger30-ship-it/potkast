import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Bookmark,
  BookmarkCheck,
  BookmarkPlus,
  BookOpen,
  Check,
  ChevronDown,
  ChevronUp,
  History,
  Loader2,
  NotebookPen,
  Play,
  Share2,
  Sparkles,
  Target,
  Trash2,
  X,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { useDialogFocus } from '@/hooks/useDialogFocus';
import { localDateKey } from '@/lib/appDate';
import {
  buildEpisodeShareUrl,
  buildTimestampedSnippet,
  deleteLocalBookmark,
  readLocalBookmarks,
  readReviewBeforeNextPreference,
  saveLocalBookmark,
  saveMomentTask,
  sortBookmarksByTime,
  writeReviewBeforeNextPreference,
  type MomentTask,
} from '@/lib/playerMoments';
import { supabase } from '@/lib/supabase';
import type { EpisodeBookmark } from '@/types/features';
import { formatTime, type Episode, type Podcast } from '@/types/podcast';

export interface PreviousEpisodeReview {
  episode: Episode;
  podcast?: Podcast | null;
  bookmarks: EpisodeBookmark[];
}

interface PlayerMomentsPanelProps {
  currentEpisode: Episode;
  currentPodcast: Podcast | null;
  currentTime: number;
  isPlaying: boolean;
  onSeekTo: (seconds: number) => void;
  onStartPlayback: () => void;
  bookmarks: EpisodeBookmark[];
  onBookmarksChange: (next: EpisodeBookmark[]) => void;
  previousEpisodeReview: PreviousEpisodeReview | null;
  onDismissPreviousReview: () => void;
  onJumpToPreviousEpisodeMoment: (review: PreviousEpisodeReview, seconds: number) => void;
  composerOpen: boolean;
  onComposerOpenChange: (open: boolean) => void;
  capturedSeconds: number;
  onCaptureCurrentTime: () => void;
  pendingTransitionEpisodeLabel: string | null;
  onConfirmTransition: () => void;
  onCancelTransition: () => void;
}

type ActionMode = 'learning' | 'task' | null;

export function PlayerMomentsPanel({
  currentEpisode,
  currentPodcast,
  currentTime,
  isPlaying,
  onSeekTo,
  onStartPlayback,
  bookmarks,
  onBookmarksChange,
  previousEpisodeReview,
  onDismissPreviousReview,
  onJumpToPreviousEpisodeMoment,
  composerOpen,
  onComposerOpenChange,
  capturedSeconds,
  onCaptureCurrentTime,
  pendingTransitionEpisodeLabel,
  onConfirmTransition,
  onCancelTransition,
}: PlayerMomentsPanelProps) {
  const { user } = useAuth();
  const navigate = useNavigate();
  const userId = user?.id;
  const isSyntheticEpisode = currentEpisode.id.includes(':');
  const podcastObj = currentPodcast || currentEpisode.podcast || null;

  const [noteInput, setNoteInput] = useState('');
  const [savingBookmark, setSavingBookmark] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [expandedList, setExpandedList] = useState(true);

  const [actionMode, setActionMode] = useState<ActionMode>(null);
  const [actionTimeSeconds, setActionTimeSeconds] = useState<number>(0);
  const [actionTitle, setActionTitle] = useState('');
  const [savingAction, setSavingAction] = useState(false);

  const [reviewBeforeNext, setReviewBeforeNext] = useState<boolean>(readReviewBeforeNextPreference);

  // Trap focus in the pre-transition review dialog and restore it on close.
  const dialogRef = useDialogFocus({
    open: Boolean(pendingTransitionEpisodeLabel),
    onEscape: onCancelTransition,
  });

  useEffect(() => {
    if (!statusMessage) return;
    const timer = window.setTimeout(() => setStatusMessage(null), 3200);
    return () => window.clearTimeout(timer);
  }, [statusMessage]);

  const showToast = useCallback((msg: string) => {
    setErrorMessage(null);
    setStatusMessage(msg);
  }, []);

  const handleSaveBookmark = async () => {
    if (!userId) {
      navigate('/auth');
      return;
    }
    const seconds = Math.max(0, Math.floor(capturedSeconds));
    const trimmedNote = noteInput.trim();
    setSavingBookmark(true);
    setErrorMessage(null);

    try {
      if (isSyntheticEpisode) {
        const localBm: EpisodeBookmark = {
          id: `local-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
          user_id: userId,
          episode_id: currentEpisode.id,
          timestamp_seconds: seconds,
          note: trimmedNote || `لقطة عند ${formatTime(seconds)}`,
          created_at: new Date().toISOString(),
        };
        saveLocalBookmark(localBm);
        onBookmarksChange(readLocalBookmarks(userId, currentEpisode.id));
      } else {
        const { data, error } = await supabase
          .from('episode_bookmarks')
          .insert({
            user_id: userId,
            episode_id: currentEpisode.id,
            timestamp_seconds: seconds,
            note: trimmedNote || `لقطة عند ${formatTime(seconds)}`,
          })
          .select('*')
          .single();
        if (error) throw error;
        onBookmarksChange(sortBookmarksByTime([...bookmarks, data as EpisodeBookmark]));
      }

      setNoteInput('');
      onComposerOpenChange(false);
      setExpandedList(true);
      showToast(`تم حفظ العلامة عند ${formatTime(seconds)}`);
    } catch (err) {
      setErrorMessage(err instanceof Error ? err.message : 'تعذّر حفظ العلامة الآن.');
    } finally {
      setSavingBookmark(false);
    }
  };

  const handleDeleteBookmark = async (bookmarkId: string) => {
    if (!userId) return;
    try {
      if (isSyntheticEpisode) {
        deleteLocalBookmark(userId, bookmarkId);
      } else {
        const { error } = await supabase
          .from('episode_bookmarks')
          .delete()
          .eq('id', bookmarkId)
          .eq('user_id', userId);
        if (error) throw error;
      }
      onBookmarksChange(bookmarks.filter((b) => b.id !== bookmarkId));
      showToast('تم حذف العلامة');
    } catch {
      setErrorMessage('تعذّر حذف العلامة.');
    }
  };

  const handleJump = (seconds: number) => {
    onSeekTo(seconds);
    if (!isPlaying) onStartPlayback();
    showToast(`الانتقال إلى ${formatTime(seconds)}`);
  };

  const handleShareSnippet = async (seconds: number, note?: string | null) => {
    const shareUrl = buildEpisodeShareUrl(podcastObj?.id || currentEpisode.podcast_id);
    const snippet = buildTimestampedSnippet({
      episodeTitle: currentEpisode.title,
      podcastTitle: podcastObj?.title,
      hostName: podcastObj?.host?.name_ar || podcastObj?.host_name,
      timestampSeconds: seconds,
      note,
      shareUrl,
    });

    try {
      if (typeof navigator !== 'undefined' && typeof navigator.share === 'function') {
        await navigator.share({
          title: currentEpisode.title,
          text: snippet,
        });
        showToast('تمت مشاركة المقتطف المرتبط بالوقت');
        return;
      }
      if (typeof navigator !== 'undefined' && navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(snippet);
        showToast('تم نسخ المقتطف المرتبط بالوقت للمشاركة');
        return;
      }
      setErrorMessage('المشاركة غير مدعومة في هذا المتصفح.');
    } catch (err) {
      // User cancelling native share sheet is not an error.
      if (err instanceof DOMException && err.name === 'AbortError') return;
      try {
        if (navigator.clipboard?.writeText) {
          await navigator.clipboard.writeText(snippet);
          showToast('تم نسخ المقتطف المرتبط بالوقت');
        }
      } catch {
        setErrorMessage('تعذّرت مشاركة المقتطف.');
      }
    }
  };

  const openActionBuilder = (mode: 'learning' | 'task', seconds: number, prefill?: string) => {
    if (!userId) {
      navigate('/auth');
      return;
    }
    const clean = String(prefill || '').trim();
    setActionMode(mode);
    setActionTimeSeconds(Math.max(0, Math.floor(seconds)));
    setActionTitle(
      clean
        ? clean
        : mode === 'learning'
          ? `ما تعلّمته عند ${formatTime(seconds)}: `
          : `تطبيق من ${currentEpisode.title} (${formatTime(seconds)})`,
    );
    setErrorMessage(null);
  };

  const handleSaveAction = async () => {
    if (!userId || !actionMode) return;
    const text = actionTitle.trim();
    if (text.length < 3) {
      setErrorMessage('اكتب نصاً واضحاً (3 أحرف على الأقل).');
      return;
    }
    setSavingAction(true);
    setErrorMessage(null);
    const timeLabel = formatTime(actionTimeSeconds);

    try {
      if (actionMode === 'learning') {
        const entryContent = `[${timeLabel}] تعلّم من «${currentEpisode.title}»:\n${text}`;
        const { error: jErr } = await supabase.from('journal_entries').insert({
          user_id: userId,
          entry_date: localDateKey(),
          mood: 'good',
          content: entryContent,
          linked_episode_id: isSyntheticEpisode ? null : currentEpisode.id,
        });
        if (jErr) throw jErr;

        if (!isSyntheticEpisode) {
          await supabase.from('episode_notes').insert({
            user_id: userId,
            episode_id: currentEpisode.id,
            content: `[${timeLabel}] ${text}`,
          });
        }
        showToast('تم حفظ التعلّم في مذكراتك وملاحظات الحلقة');
      } else {
        const task: MomentTask = {
          id: `mt-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
          userId,
          episodeId: currentEpisode.id,
          podcastId: podcastObj?.id || currentEpisode.podcast_id,
          episodeTitle: currentEpisode.title,
          podcastTitle: podcastObj?.title || null,
          timestampSeconds: actionTimeSeconds,
          title: text,
          completed: false,
          createdAt: new Date().toISOString(),
        };
        saveMomentTask(task);

        // Also persist a linked note in journal_entries so the intent stays backed up.
        await supabase.from('journal_entries').insert({
          user_id: userId,
          entry_date: localDateKey(),
          mood: 'good',
          content: `[مهمة @ ${timeLabel}] ${text} — (${currentEpisode.title})`,
          linked_episode_id: isSyntheticEpisode ? null : currentEpisode.id,
        });

        showToast('تم إنشاء مهمة من هذه اللحظة وإضافتها إلى صفحة المهام');
      }

      setActionMode(null);
      setActionTitle('');
    } catch (err) {
      setErrorMessage(err instanceof Error ? err.message : 'تعذّر الحفظ الآن.');
    } finally {
      setSavingAction(false);
    }
  };

  return (
    <>
      <section
        aria-label="العلامات الزمنية واللقطات الصوتية"
        className="mt-7 rounded-3xl border border-neutral-200/80 bg-white/85 p-4 sm:p-5 shadow-sm backdrop-blur-sm dark:border-neutral-800 dark:bg-neutral-900/85"
      >
        {/* Top bar */}
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
              <Bookmark size={18} />
            </div>
            <div>
              <h3 className="text-sm font-extrabold text-neutral-900 dark:text-white">
                العلامات واللقطات الصوتية
              </h3>
              <p className="text-[11px] text-neutral-500 dark:text-neutral-400">
                احفظ اللحظات المهمة، شارك مقتطفها، أو حوّلها لتعلّم أو مهمة
              </p>
            </div>
          </div>

          <div className="flex items-center gap-1.5">
            <button
              type="button"
              onClick={() => {
                onCaptureCurrentTime();
                onComposerOpenChange(!composerOpen);
              }}
              className="inline-flex items-center gap-1.5 rounded-xl bg-primary-600 px-3 py-1.5 text-xs font-bold text-white shadow-sm hover:bg-primary-700 transition"
            >
              <BookmarkPlus size={14} />
              احفظ عند {formatTime(currentTime)}
            </button>
            <button
              type="button"
              onClick={() => setExpandedList((v) => !v)}
              aria-label={expandedList ? 'طي العلامات' : 'عرض العلامات'}
              className="flex h-8 w-8 items-center justify-center rounded-xl bg-neutral-100 text-neutral-600 hover:bg-neutral-200 dark:bg-neutral-800 dark:text-neutral-300"
            >
              {expandedList ? <ChevronUp size={16} /> : <ChevronDown size={16} />}
            </button>
          </div>
        </div>

        {/* Quick actions for the current playback moment */}
        <div className="mt-3 flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => void handleShareSnippet(currentTime, noteInput || undefined)}
            className="inline-flex items-center gap-1.5 rounded-xl border border-neutral-200 bg-neutral-50 px-3 py-1.5 text-xs font-bold text-neutral-700 hover:border-primary-300 hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-800 dark:text-neutral-200"
          >
            <Share2 size={13} />
            مشاركة مقتطف ({formatTime(currentTime)})
          </button>
          <button
            type="button"
            onClick={() => openActionBuilder('learning', currentTime, noteInput)}
            className="inline-flex items-center gap-1.5 rounded-xl border border-neutral-200 bg-neutral-50 px-3 py-1.5 text-xs font-bold text-neutral-700 hover:border-primary-300 hover:text-primary-600 dark:border-neutral-700 dark:bg-neutral-800 dark:text-neutral-200"
          >
            <BookOpen size={13} />
            إنشاء تعلّم
          </button>
          <button
            type="button"
            onClick={() => openActionBuilder('task', currentTime, noteInput)}
            className="inline-flex items-center gap-1.5 rounded-xl border border-neutral-200 bg-neutral-50 px-3 py-1.5 text-xs font-bold text-neutral-700 hover:border-accent-300 hover:text-accent-600 dark:border-neutral-700 dark:bg-neutral-800 dark:text-neutral-200"
          >
            <Target size={13} />
            إنشاء مهمة
          </button>
        </div>

        {/* Status / error messages */}
        {statusMessage && (
          <p
            role="status"
            className="mt-3 flex items-center gap-1.5 rounded-xl bg-success-50 px-3 py-2 text-xs font-bold text-success-700 dark:bg-success-900/20 dark:text-success-300"
          >
            <Check size={14} />
            {statusMessage}
          </p>
        )}
        {errorMessage && (
          <p
            role="alert"
            className="mt-3 rounded-xl bg-error-50 px-3 py-2 text-xs font-bold text-error-700 dark:bg-error-900/20 dark:text-error-300"
          >
            {errorMessage}
          </p>
        )}

        {/* Composer for saving a moment with a note */}
        {composerOpen && (
          <div className="mt-3 rounded-2xl border border-primary-200 bg-primary-50/50 p-3.5 dark:border-primary-800/60 dark:bg-primary-950/20 animate-fade-in">
            <div className="flex items-center justify-between gap-2 mb-2">
              <span className="inline-flex items-center gap-1.5 text-xs font-extrabold text-primary-700 dark:text-primary-300">
                <Sparkles size={13} />
                حفظ علامة عند الدقيقة {formatTime(capturedSeconds)}
              </span>
              <button
                type="button"
                onClick={() => onComposerOpenChange(false)}
                aria-label="إغلاق"
                className="text-neutral-500 dark:text-neutral-400 hover:text-neutral-600"
              >
                <X size={15} />
              </button>
            </div>
            <textarea
              value={noteInput}
              onChange={(e) => setNoteInput(e.target.value)}
              rows={2}
              placeholder="اكتب ملاحظة أو فكرة مميزة عند هذه اللحظة..."
              className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2 text-sm text-neutral-900 placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:border-primary-500 focus:outline-none dark:border-neutral-700 dark:bg-neutral-900 dark:text-white resize-none"
            />
            <div className="mt-2.5 flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={() => void handleSaveBookmark()}
                disabled={savingBookmark}
                className="inline-flex items-center gap-1.5 rounded-xl bg-primary-600 px-3.5 py-1.5 text-xs font-bold text-white hover:bg-primary-700 disabled:opacity-50"
              >
                {savingBookmark ? <Loader2 size={13} className="animate-spin" /> : <BookmarkCheck size={14} />}
                حفظ العلامة
              </button>
              <button
                type="button"
                onClick={() => {
                  onCaptureCurrentTime();
                }}
                className="rounded-xl bg-white px-3 py-1.5 text-xs font-semibold text-neutral-600 ring-1 ring-neutral-200 hover:text-primary-600 dark:bg-neutral-900 dark:text-neutral-300 dark:ring-neutral-700"
              >
                تحديث الوقت ({formatTime(currentTime)})
              </button>
            </div>
          </div>
        )}

        {/* Inline builder for creating a Learning item or Mission from a moment */}
        {actionMode && (
          <div className="mt-3 rounded-2xl border border-accent-200 bg-accent-50/50 p-3.5 dark:border-accent-900/50 dark:bg-accent-950/20 animate-fade-in">
            <div className="flex items-center justify-between gap-2 mb-2">
              <span className="inline-flex items-center gap-1.5 text-xs font-extrabold text-accent-700 dark:text-accent-300">
                {actionMode === 'learning' ? <BookOpen size={14} /> : <Target size={14} />}
                {actionMode === 'learning'
                  ? `إنشاء تعلّم من الدقيقة ${formatTime(actionTimeSeconds)}`
                  : `إنشاء مهمة تطبيقية من الدقيقة ${formatTime(actionTimeSeconds)}`}
              </span>
              <button
                type="button"
                onClick={() => setActionMode(null)}
                aria-label="إغلاق"
                className="text-neutral-500 dark:text-neutral-400 hover:text-neutral-600"
              >
                <X size={15} />
              </button>
            </div>
            <textarea
              value={actionTitle}
              onChange={(e) => setActionTitle(e.target.value)}
              rows={2}
              placeholder={
                actionMode === 'learning'
                  ? 'اكتب القاعدة أو الفكرة التي تريد تثبيتها...'
                  : 'اكتب خطوة عملية واضحة ستطبقها...'
              }
              className="w-full rounded-xl border border-neutral-200 bg-white px-3 py-2 text-sm text-neutral-900 placeholder:text-neutral-500 dark:placeholder:text-neutral-400 focus:border-primary-500 focus:outline-none dark:border-neutral-700 dark:bg-neutral-900 dark:text-white resize-none"
            />
            <div className="mt-2.5 flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={() => void handleSaveAction()}
                disabled={savingAction}
                className="inline-flex items-center gap-1.5 rounded-xl bg-accent-500 px-3.5 py-1.5 text-xs font-bold text-accent-contrast hover:bg-accent-600 disabled:opacity-50"
              >
                {savingAction ? <Loader2 size={13} className="animate-spin" /> : <Check size={14} />}
                {actionMode === 'learning' ? 'حفظ التعلّم' : 'إضافة المهمة'}
              </button>
              <Link
                to={actionMode === 'learning' ? '/journal' : '/missions'}
                className="inline-flex items-center gap-1 text-xs font-bold text-primary-600 dark:text-primary-400 hover:underline px-2"
              >
                <NotebookPen size={12} />
                {actionMode === 'learning' ? 'فتح مذكراتي' : 'فتح صفحة المهام'}
              </Link>
            </div>
          </div>
        )}

        {/* Previous Episode Bookmarks Review Banner (when transitioning to a new episode) */}
        {previousEpisodeReview && previousEpisodeReview.bookmarks.length > 0 && (
          <div className="mt-3 rounded-2xl border border-amber-200 bg-amber-50/70 p-3.5 dark:border-amber-900/50 dark:bg-amber-950/20">
            <div className="flex items-start justify-between gap-2">
              <div className="flex min-w-0 items-center gap-2">
                <History size={16} className="text-amber-600 dark:text-amber-400 shrink-0" />
                <div className="min-w-0">
                  <p className="text-xs font-extrabold text-amber-900 dark:text-amber-200">
                    مراجعة علامات الحلقة السابقة قبل المتابعة ({previousEpisodeReview.bookmarks.length})
                  </p>
                  <p className="text-[11px] text-amber-700 dark:text-amber-300 truncate max-w-md">
                    {previousEpisodeReview.episode.title}
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={onDismissPreviousReview}
                aria-label="تمت المراجعة"
                className="min-h-9 rounded-lg px-3 py-1.5 text-[11px] font-bold text-amber-800 hover:bg-amber-100 dark:text-amber-200 dark:hover:bg-amber-900/40"
              >
                تمت المراجعة
              </button>
            </div>
            <div className="mt-2.5 space-y-1.5">
              {previousEpisodeReview.bookmarks.slice(0, 4).map((bm) => (
                <div
                  key={bm.id}
                  className="flex items-center justify-between gap-2 rounded-xl bg-white/80 px-2.5 py-2 text-xs dark:bg-neutral-900/70"
                >
                  <button
                    type="button"
                    onClick={() => onJumpToPreviousEpisodeMoment(previousEpisodeReview, bm.timestamp_seconds)}
                    className="inline-flex items-center gap-1 rounded-lg bg-amber-100 px-2 py-0.5 font-extrabold tabular-nums text-amber-800 hover:bg-amber-200 dark:bg-amber-900/40 dark:text-amber-200 shrink-0"
                    dir="ltr"
                  >
                    <Play size={10} fill="currentColor" />
                    {formatTime(bm.timestamp_seconds)}
                  </button>
                  <span className="flex-1 truncate text-neutral-700 dark:text-neutral-200">
                    {bm.note || 'لحظة محفوظة'}
                  </span>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* Saved Bookmarks list for the current episode */}
        {expandedList && (
          <div className="mt-4">
            {bookmarks.length === 0 ? (
              <p className="rounded-2xl bg-neutral-50 px-3.5 py-3 text-center text-xs text-neutral-500 dark:bg-neutral-800/50 dark:text-neutral-400">
                لا توجد علامات زمنية لهذه الحلقة بعد — اضغط «احفظ عند {formatTime(currentTime)}» لتسجيل أول لحظة.
              </p>
            ) : (
              <div className="space-y-2">
                {bookmarks.map((bm) => (
                  <div
                    key={bm.id}
                    className="flex flex-col gap-2 rounded-2xl border border-neutral-100 bg-neutral-50/70 p-3 dark:border-neutral-800 dark:bg-neutral-800/40"
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div className="flex items-start gap-2.5 min-w-0 flex-1">
                        <button
                          type="button"
                          onClick={() => handleJump(bm.timestamp_seconds)}
                          title="الانتقال مباشرة إلى هذه اللحظة"
                          className="inline-flex items-center gap-1 rounded-lg bg-primary-600 px-2.5 py-1 text-xs font-extrabold tabular-nums text-white hover:bg-primary-700 shrink-0"
                          dir="ltr"
                        >
                          <Play size={11} fill="currentColor" />
                          {formatTime(bm.timestamp_seconds)}
                        </button>
                        <p className="text-xs sm:text-sm font-medium text-neutral-800 dark:text-neutral-100 leading-relaxed break-words">
                          {bm.note || `لحظة محفوظة عند ${formatTime(bm.timestamp_seconds)}`}
                        </p>
                      </div>

                      <button
                        type="button"
                        onClick={() => void handleDeleteBookmark(bm.id)}
                        aria-label="حذف العلامة"
                        className="rounded-lg p-1 text-neutral-500 dark:text-neutral-400 hover:bg-error-50 hover:text-error-500 dark:hover:bg-error-900/20 shrink-0"
                      >
                        <Trash2 size={14} />
                      </button>
                    </div>

                    <div className="flex flex-wrap items-center gap-2 pr-1">
                      <button
                        type="button"
                        onClick={() => handleJump(bm.timestamp_seconds)}
                        className="text-[11px] font-bold text-primary-600 dark:text-primary-400 hover:underline"
                      >
                        انتقال للحظة
                      </button>
                      <span className="text-neutral-300 dark:text-neutral-700">•</span>
                      <button
                        type="button"
                        onClick={() => void handleShareSnippet(bm.timestamp_seconds, bm.note)}
                        className="inline-flex items-center gap-1 text-[11px] font-semibold text-neutral-600 dark:text-neutral-300 hover:text-primary-600"
                      >
                        <Share2 size={11} />
                        مشاركة
                      </button>
                      <span className="text-neutral-300 dark:text-neutral-700">•</span>
                      <button
                        type="button"
                        onClick={() => openActionBuilder('learning', bm.timestamp_seconds, bm.note)}
                        className="inline-flex items-center gap-1 text-[11px] font-semibold text-neutral-600 dark:text-neutral-300 hover:text-primary-600"
                      >
                        <BookOpen size={11} />
                        تعلّم
                      </button>
                      <span className="text-neutral-300 dark:text-neutral-700">•</span>
                      <button
                        type="button"
                        onClick={() => openActionBuilder('task', bm.timestamp_seconds, bm.note)}
                        className="inline-flex items-center gap-1 text-[11px] font-semibold text-neutral-600 dark:text-neutral-300 hover:text-accent-600"
                      >
                        <Target size={11} />
                        مهمة
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </section>

      {/* Pre-transition review modal before jumping to a new episode */}
      {pendingTransitionEpisodeLabel && (
        <div
          ref={dialogRef}
          role="dialog"
          aria-modal="true"
          aria-label="مراجعة العلامات قبل الحلقة الجديدة"
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-sm animate-fade-in"
        >
          <div className="w-full max-w-md rounded-3xl border border-neutral-200 bg-white p-5 shadow-2xl dark:border-neutral-800 dark:bg-neutral-900">
            <div className="flex items-start justify-between gap-3">
              <div>
                <span className="inline-flex items-center gap-1 rounded-full bg-amber-100 px-2.5 py-0.5 text-[11px] font-extrabold text-amber-800 dark:bg-amber-900/40 dark:text-amber-300">
                  <Bookmark size={12} />
                  قبل الحلقة الجديدة
                </span>
                <h3 className="mt-1.5 text-base font-extrabold text-neutral-900 dark:text-white">
                  مراجعة علاماتك المحفوظة ({bookmarks.length})
                </h3>
                <p className="mt-0.5 text-xs text-neutral-500 dark:text-neutral-400">
                  الحلقة التالية: {pendingTransitionEpisodeLabel}
                </p>
              </div>
              <button
                type="button"
                onClick={onCancelTransition}
                aria-label="إغلاق"
                className="rounded-lg p-1 text-neutral-500 dark:text-neutral-400 hover:text-neutral-700"
              >
                <X size={18} />
              </button>
            </div>

            <div className="mt-3 max-h-60 space-y-2 overflow-y-auto pr-1">
              {bookmarks.map((bm) => (
                <div
                  key={bm.id}
                  className="flex items-start justify-between gap-2 rounded-xl border border-neutral-100 bg-neutral-50 p-2.5 dark:border-neutral-800 dark:bg-neutral-800/50"
                >
                  <div className="min-w-0 flex-1">
                    <button
                      type="button"
                      onClick={() => {
                        onCancelTransition();
                        handleJump(bm.timestamp_seconds);
                      }}
                      className="inline-flex items-center gap-1 rounded-md bg-primary-600 px-2 py-0.5 text-[11px] font-extrabold tabular-nums text-white"
                      dir="ltr"
                    >
                      <Play size={10} fill="currentColor" />
                      {formatTime(bm.timestamp_seconds)}
                    </button>
                    <p className="mt-1 text-xs text-neutral-700 dark:text-neutral-200 leading-relaxed">
                      {bm.note || 'لقطة محفوظة'}
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => void handleShareSnippet(bm.timestamp_seconds, bm.note)}
                    aria-label="مشاركة"
                    className="rounded-lg p-1.5 text-neutral-500 dark:text-neutral-400 hover:bg-primary-50 hover:text-primary-600 dark:hover:bg-primary-900/30 shrink-0"
                  >
                    <Share2 size={13} />
                  </button>
                </div>
              ))}
            </div>

            <label className="mt-3 flex items-center gap-2 text-xs text-neutral-500 dark:text-neutral-400 cursor-pointer">
              <input
                type="checkbox"
                checked={reviewBeforeNext}
                onChange={(e) => {
                  const checked = e.target.checked;
                  setReviewBeforeNext(checked);
                  writeReviewBeforeNextPreference(checked);
                }}
                className="rounded accent-primary-600"
              />
              تذكيري بمراجعة العلامات قبل الانتقال لحلقة جديدة
            </label>

            <div className="mt-4 flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={onConfirmTransition}
                className="flex-1 rounded-xl bg-primary-600 px-4 py-2.5 text-xs font-bold text-white hover:bg-primary-700"
              >
                انتقال للحلقة الجديدة
              </button>
              <button
                type="button"
                onClick={onCancelTransition}
                className="rounded-xl bg-neutral-100 px-4 py-2.5 text-xs font-bold text-neutral-700 hover:bg-neutral-200 dark:bg-neutral-800 dark:text-neutral-200"
              >
                البقاء هنا
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
