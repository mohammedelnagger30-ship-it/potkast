import { useEffect, useMemo, useState } from 'react';
import { BookmarkPlus, Loader2, Search, TextSearch } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { Card } from '@/components/ui';
import { useAuth } from '@/context/AuthContext';
import { normalizeTranscriptSearch, type EpisodeTranscriptSegment } from '@/lib/episodeTranscript';
import { supabase } from '@/lib/supabase';
import type { EpisodeBookmark } from '@/types/features';
import { formatTime } from '@/types/podcast';

interface EpisodeTranscriptPanelProps {
  episodeId: string;
  currentTime: number;
  isPlaying: boolean;
  onSeekTo: (seconds: number) => void;
  onStartPlayback: () => void;
  onBookmarkCreated: (bookmark: EpisodeBookmark) => void;
}

const PAGE_SIZE = 1000;
const INITIAL_VISIBLE_RESULTS = 100;

export function EpisodeTranscriptPanel({
  episodeId,
  currentTime,
  isPlaying,
  onSeekTo,
  onStartPlayback,
  onBookmarkCreated,
}: EpisodeTranscriptPanelProps) {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [segments, setSegments] = useState<EpisodeTranscriptSegment[]>([]);
  const [query, setQuery] = useState('');
  const [visibleCount, setVisibleCount] = useState(INITIAL_VISIBLE_RESULTS);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [savingAt, setSavingAt] = useState<number | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setSegments([]);
    setQuery('');
    setVisibleCount(INITIAL_VISIBLE_RESULTS);
    setError(null);
    setNotice(null);

    if (!episodeId || episodeId.includes(':')) {
      setLoading(false);
      return () => { active = false; };
    }

    setLoading(true);
    void (async () => {
      const loaded: EpisodeTranscriptSegment[] = [];
      for (let offset = 0; ; offset += PAGE_SIZE) {
        const { data, error: loadError } = await supabase
          .from('episode_transcript_segments')
          .select('start_ms,end_ms,content')
          .eq('episode_id', episodeId)
          .order('start_ms', { ascending: true })
          .range(offset, offset + PAGE_SIZE - 1);
        if (loadError) throw loadError;
        const page = (data || []) as EpisodeTranscriptSegment[];
        loaded.push(...page);
        if (page.length < PAGE_SIZE) break;
      }
      if (active) setSegments(loaded);
    })().catch((loadError: unknown) => {
      if (!active) return;
      console.error('Loading episode transcript failed:', loadError);
      setError(loadError instanceof Error ? loadError.message : 'تعذّر تحميل تفريغ الحلقة.');
    }).finally(() => {
      if (active) setLoading(false);
    });

    return () => { active = false; };
  }, [episodeId]);

  const normalizedQuery = normalizeTranscriptSearch(query);
  const results = useMemo(() => {
    if (!normalizedQuery) return segments;
    return segments.filter((segment) => normalizeTranscriptSearch(segment.content).includes(normalizedQuery));
  }, [normalizedQuery, segments]);
  const visibleResults = results.slice(0, visibleCount);
  const activeStartMs = useMemo(() => {
    const position = currentTime * 1000;
    let active: number | null = null;
    for (const segment of segments) {
      if (segment.start_ms > position) break;
      if (position < segment.end_ms) active = segment.start_ms;
    }
    return active;
  }, [currentTime, segments]);

  const handleSeek = (segment: EpisodeTranscriptSegment) => {
    onSeekTo(segment.start_ms / 1000);
    if (!isPlaying) onStartPlayback();
  };

  const handleSaveExcerpt = async (segment: EpisodeTranscriptSegment) => {
    if (!user) {
      navigate('/auth');
      return;
    }
    setSavingAt(segment.start_ms);
    setError(null);
    setNotice(null);
    try {
      const { data, error: saveError } = await supabase
        .from('episode_bookmarks')
        .insert({
          user_id: user.id,
          episode_id: episodeId,
          timestamp_seconds: Math.floor(segment.start_ms / 1000),
          note: `مقتطف من التفريغ: ${segment.content.slice(0, 500)}`,
        })
        .select('*')
        .single();
      if (saveError) throw saveError;
      onBookmarkCreated(data as EpisodeBookmark);
      setNotice(`تم حفظ المقتطف عند ${formatTime(segment.start_ms / 1000)}.`);
    } catch (saveError) {
      console.error('Saving transcript excerpt failed:', saveError);
      setError(saveError instanceof Error ? saveError.message : 'تعذّر حفظ المقتطف.');
    } finally {
      setSavingAt(null);
    }
  };

  return (
    <Card className="mt-5">
      <div className="mb-4 flex items-center gap-2">
        <TextSearch size={18} className="text-primary-600 dark:text-primary-400" />
        <div>
          <h3 className="text-sm font-extrabold text-neutral-900 dark:text-white">تفريغ الحلقة</h3>
          <p className="text-[11px] text-neutral-500 dark:text-neutral-400">
            {loading ? 'جارٍ تحميل المقاطع…' : `${segments.length} مقطعاً زمنياً`}
          </p>
        </div>
      </div>

      {segments.length > 0 && (
        <>
          <label className="relative mb-3 block">
            <Search size={15} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
            <input
              value={query}
              onChange={(event) => {
                setQuery(event.target.value);
                setVisibleCount(INITIAL_VISIBLE_RESULTS);
              }}
              type="search"
              placeholder="ابحث في كلام الحلقة"
              aria-label="ابحث في تفريغ الحلقة"
              className="w-full rounded-xl border border-neutral-200 bg-white py-2.5 pr-9 pl-3 text-sm text-neutral-900 outline-none focus:border-primary-400 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
            />
          </label>

          <p className="mb-2 text-[11px] text-neutral-500 dark:text-neutral-400" aria-live="polite">
            {normalizedQuery ? `${results.length} نتيجة` : 'اضغط على أي مقطع للانتقال إلى وقته'}
          </p>

          <div className="max-h-[28rem] space-y-2 overflow-y-auto pe-1">
            {visibleResults.map((segment) => {
              const isActive = activeStartMs === segment.start_ms;
              return (
                <div
                  key={segment.start_ms}
                  className={`flex items-start gap-2 rounded-xl border p-3 transition-colors ${
                    isActive
                      ? 'border-primary-300 bg-primary-50 dark:border-primary-800 dark:bg-primary-900/20'
                      : 'border-neutral-100 bg-neutral-50/80 dark:border-neutral-800 dark:bg-neutral-900/70'
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => handleSeek(segment)}
                    aria-label={`تشغيل المقطع عند ${formatTime(segment.start_ms / 1000)}`}
                    className="shrink-0 rounded-lg bg-white px-2 py-1 text-[11px] font-bold text-primary-700 shadow-sm dark:bg-neutral-800 dark:text-primary-300"
                  >
                    {formatTime(segment.start_ms / 1000)}
                  </button>
                  <button
                    type="button"
                    onClick={() => handleSeek(segment)}
                    className="min-w-0 flex-1 text-start text-sm leading-6 text-neutral-700 dark:text-neutral-200"
                  >
                    {segment.content}
                  </button>
                  <button
                    type="button"
                    onClick={() => { void handleSaveExcerpt(segment); }}
                    disabled={savingAt !== null}
                    title="حفظ كمقتطف"
                    aria-label={`حفظ المقطع عند ${formatTime(segment.start_ms / 1000)} كمقتطف`}
                    className="shrink-0 rounded-lg p-1.5 text-neutral-500 dark:text-neutral-400 transition-colors hover:bg-white hover:text-primary-600 disabled:opacity-50 dark:hover:bg-neutral-800"
                  >
                    {savingAt === segment.start_ms
                      ? <Loader2 size={16} className="animate-spin" />
                      : <BookmarkPlus size={16} />}
                  </button>
                </div>
              );
            })}
            {results.length === 0 && (
              <p className="rounded-xl bg-neutral-50 px-3 py-5 text-center text-sm text-neutral-500 dark:text-neutral-400 dark:bg-neutral-900">
                لا توجد مقاطع تطابق البحث.
              </p>
            )}
          </div>

          {visibleCount < results.length && (
            <button
              type="button"
              onClick={() => setVisibleCount((count) => count + INITIAL_VISIBLE_RESULTS)}
              className="mt-3 w-full rounded-xl border border-neutral-200 px-3 py-2 text-xs font-bold text-neutral-600 hover:border-primary-300 hover:text-primary-600 dark:border-neutral-700 dark:text-neutral-300"
            >
              عرض المزيد ({results.length - visibleCount})
            </button>
          )}
        </>
      )}

      {!loading && segments.length === 0 && !error && (
        <p className="rounded-xl bg-neutral-50 px-3 py-4 text-sm text-neutral-500 dark:bg-neutral-900 dark:text-neutral-400">
          لا يتوفر تفريغ نصي لهذه الحلقة حالياً.
        </p>
      )}
      {error && <p role="alert" className="mt-3 text-sm text-rose-600 dark:text-rose-400">{error}</p>}
      {notice && <p role="status" className="mt-3 text-sm font-bold text-emerald-700 dark:text-emerald-400">{notice}</p>}
    </Card>
  );
}
