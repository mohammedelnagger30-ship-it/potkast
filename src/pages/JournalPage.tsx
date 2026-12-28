import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import {
  AlertCircle,
  BookHeart,
  CalendarDays,
  CheckCircle2,
  Download,
  Flame,
  Mic,
  Pencil,
  Plus,
  Search,
  Sparkles,
  StickyNote,
  Target,
  Trash2,
  X,
} from 'lucide-react';
import { Layout } from '@/components/layout';
import { Button, Card, CardHeader, Badge } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { supabase } from '@/lib/supabase';
import { matchesArabicSearch } from '@/lib/arabicSearch';
import { formatCount } from '@/lib/formatNumber';
import { moodMeta, type JournalEntry } from '@/types/features';
import type { EpisodeBookmark } from '@/types/features';

type Mood = JournalEntry['mood'];
type RangeKey = 'all' | 'week' | 'month';
type LinkOption = { id: string; title: string; podcastId?: string | null };
type EpisodeRow = {
  id: string;
  title: string;
  podcast_id: string | null;
  podcast: { id: string; title: string } | { id: string; title: string }[] | null;
};

type EpisodeNoteRow = {
  id: string;
  episode_id: string;
  content: string;
  created_at: string;
  updated_at: string;
  episode: {
    id: string;
    title: string;
    podcast_id: string | null;
    podcast: { id: string; title: string; cover_url?: string | null } | { id: string; title: string; cover_url?: string | null }[] | null;
  } | {
    id: string;
    title: string;
    podcast_id: string | null;
    podcast: { id: string; title: string; cover_url?: string | null } | { id: string; title: string; cover_url?: string | null }[] | null;
  }[] | null;
};

type ReviewAttemptRow = {
  id: string;
  episode_id: string;
  score: number;
  answers: number[];
  created_at: string;
  episode?: {
    id: string;
    title: string;
    podcast_id: string | null;
  } | {
    id: string;
    title: string;
    podcast_id: string | null;
  }[] | null;
};

type BookmarkReviewRow = EpisodeBookmark & {
  episode?: {
    id: string;
    title: string;
    podcast_id: string | null;
  } | {
    id: string;
    title: string;
    podcast_id: string | null;
  }[] | null;
};

type ReviewCategory = 'all' | 'journal' | 'note' | 'bookmark' | 'quiz';

type FormState = {
  entry_date: string;
  mood: Mood;
  content: string;
  linked_mission_id: string;
  linked_episode_id: string;
};

const moodKeys = Object.keys(moodMeta) as Mood[];

const writingPrompts = [
  { label: 'امتنان', text: 'ثلاثة أشياء أنا ممتن لها اليوم:' },
  { label: 'تعلّم', text: 'أهم ما تعلّمته اليوم من حلقة أو مهمة:' },
  { label: 'تحدٍ', text: 'تحدٍ واجهته اليوم وكيف تعاملت معه:' },
  { label: 'خطوة الغد', text: 'خطوة واحدة واضحة سأفعلها غداً:' },
];

const rangeOptions: { key: RangeKey; label: string }[] = [
  { key: 'all', label: 'الكل' },
  { key: 'week', label: 'آخر ٧ أيام' },
  { key: 'month', label: 'آخر ٣٠ يوماً' },
];

function localDateKey(date = new Date()): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function dateFromKey(key: string): Date {
  const [year, month, day] = key.split('-').map(Number);
  return new Date(year, (month || 1) - 1, day || 1);
}

function addDays(key: string, delta: number): string {
  const date = dateFromKey(key);
  date.setDate(date.getDate() + delta);
  return localDateKey(date);
}

function fullDayLabel(key: string): string {
  return dateFromKey(key).toLocaleDateString('ar-EG', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  });
}

function relativeDayLabel(key: string, today: string): string {
  if (key === today) return 'اليوم';
  if (key === addDays(today, -1)) return 'أمس';
  return dateFromKey(key).toLocaleDateString('ar-EG', { day: 'numeric', month: 'short' });
}

function computeStreak(dates: string[], today: string): number {
  const unique = new Set(dates);
  let cursor = unique.has(today) ? today : addDays(today, -1);
  let streak = 0;
  while (unique.has(cursor)) {
    streak += 1;
    cursor = addDays(cursor, -1);
  }
  return streak;
}

function firstRelation<T>(value: T | T[] | null | undefined): T | null {
  if (Array.isArray(value)) return value[0] ?? null;
  return value ?? null;
}

function toEpisodeOption(row: EpisodeRow): LinkOption {
  const podcast = firstRelation(row.podcast);
  return {
    id: row.id,
    title: row.title,
    podcastId: podcast?.id ?? row.podcast_id ?? null,
  };
}

function emptyForm(today: string): FormState {
  return {
    entry_date: today,
    mood: 'good',
    content: '',
    linked_mission_id: '',
    linked_episode_id: '',
  };
}

export default function JournalPage() {
  const { user } = useAuth();
  const location = useLocation();
  const todayKey = localDateKey();
  const textareaRef = useRef<HTMLTextAreaElement>(null);

  const [entries, setEntries] = useState<JournalEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  const [showForm, setShowForm] = useState(false);
  const [editing, setEditing] = useState<JournalEntry | null>(null);
  const [form, setForm] = useState<FormState>(() => emptyForm(localDateKey()));

  const [query, setQuery] = useState('');
  const [moodFilter, setMoodFilter] = useState<Mood | 'all'>('all');
  const [range, setRange] = useState<RangeKey>('all');
  const [selectedDate, setSelectedDate] = useState<string | null>(null);
  const [visibleCount, setVisibleCount] = useState(8);
  const [confirmDeleteId, setConfirmDeleteId] = useState<string | null>(null);

  const [missions, setMissions] = useState<LinkOption[]>([]);
  const [episodes, setEpisodes] = useState<LinkOption[]>([]);
  const [episodeNotes, setEpisodeNotes] = useState<EpisodeNoteRow[]>([]);
  const [episodeNotesLoading, setEpisodeNotesLoading] = useState(false);
  const [episodeNoteQuery, setEpisodeNoteQuery] = useState('');
  const [editingEpisodeNoteId, setEditingEpisodeNoteId] = useState<string | null>(null);
  const [episodeNoteDraft, setEpisodeNoteDraft] = useState('');
  const [confirmDeleteEpisodeNoteId, setConfirmDeleteEpisodeNoteId] = useState<string | null>(null);
  const [reviewQuery, setReviewQuery] = useState('');
  const [reviewCategory, setReviewCategory] = useState<ReviewCategory>('all');
  const [reviewAttempts, setReviewAttempts] = useState<ReviewAttemptRow[]>([]);
  const [reviewBookmarks, setReviewBookmarks] = useState<BookmarkReviewRow[]>([]);
  const [personalReviewLoading, setPersonalReviewLoading] = useState(false);

  useEffect(() => {
    const state = location.state as
      | { journalCapture?: { episodeId?: unknown; missionId?: unknown; timestamp?: unknown; text?: unknown } }
      | null;
    const capture = state?.journalCapture;
    if (!capture) return;
    const episodeId = typeof capture.episodeId === 'string' ? capture.episodeId : '';
    const missionId = typeof capture.missionId === 'string' ? capture.missionId : '';
    const timestamp = typeof capture.timestamp === 'string' ? capture.timestamp : '';
    const text = typeof capture.text === 'string'
      ? capture.text
      : timestamp
        ? `[${timestamp}] فكرة لالتقاطها:`
        : 'فكرة لالتقاطها:';
    setEditing(null);
    setForm({
      ...emptyForm(localDateKey()),
      content: text,
      linked_mission_id: missionId,
      linked_episode_id: episodeId,
    });
    setShowForm(true);
  }, [location.state]);

  const loadEntries = useCallback(async () => {
    if (!user) {
      setEntries([]);
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    const { data, error: loadError } = await supabase
      .from('journal_entries')
      .select('*')
      .eq('user_id', user.id)
      .order('entry_date', { ascending: false })
      .order('created_at', { ascending: false })
      .limit(200);
    if (loadError) setError('تعذّر تحميل المذكرات. حاول التحديث.');
    setEntries((data as JournalEntry[]) || []);
    setLoading(false);
  }, [user]);

  useEffect(() => {
    loadEntries();
  }, [loadEntries]);

  useEffect(() => {
    if (!user) {
      setEpisodeNotes([]);
      setEpisodeNotesLoading(false);
      return;
    }
    let cancelled = false;
    setEpisodeNotesLoading(true);
    void (async () => {
      const { data, error: loadError } = await supabase
        .from('episode_notes')
        .select('id,episode_id,content,created_at,updated_at,episode:episodes(id,title,podcast_id,podcast:podcasts(id,title,cover_url))')
        .eq('user_id', user.id)
        .order('updated_at', { ascending: false })
        .limit(200);
      if (!cancelled) {
        if (loadError) setError('تعذّر تحميل ملاحظات الحلقات.');
        setEpisodeNotes((data as unknown as EpisodeNoteRow[]) || []);
        setEpisodeNotesLoading(false);
      }
    })();
    return () => { cancelled = true; };
  }, [user]);

  useEffect(() => {
    if (!user) {
      setReviewAttempts([]);
      setReviewBookmarks([]);
      setPersonalReviewLoading(false);
      return;
    }
    let cancelled = false;
    setPersonalReviewLoading(true);
    void (async () => {
      const [attemptResult, bookmarkResult] = await Promise.all([
        supabase
          .from('episode_review_attempts')
          .select('id,episode_id,score,answers,created_at,episode:episodes(id,title,podcast_id)')
          .eq('user_id', user.id)
          .order('created_at', { ascending: false })
          .limit(200),
        supabase
          .from('episode_bookmarks')
          .select('id,user_id,episode_id,timestamp_seconds,note,created_at,episode:episodes(id,title,podcast_id)')
          .eq('user_id', user.id)
          .order('created_at', { ascending: false })
          .limit(200),
      ]);
      if (cancelled) return;
      if (attemptResult.error) setError('تعذّر تحميل محاولات الاختبار.');
      if (bookmarkResult.error) setError('تعذّر تحميل المقتطفات.');
      setReviewAttempts((attemptResult.data as unknown as ReviewAttemptRow[]) || []);
      setReviewBookmarks((bookmarkResult.data as unknown as BookmarkReviewRow[]) || []);
      setPersonalReviewLoading(false);
    })();
    return () => { cancelled = true; };
  }, [user]);

  useEffect(() => {
    if (!user) {
      setMissions([]);
      setEpisodes([]);
      return;
    }
    let cancelled = false;
    (async () => {
      const [missionResult, episodeResult] = await Promise.all([
        supabase.from('missions').select('id,title').order('title', { ascending: true }).limit(300),
        supabase
          .from('episodes')
          .select('id,title,podcast_id,podcast:podcasts(id,title)')
          .order('published_at', { ascending: false })
          .limit(200),
      ]);
      if (cancelled) return;
      setMissions(
        (missionResult.data || []).map((row) => ({
          id: (row as { id: string }).id,
          title: (row as { title: string }).title,
        })),
      );
      setEpisodes((episodeResult.data || []).map((row) => toEpisodeOption(row as EpisodeRow)));
    })();
    return () => {
      cancelled = true;
    };
  }, [user]);

  // Older entries can point at episodes/missions outside the picker limits.
  useEffect(() => {
    if (!user) return;
    const knownMissionIds = new Set(missions.map((item) => item.id));
    const knownEpisodeIds = new Set(episodes.map((item) => item.id));
    const missingMissionIds = Array.from(
      new Set(entries.map((entry) => entry.linked_mission_id).filter((id): id is string => id !== null && !knownMissionIds.has(id))),
    );
    const missingEpisodeIds = Array.from(
      new Set(entries.map((entry) => entry.linked_episode_id).filter((id): id is string => id !== null && !knownEpisodeIds.has(id))),
    );
    if (!missingMissionIds.length && !missingEpisodeIds.length) return;

    let cancelled = false;
    (async () => {
      const [missionResult, episodeResult] = await Promise.all([
        missingMissionIds.length
          ? supabase.from('missions').select('id,title').in('id', missingMissionIds)
          : null,
        missingEpisodeIds.length
          ? supabase.from('episodes').select('id,title,podcast_id,podcast:podcasts(id,title)').in('id', missingEpisodeIds)
          : null,
      ]);
      if (cancelled) return;
      if (missionResult?.data?.length) {
        setMissions((current) => {
          const seen = new Set(current.map((item) => item.id));
          return [
            ...current,
            ...missionResult.data
              .filter((row) => !seen.has((row as { id: string }).id))
              .map((row) => ({ id: (row as { id: string }).id, title: (row as { title: string }).title })),
          ];
        });
      }
      if (episodeResult?.data?.length) {
        setEpisodes((current) => {
          const seen = new Set(current.map((item) => item.id));
          return [
            ...current,
            ...episodeResult.data
              .map((row) => toEpisodeOption(row as EpisodeRow))
              .filter((item) => !seen.has(item.id)),
          ];
        });
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [entries, episodes, missions, user]);

  useEffect(() => {
    if (!toast) return;
    const timer = window.setTimeout(() => setToast(null), 3500);
    return () => window.clearTimeout(timer);
  }, [toast]);

  useEffect(() => {
    setVisibleCount(8);
  }, [query, moodFilter, range, selectedDate]);

  const sortedEntries = useMemo(
    () =>
      [...entries].sort(
        (a, b) =>
          b.entry_date.localeCompare(a.entry_date) ||
          String(b.created_at || '').localeCompare(String(a.created_at || '')),
      ),
    [entries],
  );

  const entriesByDate = useMemo(() => {
    const map = new Map<string, JournalEntry[]>();
    sortedEntries.forEach((entry) => {
      const list = map.get(entry.entry_date) || [];
      list.push(entry);
      map.set(entry.entry_date, list);
    });
    return map;
  }, [sortedEntries]);

  const stats = useMemo(() => {
    const weekStart = addDays(todayKey, -6);
    const monthStart = addDays(todayKey, -29);
    const counts = new Map<Mood, number>();
    sortedEntries.forEach((entry) => {
      counts.set(entry.mood, (counts.get(entry.mood) || 0) + 1);
    });
    const dominant =
      sortedEntries.length === 0
        ? null
        : moodKeys.reduce<Mood | null>((best, mood) => {
            const bestCount = best ? counts.get(best) || 0 : -1;
            return (counts.get(mood) || 0) > bestCount ? mood : best;
          }, null);
    return {
      total: sortedEntries.length,
      streak: computeStreak(
        sortedEntries.map((entry) => entry.entry_date),
        todayKey,
      ),
      week: sortedEntries.filter((entry) => entry.entry_date >= weekStart).length,
      month: sortedEntries.filter((entry) => entry.entry_date >= monthStart).length,
      dominant,
    };
  }, [sortedEntries, todayKey]);

  const filteredEntries = useMemo(() => {
    const rangeStart = range === 'week' ? addDays(todayKey, -6) : range === 'month' ? addDays(todayKey, -29) : null;
    return sortedEntries.filter((entry) => {
      if (selectedDate && entry.entry_date !== selectedDate) return false;
      if (moodFilter !== 'all' && entry.mood !== moodFilter) return false;
      if (rangeStart && entry.entry_date < rangeStart) return false;
      if (query.trim() && !matchesArabicSearch(entry.content, query)) return false;
      return true;
    });
  }, [sortedEntries, selectedDate, moodFilter, range, query, todayKey]);

  const lastSevenDays = useMemo(
    () => Array.from({ length: 7 }, (_, index) => addDays(todayKey, index - 6)),
    [todayKey],
  );

  const hasFilters = Boolean(query.trim()) || moodFilter !== 'all' || range !== 'all' || Boolean(selectedDate);
  const nf = (value: number) => formatCount(value);

  const clearFilters = () => {
    setQuery('');
    setMoodFilter('all');
    setRange('all');
    setSelectedDate(null);
  };

  const openNew = () => {
    setEditing(null);
    setForm(emptyForm(todayKey));
    setShowForm(true);
    setError(null);
  };

  const openEdit = (entry: JournalEntry) => {
    setEditing(entry);
    setForm({
      entry_date: entry.entry_date,
      mood: entry.mood,
      content: entry.content,
      linked_mission_id: entry.linked_mission_id || '',
      linked_episode_id: entry.linked_episode_id || '',
    });
    setShowForm(true);
    setError(null);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const closeForm = () => {
    setEditing(null);
    setForm(emptyForm(todayKey));
    setShowForm(false);
    setError(null);
  };

  const appendPrompt = (text: string) => {
    setForm((current) => ({
      ...current,
      content: current.content.trim() ? `${current.content.trimEnd()}\n${text}` : text,
    }));
    window.requestAnimationFrame(() => textareaRef.current?.focus());
  };

  const saveEntry = async () => {
    const content = form.content.trim();
    if (!user || !content) return;
    setSaving(true);
    setError(null);

    const payload = {
      entry_date: form.entry_date || todayKey,
      mood: form.mood,
      content,
      linked_mission_id: form.linked_mission_id || null,
      linked_episode_id: form.linked_episode_id || null,
      updated_at: new Date().toISOString(),
    };

    const result = editing
      ? await supabase
          .from('journal_entries')
          .update(payload)
          .eq('id', editing.id)
          .eq('user_id', user.id)
          .select('*')
          .maybeSingle()
      : await supabase
          .from('journal_entries')
          .insert({ ...payload, user_id: user.id })
          .select('*')
          .maybeSingle();

    if (result.error || !result.data) {
      setError('تعذّر حفظ المدخل. تأكد من الاتصال ثم حاول مرة أخرى.');
      setSaving(false);
      return;
    }

    const saved = result.data as JournalEntry;
    setEntries((current) => {
      const next = editing
        ? current.map((entry) => (entry.id === saved.id ? saved : entry))
        : [saved, ...current];
      return next.sort(
        (a, b) =>
          b.entry_date.localeCompare(a.entry_date) ||
          String(b.created_at || '').localeCompare(String(a.created_at || '')),
      );
    });
    if (!editing && form.linked_episode_id) {
      await supabase
        .from('episode_notes')
        .insert({
          user_id: user.id,
          episode_id: form.linked_episode_id,
          content,
        });
    }
    closeForm();
    setToast(editing ? 'تم تعديل المدخل بنجاح' : 'تم حفظ المدخل بنجاح');
    setSaving(false);
  };

  const deleteEntry = async (id: string) => {
    if (!user) return;
    setError(null);
    const { error: deleteError } = await supabase
      .from('journal_entries')
      .delete()
      .eq('id', id)
      .eq('user_id', user.id);
    if (deleteError) {
      setError('تعذّر حذف المدخل. حاول مرة أخرى.');
      return;
    }
    setEntries((current) => current.filter((entry) => entry.id !== id));
    setConfirmDeleteId(null);
    setToast('تم حذف المدخل');
  };

  const saveEpisodeNote = async (note: EpisodeNoteRow) => {
    if (!user) return;
    const content = episodeNoteDraft.trim();
    if (!content) return;
    setError(null);
    const { data, error: updateError } = await supabase
      .from('episode_notes')
      .update({ content, updated_at: new Date().toISOString() })
      .eq('id', note.id)
      .eq('user_id', user.id)
      .select('id,episode_id,content,created_at,updated_at')
      .maybeSingle();
    if (updateError || !data) {
      setError('تعذّر تعديل الملاحظة. حاول مرة أخرى.');
      return;
    }
    setEpisodeNotes((current) =>
      current.map((item) => item.id === note.id ? { ...item, ...(data as unknown as EpisodeNoteRow) } : item),
    );
    setEditingEpisodeNoteId(null);
    setEpisodeNoteDraft('');
    setToast('تم تعديل الملاحظة بنجاح');
  };

  const deleteEpisodeNote = async (noteId: string) => {
    if (!user) return;
    setError(null);
    const { error: deleteError } = await supabase
      .from('episode_notes')
      .delete()
      .eq('id', noteId)
      .eq('user_id', user.id);
    if (deleteError) {
      setError('تعذّر حذف الملاحظة. حاول مرة أخرى.');
      return;
    }
    setEpisodeNotes((current) => current.filter((note) => note.id !== noteId));
    setConfirmDeleteEpisodeNoteId(null);
    setToast('تم حذف ملاحظة الحلقة');
  };

  const exportEntries = () => {
    const blocks = filteredEntries.map((entry) => {
      const mood = moodMeta[entry.mood] || moodMeta.neutral;
      const mission = missions.find((item) => item.id === entry.linked_mission_id)?.title;
      const episode = episodes.find((item) => item.id === entry.linked_episode_id)?.title;
      const links = [mission && `- مهمة: ${mission}`, episode && `- حلقة: ${episode}`].filter(Boolean);
      return [
        `## ${fullDayLabel(entry.entry_date)} — ${mood.label}`,
        '',
        entry.content,
        ...(links.length ? ['', ...links] : []),
      ].join('\n');
    });
    const file = `# مذكرات صدى\n\n${blocks.join('\n\n---\n\n')}\n`;
    const url = URL.createObjectURL(new Blob([file], { type: 'text/markdown;charset=utf-8' }));
    const anchor = document.createElement('a');
    anchor.href = url;
    anchor.download = 'مذكرات-صدى.md';
    anchor.click();
    URL.revokeObjectURL(url);
    setToast('تم تصدير المذكرات المعروضة');
  };

  const filteredEpisodeNotes = useMemo(() => {
    const term = episodeNoteQuery.trim();
    if (!term) return episodeNotes;
    return episodeNotes.filter((note) => {
      const episode = firstRelation(note.episode);
      const podcast = firstRelation(episode?.podcast);
      return matchesArabicSearch(
        `${note.content} ${episode?.title || ''} ${podcast?.title || ''}`,
        term,
      );
    });
  }, [episodeNotes, episodeNoteQuery]);

  const personalReviewItems = useMemo(() => {
    const items: Array<{
      id: string;
      category: Exclude<ReviewCategory, 'all'>;
      title: string;
      text: string;
      date: string;
    }> = [];

    entries.forEach((entry) => {
      const episode = episodes.find((item) => item.id === entry.linked_episode_id);
      const mission = missions.find((item) => item.id === entry.linked_mission_id);
      items.push({
        id: `journal-${entry.id}`,
        category: 'journal',
        title: episode?.title || mission?.title || 'تأمل شخصي',
        text: entry.content,
        date: entry.entry_date,
      });
    });
    episodeNotes.forEach((note) => {
      const episode = firstRelation(note.episode);
      items.push({
        id: `note-${note.id}`,
        category: 'note',
        title: episode?.title || 'ملاحظة حلقة',
        text: note.content,
        date: note.updated_at.slice(0, 10),
      });
    });
    reviewBookmarks.forEach((bookmark) => {
      const episode = firstRelation(bookmark.episode);
      items.push({
        id: `bookmark-${bookmark.id}`,
        category: 'bookmark',
        title: episode?.title || 'مقتطف من الحلقة',
        text: bookmark.note,
        date: bookmark.created_at.slice(0, 10),
      });
    });
    reviewAttempts.forEach((attempt) => {
      const episode = firstRelation(attempt.episode);
      items.push({
        id: `quiz-${attempt.id}`,
        category: 'quiz',
        title: episode?.title || 'اختبار حلقة',
        text: `النتيجة ${attempt.score} من 3`,
        date: attempt.created_at.slice(0, 10),
      });
    });
    return items.sort((left, right) => right.date.localeCompare(left.date));
  }, [entries, episodes, missions, episodeNotes, reviewBookmarks, reviewAttempts]);

  const filteredPersonalReviewItems = useMemo(() =>
    personalReviewItems.filter((item) => {
      if (reviewCategory !== 'all' && item.category !== reviewCategory) return false;
      return !reviewQuery.trim() || matchesArabicSearch(`${item.title} ${item.text}`, reviewQuery);
    }),
  [personalReviewItems, reviewCategory, reviewQuery]);

  return (
    <Layout title="مذكراتي">
      <div className="space-y-6">
        <Card className="bg-gradient-to-br from-primary-600 to-primary-800 text-white">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-4">
              <div className="w-14 h-14 rounded-2xl bg-white/20 flex items-center justify-center flex-shrink-0">
                <BookHeart size={28} />
              </div>
              <div>
                <h2 className="text-xl font-extrabold">مذكراتي اليومية</h2>
                <p className="text-primary-100 text-sm mt-0.5">
                  اكتب أفكارك ومشاعرك واربطها بمهامك وحلقاتك
                </p>
              </div>
            </div>
            {!showForm && (
              <Button
                size="sm"
                variant="secondary"
                leftIcon={<Plus size={16} />}
                onClick={openNew}
                className="border-0 bg-white/20 text-white hover:bg-white/30 dark:bg-white/20 dark:text-white dark:hover:bg-white/30"
              >
                مدخل جديد
              </Button>
            )}
          </div>
        </Card>

        {toast && (
          <div className="flex items-center gap-2 rounded-xl bg-primary-50 dark:bg-primary-900/30 border border-primary-200 dark:border-primary-800 px-4 py-3 text-sm font-semibold text-primary-800 dark:text-primary-200">
            <CheckCircle2 size={18} />
            {toast}
          </div>
        )}
        {error && (
          <div className="flex items-center gap-2 rounded-xl bg-error-500/10 border border-error-500/30 px-4 py-3 text-sm font-semibold text-error-600 dark:text-error-400">
            <AlertCircle size={18} />
            {error}
          </div>
        )}

        <Card>
          <CardHeader
            title="نظرة على رحلتك"
            subtitle="تتحدث الأرقام تلقائياً كل ما أضفت أو عدّلت مدخلاً"
            action={<Badge variant="accent" size="sm">{nf(stats.streak)} يوم متتالي</Badge>}
          />
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
            {[
              { label: 'إجمالي المدخلات', value: nf(stats.total), icon: BookHeart },
              { label: 'هذا الأسبوع', value: nf(stats.week), icon: CalendarDays },
              { label: 'هذا الشهر', value: nf(stats.month), icon: Sparkles },
              {
                label: 'المزاج الغالب',
                value: stats.dominant ? moodMeta[stats.dominant].label : '—',
                icon: Flame,
              },
            ].map(({ label, value, icon: Icon }) => (
              <div
                key={label}
                className="rounded-xl border border-neutral-100 dark:border-neutral-800 bg-neutral-50/70 dark:bg-neutral-900/40 p-3"
              >
                <div className="flex items-center gap-2 text-neutral-500 dark:text-neutral-400 mb-1.5">
                  <Icon size={15} />
                  <span className="text-[11px] font-semibold">{label}</span>
                </div>
                <p className="text-lg font-extrabold text-neutral-900 dark:text-white break-words">{value}</p>
              </div>
            ))}
          </div>

          <div className="mt-5 pt-5 border-t border-neutral-100 dark:border-neutral-800">
            <div className="flex items-center justify-between gap-3 mb-3">
              <p className="text-sm font-bold text-neutral-700 dark:text-neutral-200">آخر ٧ أيام</p>
              <button
                onClick={() => {
                  setSelectedDate(null);
                  setRange('all');
                }}
                className="inline-flex min-h-9 items-center text-xs font-semibold text-primary-600 dark:text-primary-400 hover:underline"
              >
                كل الأيام
              </button>
            </div>
            <div className="grid grid-cols-7 gap-1 sm:gap-2">
              {lastSevenDays.map((day) => {
                const dayEntries = entriesByDate.get(day) || [];
                const isSelected = selectedDate === day;
                return (
                  <button
                    key={day}
                    onClick={() => setSelectedDate(isSelected ? null : day)}
                    aria-label={`تصفية مذكرات ${fullDayLabel(day)}`}
                    className={`rounded-xl border px-1 py-2 text-center transition-all ${
                      isSelected
                        ? 'border-primary-500 bg-primary-50 dark:bg-primary-900/30 ring-1 ring-primary-400'
                        : 'border-neutral-100 dark:border-neutral-800 hover:border-primary-300 dark:hover:border-primary-700'
                    }`}
                  >
                    <span className="block text-[11px] leading-tight text-neutral-500 dark:text-neutral-400 truncate">
                      {dateFromKey(day).toLocaleDateString('ar-EG', { weekday: 'short' })}
                    </span>
                    <span className="block text-sm font-extrabold text-neutral-800 dark:text-neutral-100">
                      {dateFromKey(day).getDate().toLocaleString('ar-EG')}
                    </span>
                    <span className="block text-base leading-5 h-5">
                      {dayEntries.length ? moodMeta[dayEntries[0].mood]?.emoji : '·'}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        </Card>

        <Card>
          <CardHeader
            title="مساحة المراجعة الشخصية"
            subtitle="ملاحظاتك ومقتطفاتك وأسئلة تأملك ونتائج الاختبارات في مكان واحد"
            action={<Badge variant="accent" size="sm">{formatCount(filteredPersonalReviewItems.length)} عنصر</Badge>}
          />

          <div className="mb-4 grid gap-2 sm:grid-cols-[minmax(0,1fr)_auto]">
            <div className="relative">
              <Search className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" size={16} />
              <input
                value={reviewQuery}
                onChange={(event) => setReviewQuery(event.target.value)}
                placeholder="ابحث في المراجعة الشخصية..."
                className="w-full rounded-xl border border-neutral-200 bg-neutral-50 py-2.5 pr-9 pl-3 text-sm outline-none focus:border-primary-400 focus:ring-2 focus:ring-primary-100 dark:border-neutral-700 dark:bg-neutral-900"
              />
            </div>
            <select
              value={reviewCategory}
              onChange={(event) => setReviewCategory(event.target.value as ReviewCategory)}
              aria-label="تصنيف عناصر المراجعة"
              className="rounded-xl border border-neutral-200 bg-white px-3 py-2.5 text-sm font-bold text-neutral-700 outline-none focus:border-primary-400 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-200"
            >
              <option value="all">كل التصنيفات</option>
              <option value="journal">تأملات ومذكرات</option>
              <option value="note">ملاحظات الحلقات</option>
              <option value="bookmark">المقتطفات</option>
              <option value="quiz">الاختبارات</option>
            </select>
          </div>

          {personalReviewLoading ? (
            <div className="flex justify-center py-8">
              <div className="h-8 w-8 animate-spin rounded-full border-4 border-primary-600 border-t-transparent" />
            </div>
          ) : filteredPersonalReviewItems.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-neutral-200 px-5 py-8 text-center dark:border-neutral-800">
              <StickyNote size={28} className="mx-auto mb-2 text-neutral-300 dark:text-neutral-600" />
              <p className="text-sm font-bold text-neutral-600 dark:text-neutral-300">
                {reviewQuery || reviewCategory !== 'all' ? 'لا توجد عناصر مطابقة' : 'مساحة المراجعة فارغة بعد'}
              </p>
            </div>
          ) : (
            <div className="grid gap-3 lg:grid-cols-2">
              {filteredPersonalReviewItems.slice(0, 12).map((item) => {
                const labels: Record<Exclude<ReviewCategory, 'all'>, string> = {
                  journal: 'تأمل',
                  note: 'ملاحظة حلقة',
                  bookmark: 'مقتطف',
                  quiz: 'اختبار',
                };
                return (
                  <article key={item.id} className="rounded-xl border border-neutral-100 bg-neutral-50/70 p-3 dark:border-neutral-800 dark:bg-neutral-900/40">
                    <div className="mb-2 flex items-start justify-between gap-2">
                      <Badge variant="accent" size="sm">{labels[item.category]}</Badge>
                      <time className="text-[10px] text-neutral-500 dark:text-neutral-400">{item.date}</time>
                    </div>
                    <p className="mb-1 text-sm font-bold text-neutral-800 dark:text-neutral-100">{item.title}</p>
                    <p className="line-clamp-3 whitespace-pre-wrap text-sm leading-6 text-neutral-600 dark:text-neutral-300">
                      {item.text}
                    </p>
                  </article>
                );
              })}
            </div>
          )}
        </Card>

        <Card>
          <CardHeader
            title="ملاحظات الحلقات"
            subtitle="أفكارك المرتبطة بالبودكاست والحلقات التي استمعت إليها"
            action={<Badge variant="accent" size="sm">{formatCount(episodeNotes.length)} ملاحظة</Badge>}
          />

          <div className="relative mb-4">
            <Search className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" size={16} />
            <input
              value={episodeNoteQuery}
              onChange={(event) => setEpisodeNoteQuery(event.target.value)}
              placeholder="ابحث في ملاحظات الحلقات..."
              className="w-full rounded-xl border border-neutral-200 bg-neutral-50 py-2.5 pr-9 pl-3 text-sm outline-none focus:border-primary-400 focus:ring-2 focus:ring-primary-100 dark:border-neutral-700 dark:bg-neutral-900"
            />
          </div>

          {episodeNotesLoading ? (
            <div className="flex justify-center py-8">
              <div className="h-8 w-8 animate-spin rounded-full border-4 border-primary-600 border-t-transparent" />
            </div>
          ) : filteredEpisodeNotes.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-neutral-200 px-5 py-8 text-center dark:border-neutral-800">
              <StickyNote size={28} className="mx-auto mb-2 text-neutral-300 dark:text-neutral-600" />
              <p className="text-sm font-bold text-neutral-600 dark:text-neutral-300">
                {episodeNoteQuery ? 'لا توجد ملاحظات مطابقة للبحث' : 'لا توجد ملاحظات حلقات بعد'}
              </p>
              <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">
                افتح أي حلقة واضغط «ملاحظاتي» لحفظ فكرة أو خلاصة من الاستماع
              </p>
            </div>
          ) : (
            <div className="grid gap-3 lg:grid-cols-2">
              {filteredEpisodeNotes.map((note) => {
                const episode = firstRelation(note.episode);
                const podcast = firstRelation(episode?.podcast);
                const podcastId = podcast?.id || episode?.podcast_id;
                const isEditing = editingEpisodeNoteId === note.id;
                const confirmDelete = confirmDeleteEpisodeNoteId === note.id;
                return (
                  <article
                    key={note.id}
                    className="group rounded-2xl border border-neutral-100 bg-gradient-to-br from-white to-neutral-50 p-4 dark:border-neutral-800 dark:from-neutral-900 dark:to-neutral-900/60"
                  >
                    <div className="flex items-start gap-3">
                      <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-400">
                        <Mic size={18} />
                      </div>
                      <div className="min-w-0 flex-1">
                        {podcastId ? (
                          <Link
                            to={`/podcasts/${podcastId}`}
                            className="text-xs font-bold text-primary-600 hover:underline dark:text-primary-400"
                          >
                            {podcast?.title || 'البودكاست'}
                          </Link>
                        ) : (
                          <span className="text-xs font-bold text-neutral-600 dark:text-neutral-400">حلقة صوتية</span>
                        )}
                        <p className="mt-0.5 truncate text-sm font-extrabold text-neutral-900 dark:text-white">
                          {episode?.title || 'حلقة غير متاحة'}
                        </p>
                        <p className="mt-1 text-[11px] text-neutral-500 dark:text-neutral-400">
                          {new Date(note.updated_at || note.created_at).toLocaleDateString('ar-EG', {
                            day: 'numeric',
                            month: 'short',
                            year: 'numeric',
                          })}
                        </p>
                      </div>
                    </div>

                    {isEditing ? (
                      <div className="mt-3 space-y-2">
                        <textarea
                          value={episodeNoteDraft}
                          onChange={(event) => setEpisodeNoteDraft(event.target.value)}
                          rows={4}
                          className="w-full resize-none rounded-xl border border-primary-300 bg-white px-3 py-2 text-sm leading-6 outline-none focus:ring-2 focus:ring-primary-100 dark:border-primary-700 dark:bg-neutral-950"
                        />
                        <div className="flex gap-2">
                          <Button size="sm" onClick={() => void saveEpisodeNote(note)} disabled={!episodeNoteDraft.trim()}>
                            حفظ
                          </Button>
                          <Button
                            size="sm"
                            variant="ghost"
                            onClick={() => {
                              setEditingEpisodeNoteId(null);
                              setEpisodeNoteDraft('');
                            }}
                          >
                            إلغاء
                          </Button>
                        </div>
                      </div>
                    ) : (
                      <>
                        <p className="mt-3 whitespace-pre-wrap text-sm leading-7 text-neutral-700 dark:text-neutral-300">
                          {note.content}
                        </p>
                        <div className="mt-3 flex items-center gap-2">
                          {confirmDelete ? (
                            <>
                              <span className="text-xs font-semibold text-error-600 dark:text-error-400">تأكيد الحذف؟</span>
                              <button
                                onClick={() => void deleteEpisodeNote(note.id)}
                                className="text-xs font-bold text-error-600 hover:underline dark:text-error-400"
                              >
                                حذف نهائي
                              </button>
                              <button
                                onClick={() => setConfirmDeleteEpisodeNoteId(null)}
                                className="text-xs font-bold text-neutral-600 dark:text-neutral-400 hover:underline"
                              >
                                تراجع
                              </button>
                            </>
                          ) : (
                            <>
                              <button
                                onClick={() => {
                                  setEditingEpisodeNoteId(note.id);
                                  setEpisodeNoteDraft(note.content);
                                }}
                                className="inline-flex items-center gap-1 rounded-lg px-2 py-1.5 text-xs font-bold text-primary-600 hover:bg-primary-50 dark:text-primary-400 dark:hover:bg-primary-900/20"
                              >
                                <Pencil size={13} />
                                تعديل
                              </button>
                              <button
                                onClick={() => setConfirmDeleteEpisodeNoteId(note.id)}
                                className="inline-flex items-center gap-1 rounded-lg px-2 py-1.5 text-xs font-bold text-error-600 hover:bg-error-50 dark:text-error-400 dark:hover:bg-error-900/20"
                              >
                                <Trash2 size={13} />
                                حذف
                              </button>
                            </>
                          )}
                        </div>
                      </>
                    )}
                  </article>
                );
              })}
            </div>
          )}
        </Card>

        {showForm && (
          <Card>
            <CardHeader
              title={editing ? 'تعديل المدخل' : 'مدخل جديد'}
              subtitle="اختر التاريخ والمزاج، واربط المدخل بمهمة أو حلقة حقيقية"
              action={
                <Button variant="ghost" size="sm" onClick={closeForm} aria-label="إغلاق النموذج">
                  <X size={18} />
                </Button>
              }
            />
            <div className="space-y-4">
              <div className="grid gap-4 sm:grid-cols-2">
                <div>
                  <label htmlFor="journal-date" className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                    التاريخ
                  </label>
                  <input
                    id="journal-date"
                    type="date"
                    max={todayKey}
                    value={form.entry_date}
                    onChange={(event) => setForm((current) => ({ ...current, entry_date: event.target.value }))}
                    className="w-full px-3 py-2.5 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm focus:outline-none focus:ring-2 focus:ring-primary-400"
                  />
                </div>
                <div>
                  <span className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                    مزاجك
                  </span>
                  <div className="flex gap-1.5 flex-wrap">
                    {moodKeys.map((key) => {
                      const meta = moodMeta[key];
                      return (
                        <button
                          key={key}
                          onClick={() => setForm((current) => ({ ...current, mood: key }))}
                          className={`px-2.5 py-2 rounded-xl text-xs font-semibold transition-all ${
                            form.mood === key
                              ? `${meta.color} ring-2 ring-primary-400 ring-offset-1 dark:ring-offset-neutral-900`
                              : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400'
                          }`}
                        >
                          <span className="text-base ml-1">{meta.emoji}</span>
                          {meta.label}
                        </button>
                      );
                    })}
                  </div>
                </div>
              </div>

              <div>
                <span className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                  أفكار تبدأ منها
                </span>
                <div className="flex gap-2 flex-wrap">
                  {writingPrompts.map((prompt) => (
                    <button
                      key={prompt.label}
                      onClick={() => appendPrompt(prompt.text)}
                      className="rounded-lg border border-primary-200 dark:border-primary-800 bg-primary-50/60 dark:bg-primary-900/20 px-3 py-1.5 text-xs font-semibold text-primary-700 dark:text-primary-300 hover:bg-primary-100 dark:hover:bg-primary-900/40"
                    >
                      {prompt.label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <label htmlFor="journal-content" className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                  ماذا تريد أن تسجل؟
                </label>
                <textarea
                  id="journal-content"
                  ref={textareaRef}
                  value={form.content}
                  onChange={(event) => setForm((current) => ({ ...current, content: event.target.value }))}
                  rows={5}
                  placeholder="اكتب تأملاتك، إنجازاتك، أو أي شيء تريد تذكره..."
                  className="w-full px-4 py-3 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm resize-none focus:outline-none focus:ring-2 focus:ring-primary-400"
                />
              </div>

              <div className="grid gap-4 sm:grid-cols-2">
                <div>
                  <label htmlFor="journal-mission" className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                    ربط بمهمة
                  </label>
                  <select
                    id="journal-mission"
                    value={form.linked_mission_id}
                    onChange={(event) => setForm((current) => ({ ...current, linked_mission_id: event.target.value }))}
                    className="w-full px-3 py-2.5 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm focus:outline-none focus:ring-2 focus:ring-primary-400"
                  >
                    <option value="">بدون ربط</option>
                    {missions.map((mission) => (
                      <option key={mission.id} value={mission.id}>
                        {mission.title}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label htmlFor="journal-episode" className="text-sm font-semibold text-neutral-700 dark:text-neutral-300 mb-2 block">
                    ربط بحلقة
                  </label>
                  <select
                    id="journal-episode"
                    value={form.linked_episode_id}
                    onChange={(event) => setForm((current) => ({ ...current, linked_episode_id: event.target.value }))}
                    className="w-full px-3 py-2.5 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm focus:outline-none focus:ring-2 focus:ring-primary-400"
                  >
                    <option value="">بدون ربط</option>
                    {episodes.map((episode) => (
                      <option key={episode.id} value={episode.id}>
                        {episode.title}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
                <span className="text-xs text-neutral-500 dark:text-neutral-400">{nf(form.content.trim().length)} حرف</span>
                <div className="flex gap-2">
                  <Button onClick={saveEntry} disabled={saving || !form.content.trim()} leftIcon={<CheckCircle2 size={16} />}>
                    {saving ? 'جاري الحفظ...' : editing ? 'حفظ التعديل' : 'حفظ'}
                  </Button>
                  <Button variant="secondary" onClick={closeForm} disabled={saving}>
                    إلغاء
                  </Button>
                </div>
              </div>
            </div>
          </Card>
        )}

        {!showForm && (
          <button
            onClick={openNew}
            className="flex items-center justify-center gap-2 w-full py-4 rounded-xl bg-primary-50 dark:bg-primary-900/20 text-primary-600 dark:text-primary-400 font-semibold hover:bg-primary-100 dark:hover:bg-primary-900/40 transition-all"
          >
            <Plus size={20} />
            إضافة مدخل اليوم
          </button>
        )}

        <Card>
          <div className="space-y-4">
            <div className="relative">
              <Search size={18} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
              <input
                type="search"
                value={query}
                onChange={(event) => setQuery(event.target.value)}
                placeholder="ابحث في مذكراتك"
                className="w-full pr-10 pl-3 py-2.5 rounded-xl border border-neutral-200 dark:border-neutral-700 bg-white dark:bg-neutral-900 text-neutral-900 dark:text-white text-sm focus:outline-none focus:ring-2 focus:ring-primary-400"
              />
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-xs font-semibold text-neutral-600 dark:text-neutral-400">المزاج</span>
              <button
                onClick={() => setMoodFilter('all')}
                className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-semibold transition-all ${
                  moodFilter === 'all'
                    ? 'bg-neutral-800 text-white dark:bg-neutral-200 dark:text-neutral-900'
                    : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400'
                }`}
              >
                الكل
              </button>
              {moodKeys.map((key) => {
                const meta = moodMeta[key];
                return (
                  <button
                    key={key}
                    onClick={() => setMoodFilter(moodFilter === key ? 'all' : key)}
                    className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-semibold transition-all ${
                      moodFilter === key
                        ? `${meta.color} ring-2 ring-primary-400 ring-offset-1 dark:ring-offset-neutral-900`
                        : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400'
                    }`}
                  >
                    <span className="ml-1">{meta.emoji}</span>
                    {meta.label}
                  </button>
                );
              })}
            </div>
            <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
              <div className="flex gap-2 flex-wrap">
                {rangeOptions.map((option) => (
                  <button
                    key={option.key}
                    onClick={() => setRange(option.key)}
                    className={`min-h-9 px-3 py-1.5 rounded-lg text-xs font-semibold transition-all ${
                      range === option.key
                        ? 'bg-primary-600 text-white'
                        : 'bg-neutral-100 dark:bg-neutral-800 text-neutral-600 dark:text-neutral-400 hover:bg-neutral-200 dark:hover:bg-neutral-700'
                    }`}
                  >
                    {option.label}
                  </button>
                ))}
              </div>
              <div className="flex items-center gap-1">
                <Button
                  variant="ghost"
                  size="sm"
                  leftIcon={<Download size={15} />}
                  onClick={exportEntries}
                  disabled={!filteredEntries.length}
                >
                  تصدير المعروض
                </Button>
                {hasFilters && (
                  <Button variant="ghost" size="sm" leftIcon={<X size={15} />} onClick={clearFilters}>
                    مسح الفلاتر
                  </Button>
                )}
              </div>
            </div>
          </div>
        </Card>

        {loading ? (
          <div className="flex items-center justify-center py-20">
            <div className="w-10 h-10 rounded-full border-4 border-primary-600 border-t-transparent animate-spin" />
          </div>
        ) : filteredEntries.length > 0 ? (
          <div className="space-y-3">
            {filteredEntries.slice(0, visibleCount).map((entry) => {
              const meta = moodMeta[entry.mood] || moodMeta.neutral;
              const missionTitle = missions.find((item) => item.id === entry.linked_mission_id)?.title;
              const episodeOption = episodes.find((item) => item.id === entry.linked_episode_id);
              return (
                <Card key={entry.id} className="animate-fade-in-up">
                  <div className="flex items-start justify-between gap-3 mb-3">
                    <div className="flex items-center gap-3 min-w-0">
                      <div className={`w-10 h-10 rounded-xl flex items-center justify-center text-lg flex-shrink-0 ${meta.color}`}>
                        {meta.emoji}
                      </div>
                      <div className="min-w-0">
                        <div className="flex items-center gap-2 flex-wrap">
                          <p className="font-bold text-sm text-neutral-900 dark:text-white">{meta.label}</p>
                          <Badge variant="neutral" size="sm">{relativeDayLabel(entry.entry_date, todayKey)}</Badge>
                        </div>
                        <p className="text-xs text-neutral-500 dark:text-neutral-400 flex items-center gap-1 mt-0.5">
                          <CalendarDays size={11} />
                          {fullDayLabel(entry.entry_date)}
                        </p>
                      </div>
                    </div>
                    <div className="flex items-center gap-1 flex-shrink-0">
                      <button
                        onClick={() => openEdit(entry)}
                        aria-label="تعديل المدخل"
                        className="p-2 rounded-lg text-neutral-500 dark:text-neutral-400 hover:text-primary-600 hover:bg-primary-50 dark:hover:bg-primary-900/20 transition-colors"
                      >
                        <Pencil size={16} />
                      </button>
                      <button
                        onClick={() => setConfirmDeleteId(confirmDeleteId === entry.id ? null : entry.id)}
                        aria-label="حذف المدخل"
                        className="p-2 rounded-lg text-neutral-500 dark:text-neutral-400 hover:text-error-500 hover:bg-error-500/10 transition-colors"
                      >
                        <Trash2 size={16} />
                      </button>
                    </div>
                  </div>

                  {confirmDeleteId === entry.id && (
                    <div className="mb-3 flex flex-wrap items-center justify-between gap-2 rounded-xl bg-error-500/10 px-3 py-2 text-sm text-error-600 dark:text-error-400">
                      <span className="font-semibold">حذف هذا المدخل نهائياً؟</span>
                      <div className="flex gap-2">
                        <button
                          onClick={() => deleteEntry(entry.id)}
                          className="rounded-lg bg-error-600 px-3 py-1.5 text-xs font-bold text-white hover:bg-error-700"
                        >
                          تأكيد الحذف
                        </button>
                        <button
                          onClick={() => setConfirmDeleteId(null)}
                          className="rounded-lg px-3 py-1.5 text-xs font-bold text-neutral-600 dark:text-neutral-400 hover:text-neutral-700 dark:hover:text-neutral-300"
                        >
                          إلغاء
                        </button>
                      </div>
                    </div>
                  )}

                  <p className="text-sm text-neutral-700 dark:text-neutral-300 leading-relaxed whitespace-pre-wrap break-words">
                    {entry.content}
                  </p>

                  {(entry.linked_mission_id || entry.linked_episode_id) && (
                    <div className="flex flex-wrap gap-2 mt-3 pt-3 border-t border-neutral-100 dark:border-neutral-800">
                      {entry.linked_mission_id && (
                        <Link
                          to="/missions"
                          className="inline-flex items-center gap-1.5 rounded-lg bg-primary-50 dark:bg-primary-900/20 px-2.5 py-1.5 text-xs font-semibold text-primary-700 dark:text-primary-300 hover:bg-primary-100 dark:hover:bg-primary-900/40"
                        >
                          <Target size={12} />
                          {missionTitle || 'مهمة غير متاحة'}
                        </Link>
                      )}
                      {entry.linked_episode_id && (
                        <Link
                          to={episodeOption?.podcastId ? `/podcasts/${episodeOption.podcastId}` : '/podcasts'}
                          className="inline-flex items-center gap-1.5 rounded-lg bg-accent-500/10 px-2.5 py-1.5 text-xs font-semibold text-accent-600 dark:text-accent-400 hover:bg-accent-500/20"
                        >
                          <Mic size={12} />
                          {episodeOption?.title || 'حلقة غير متاحة'}
                        </Link>
                      )}
                    </div>
                  )}
                </Card>
              );
            })}

            {filteredEntries.length > visibleCount && (
              <Button
                variant="secondary"
                fullWidth
                onClick={() => setVisibleCount((count) => count + 8)}
              >
                عرض المزيد ({nf(filteredEntries.length - visibleCount)})
              </Button>
            )}
          </div>
        ) : entries.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <div className="w-20 h-20 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-4">
              <BookHeart size={36} />
            </div>
            <h3 className="text-lg font-bold text-neutral-600 dark:text-neutral-300">لا توجد مذكرات</h3>
            <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">ابدأ بكتابة أول تأمل لك اليوم</p>
            <Button size="sm" variant="outline" leftIcon={<Plus size={15} />} onClick={openNew} className="mt-4">
              إضافة مدخل
            </Button>
          </div>
        ) : (
          <div className="flex flex-col items-center justify-center py-20 text-center">
            <div className="w-20 h-20 rounded-full bg-neutral-100 dark:bg-neutral-800 flex items-center justify-center text-neutral-500 dark:text-neutral-400 mb-4">
              <Search size={36} />
            </div>
            <h3 className="text-lg font-bold text-neutral-600 dark:text-neutral-300">لا توجد نتائج مطابقة</h3>
            <p className="text-sm text-neutral-500 dark:text-neutral-400 mt-1">جرّب تغيير البحث أو الفلاتر</p>
            <Button size="sm" variant="outline" onClick={clearFilters} className="mt-4">
              مسح الفلاتر
            </Button>
          </div>
        )}
      </div>
    </Layout>
  );
}
