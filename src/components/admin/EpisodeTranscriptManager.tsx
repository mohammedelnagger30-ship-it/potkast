import { useCallback, useEffect, useMemo, useState, type ChangeEvent } from 'react';
import { AlertCircle, FileUp, Loader2, Save, Search, Trash2 } from 'lucide-react';
import { Card, CardHeader } from '@/components/ui';
import { parseEpisodeTranscript, formatEpisodeTranscript, type EpisodeTranscriptSegment } from '@/lib/episodeTranscript';
import { supabase } from '@/lib/supabase';

interface EpisodeOption {
  id: string;
  title: string;
  duration_seconds: number | null;
}

const PAGE_SIZE = 1000;

export function EpisodeTranscriptManager() {
  const [episodes, setEpisodes] = useState<EpisodeOption[]>([]);
  const [selectedId, setSelectedId] = useState('');
  const [search, setSearch] = useState('');
  const [transcriptText, setTranscriptText] = useState('');
  const [existingCount, setExistingCount] = useState(0);
  const [loadingEpisodes, setLoadingEpisodes] = useState(true);
  const [loadingTranscript, setLoadingTranscript] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const selectedEpisode = episodes.find((episode) => episode.id === selectedId);
  const filteredEpisodes = useMemo(() => {
    const query = search.trim().toLocaleLowerCase('ar');
    return query
      ? episodes.filter((episode) => episode.title.toLocaleLowerCase('ar').includes(query))
      : episodes;
  }, [episodes, search]);

  const loadEpisodes = useCallback(async () => {
    setLoadingEpisodes(true);
    setError(null);
    try {
      const { data, error: loadError } = await supabase
        .from('episodes')
        .select('id,title,duration_seconds')
        .order('published_at', { ascending: false })
        .limit(2000);
      if (loadError) throw loadError;
      setEpisodes((data || []) as EpisodeOption[]);
    } catch (loadError) {
      console.error('Loading transcript episode list failed:', loadError);
      setError(loadError instanceof Error ? loadError.message : 'تعذّر تحميل قائمة الحلقات.');
    } finally {
      setLoadingEpisodes(false);
    }
  }, []);

  useEffect(() => { void loadEpisodes(); }, [loadEpisodes]);

  useEffect(() => {
    if (!selectedId) {
      setTranscriptText('');
      setExistingCount(0);
      return undefined;
    }

    let active = true;
    setLoadingTranscript(true);
    setError(null);
    setNotice(null);

    void (async () => {
      const segments: EpisodeTranscriptSegment[] = [];
      for (let offset = 0; ; offset += PAGE_SIZE) {
        const { data, error: loadError } = await supabase
          .from('episode_transcript_segments')
          .select('start_ms,end_ms,content')
          .eq('episode_id', selectedId)
          .order('start_ms', { ascending: true })
          .range(offset, offset + PAGE_SIZE - 1);
        if (loadError) throw loadError;
        const page = (data || []) as EpisodeTranscriptSegment[];
        segments.push(...page);
        if (page.length < PAGE_SIZE) break;
      }

      if (!active) return;
      setExistingCount(segments.length);
      setTranscriptText(segments.length ? formatEpisodeTranscript(segments) : '');
    })().catch((loadError: unknown) => {
      if (!active) return;
      console.error('Loading episode transcript failed:', loadError);
      setError(loadError instanceof Error ? loadError.message : 'تعذّر تحميل تفريغ الحلقة.');
    }).finally(() => {
      if (active) setLoadingTranscript(false);
    });

    return () => { active = false; };
  }, [selectedId]);

  const importFile = async (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file) return;
    setError(null);
    try {
      if (file.size > 4 * 1024 * 1024) {
        throw new Error('حجم ملف التفريغ يتجاوز الحد المسموح (4 ميجابايت).');
      }
      setTranscriptText(await file.text());
      setNotice(`تم تحميل ${file.name}. راجع التوقيتات ثم احفظ التفريغ.`);
    } catch (fileError) {
      setError(fileError instanceof Error ? fileError.message : 'تعذّر قراءة ملف التفريغ.');
    }
  };

  const saveTranscript = async () => {
    if (!selectedEpisode) return;
    setSaving(true);
    setError(null);
    setNotice(null);
    try {
      let segments: EpisodeTranscriptSegment[] = [];
      if (transcriptText.trim()) {
        segments = parseEpisodeTranscript(transcriptText, selectedEpisode.duration_seconds || undefined);
      } else if (existingCount > 0 && !window.confirm('هل تريد حذف التفريغ النصي لهذه الحلقة؟')) {
        return;
      }

      const { data, error: saveError } = await supabase.rpc('admin_replace_episode_transcript', {
        p_episode_id: selectedEpisode.id,
        p_segments: segments,
      });
      if (saveError) throw saveError;
      const savedCount = Number(data);
      setExistingCount(savedCount);
      setNotice(savedCount > 0 ? `تم حفظ ${savedCount} مقطعاً زمنياً.` : 'تم حذف التفريغ النصي.');
    } catch (saveError) {
      console.error('Saving episode transcript failed:', saveError);
      setError(saveError instanceof Error ? saveError.message : 'تعذّر حفظ التفريغ النصي.');
    } finally {
      setSaving(false);
    }
  };

  return (
    <Card>
      <CardHeader
        title="التفريغ النصي المتزامن"
        subtitle="استورد ملف WebVTT أو SRT بمقاطع زمنية، ليتمكن المستمع من البحث والقفز إلى موضع الكلام."
      />

      <div className="space-y-4">
        <div className="grid gap-3 sm:grid-cols-[minmax(0,1fr)_minmax(0,1fr)]">
          <label className="block text-xs font-bold text-neutral-500 dark:text-neutral-400">
            ابحث عن الحلقة
            <span className="relative mt-1.5 block">
              <Search size={15} className="absolute right-3 top-1/2 -translate-y-1/2 text-neutral-500 dark:text-neutral-400" />
              <input
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="اسم الحلقة"
                className="w-full rounded-xl border border-neutral-200 bg-white py-2.5 pr-9 pl-3 text-sm text-neutral-900 outline-none focus:border-primary-400 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
              />
            </span>
          </label>

          <label className="block text-xs font-bold text-neutral-500 dark:text-neutral-400">
            الحلقة ({filteredEpisodes.length})
            <select
              value={selectedId}
              onChange={(event) => setSelectedId(event.target.value)}
              disabled={loadingEpisodes}
              className="mt-1.5 w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 text-sm text-neutral-900 outline-none focus:border-primary-400 disabled:opacity-60 dark:border-neutral-700 dark:bg-neutral-900 dark:text-white"
            >
              <option value="">{loadingEpisodes ? 'جارٍ تحميل الحلقات…' : 'اختر حلقة'}</option>
              {filteredEpisodes.map((episode) => (
                <option key={episode.id} value={episode.id}>{episode.title}</option>
              ))}
            </select>
          </label>
        </div>

        {selectedId && (
          <>
            <div className="flex flex-wrap items-center justify-between gap-2">
              <p className="text-xs text-neutral-500 dark:text-neutral-400">
                {loadingTranscript
                  ? 'جارٍ تحميل التفريغ الحالي…'
                  : existingCount > 0
                    ? `${existingCount} مقطع محفوظ`
                    : 'لا يوجد تفريغ محفوظ لهذه الحلقة'}
              </p>
              <label className="inline-flex cursor-pointer items-center gap-2 rounded-xl border border-neutral-200 bg-white px-3 py-2 text-xs font-bold text-neutral-700 transition-colors hover:border-primary-300 dark:border-neutral-700 dark:bg-neutral-900 dark:text-neutral-200">
                <FileUp size={15} />
                استيراد VTT / SRT
                <input
                  type="file"
                  accept=".vtt,.srt,text/vtt,application/x-subrip,text/plain"
                  onChange={(event) => { void importFile(event); }}
                  className="sr-only"
                />
              </label>
            </div>

            <textarea
              value={transcriptText}
              onChange={(event) => setTranscriptText(event.target.value)}
              disabled={loadingTranscript || saving}
              dir="auto"
              rows={16}
              spellCheck={false}
              placeholder={'WEBVTT\n\n00:00:01.000 --> 00:00:03.500\nنص المقطع الأول'}
              className="w-full rounded-xl border border-neutral-200 bg-neutral-50 p-3 font-mono text-xs leading-6 text-neutral-800 outline-none focus:border-primary-400 disabled:opacity-60 dark:border-neutral-700 dark:bg-neutral-950 dark:text-neutral-200"
            />

            <p className="text-[11px] leading-5 text-neutral-500 dark:text-neutral-400">
              يقبل WebVTT وSRT؛ سيحوّل التطبيق المقاطع إلى توقيتات دقيقة. لا يُنشأ التفريغ آلياً من الصوت—استورد نصاً مراجعاً.
            </p>

            <button
              type="button"
              onClick={() => { void saveTranscript(); }}
              disabled={saving || loadingTranscript}
              className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white transition-colors hover:bg-primary-700 disabled:cursor-not-allowed disabled:opacity-60"
            >
              {saving ? <Loader2 size={16} className="animate-spin" /> : existingCount > 0 && !transcriptText.trim() ? <Trash2 size={16} /> : <Save size={16} />}
              {saving ? 'جارٍ الحفظ…' : existingCount > 0 && !transcriptText.trim() ? 'حذف التفريغ' : 'حفظ التفريغ'}
            </button>
          </>
        )}

        {error && (
          <p role="alert" className="flex items-start gap-2 text-sm text-rose-600 dark:text-rose-400">
            <AlertCircle size={16} className="mt-0.5 shrink-0" />
            {error}
          </p>
        )}
        {notice && <p role="status" className="text-sm font-bold text-emerald-700 dark:text-emerald-400">{notice}</p>}
      </div>
    </Card>
  );
}
