import { formatTime } from '@/types/podcast';

export interface SnippetInput {
  episodeTitle: string;
  podcastTitle?: string | null;
  hostName?: string | null;
  timestampSeconds: number;
  note?: string | null;
  shareUrl?: string | null;
}

export interface MomentTask {
  id: string;
  userId: string;
  episodeId: string;
  podcastId?: string | null;
  episodeTitle: string;
  podcastTitle?: string | null;
  timestampSeconds: number;
  title: string;
  completed: boolean;
  createdAt: string;
}

export interface LocalBookmark {
  id: string;
  user_id: string;
  episode_id: string;
  timestamp_seconds: number;
  note: string;
  created_at: string;
}

const LOCAL_BOOKMARKS_KEY = 'sada:local-bookmarks:v1';
const MOMENT_TASKS_KEY = 'sada:moment-tasks:v1';
const REVIEW_PROMPT_PREF_KEY = 'sada:player-review-before-next:v1';

/** Builds a clean, time-anchored Arabic text snippet ready for sharing or copying. */
export function buildTimestampedSnippet(input: SnippetInput): string {
  const safeSeconds = Math.max(0, Math.floor(input.timestampSeconds || 0));
  const timeLabel = formatTime(safeSeconds);
  const lines: string[] = [];

  const header = input.podcastTitle
    ? `🎙️ لقطة من حلقة «${input.episodeTitle}» — ${input.podcastTitle}`
    : `🎙️ لقطة من حلقة «${input.episodeTitle}»`;
  lines.push(header);

  if (input.hostName) {
    lines.push(`🗣️ بصوت: ${input.hostName}`);
  }

  lines.push(`⏱️ عند الدقيقة ${timeLabel}`);

  const cleanNote = String(input.note || '').trim();
  if (cleanNote) {
    lines.push(`💡 «${cleanNote}»`);
  }

  if (input.shareUrl) {
    lines.push(`🔗 ${input.shareUrl}`);
  }

  return lines.join('\n');
}

export function buildEpisodeShareUrl(podcastId?: string | null, origin?: string): string | null {
  if (!podcastId) return null;
  const base = origin || (typeof window !== 'undefined' ? window.location.origin : '');
  if (!base) return null;
  return `${base}/podcasts/${encodeURIComponent(podcastId)}`;
}

export function sortBookmarksByTime<T extends { timestamp_seconds: number; created_at?: string }>(
  bookmarks: readonly T[],
): T[] {
  return [...bookmarks].sort(
    (a, b) =>
      a.timestamp_seconds - b.timestamp_seconds
      || String(a.created_at || '').localeCompare(String(b.created_at || '')),
  );
}

export function readReviewBeforeNextPreference(): boolean {
  try {
    const raw = localStorage.getItem(REVIEW_PROMPT_PREF_KEY);
    if (raw === 'false') return false;
  } catch {
    // Storage is optional.
  }
  return true;
}

export function writeReviewBeforeNextPreference(enabled: boolean): void {
  try {
    localStorage.setItem(REVIEW_PROMPT_PREF_KEY, enabled ? 'true' : 'false');
  } catch {
    // Storage is optional.
  }
}

export function readLocalBookmarks(userId: string, episodeId: string): LocalBookmark[] {
  try {
    const raw = localStorage.getItem(LOCAL_BOOKMARKS_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as LocalBookmark[];
    return sortBookmarksByTime(
      parsed.filter((b) => b.user_id === userId && b.episode_id === episodeId),
    );
  } catch {
    return [];
  }
}

export function saveLocalBookmark(bookmark: LocalBookmark): void {
  try {
    const raw = localStorage.getItem(LOCAL_BOOKMARKS_KEY);
    const parsed = raw ? (JSON.parse(raw) as LocalBookmark[]) : [];
    const next = [...parsed.filter((b) => b.id !== bookmark.id), bookmark];
    localStorage.setItem(LOCAL_BOOKMARKS_KEY, JSON.stringify(next.slice(-200)));
  } catch {
    // Storage is optional.
  }
}

export function deleteLocalBookmark(userId: string, bookmarkId: string): void {
  try {
    const raw = localStorage.getItem(LOCAL_BOOKMARKS_KEY);
    if (!raw) return;
    const parsed = JSON.parse(raw) as LocalBookmark[];
    const next = parsed.filter((b) => !(b.user_id === userId && b.id === bookmarkId));
    localStorage.setItem(LOCAL_BOOKMARKS_KEY, JSON.stringify(next));
  } catch {
    // Storage is optional.
  }
}

export function readMomentTasks(userId: string): MomentTask[] {
  try {
    const raw = localStorage.getItem(MOMENT_TASKS_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as MomentTask[];
    return parsed
      .filter((t) => t.userId === userId)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  } catch {
    return [];
  }
}

export function saveMomentTask(task: MomentTask): MomentTask[] {
  const all = readAllMomentTasks();
  const next = [task, ...all.filter((t) => t.id !== task.id)].slice(0, 100);
  writeAllMomentTasks(next);
  return next.filter((t) => t.userId === task.userId);
}

export function toggleMomentTaskComplete(userId: string, taskId: string): MomentTask[] {
  const all = readAllMomentTasks();
  const next = all.map((t) =>
    t.userId === userId && t.id === taskId ? { ...t, completed: !t.completed } : t,
  );
  writeAllMomentTasks(next);
  return next.filter((t) => t.userId === userId);
}

export function removeMomentTask(userId: string, taskId: string): MomentTask[] {
  const all = readAllMomentTasks();
  const next = all.filter((t) => !(t.userId === userId && t.id === taskId));
  writeAllMomentTasks(next);
  return next.filter((t) => t.userId === userId);
}

function readAllMomentTasks(): MomentTask[] {
  try {
    const raw = localStorage.getItem(MOMENT_TASKS_KEY);
    return raw ? (JSON.parse(raw) as MomentTask[]) : [];
  } catch {
    return [];
  }
}

function writeAllMomentTasks(tasks: MomentTask[]): void {
  try {
    localStorage.setItem(MOMENT_TASKS_KEY, JSON.stringify(tasks));
  } catch {
    // Storage is optional.
  }
}
