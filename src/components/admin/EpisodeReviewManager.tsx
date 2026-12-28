import { useCallback, useEffect, useMemo, useState } from 'react';
import { AlertCircle, BookOpenCheck, Check, Loader2, Save } from 'lucide-react';
import { Card, CardHeader } from '@/components/ui';
import { supabase } from '@/lib/supabase';

interface EpisodeOption {
  id: string;
  title: string;
  duration_seconds: number;
  intro_end_seconds: number | null;
  outro_start_seconds: number | null;
  podcast: { title: string } | { title: string }[] | null;
}

interface EpisodeReview {
  episode_id: string;
  key_point_1: string;
  key_point_2: string;
  key_point_3: string;
  practical_idea: string;
  reflection_question: string;
  question_1: string;
  options_1: string[];
  correct_option_1: number;
  explanation_1: string;
  question_2: string;
  options_2: string[];
  correct_option_2: number;
  explanation_2: string;
  question_3: string;
  options_3: string[];
  correct_option_3: number;
  explanation_3: string;
  source_label: string;
  source_url: string;
  completion_threshold: number;
  is_published: boolean;
}

type TextField =
  | 'key_point_1' | 'key_point_2' | 'key_point_3'
  | 'practical_idea' | 'reflection_question'
  | 'question_1' | 'question_2' | 'question_3'
  | 'explanation_1' | 'explanation_2' | 'explanation_3'
  | 'source_label' | 'source_url';

const blankReview = (episodeId = ''): EpisodeReview => ({
  episode_id: episodeId,
  key_point_1: '',
  key_point_2: '',
  key_point_3: '',
  practical_idea: '',
  reflection_question: '',
  question_1: '',
  options_1: ['', '', '', ''],
  correct_option_1: 1,
  explanation_1: '',
  question_2: '',
  options_2: ['', '', '', ''],
  correct_option_2: 1,
  explanation_2: '',
  question_3: '',
  options_3: ['', '', '', ''],
  correct_option_3: 1,
  explanation_3: '',
  source_label: '',
  source_url: '',
  completion_threshold: 90,
  is_published: false,
});

const inputClass = 'w-full rounded-xl border border-neutral-200 bg-white px-3 py-2.5 text-sm outline-none focus:border-primary-500 dark:border-neutral-700 dark:bg-neutral-900';

export function EpisodeReviewManager() {
  const [episodes, setEpisodes] = useState<EpisodeOption[]>([]);
  const [reviews, setReviews] = useState<EpisodeReview[]>([]);
  const [selectedId, setSelectedId] = useState('');
  const [search, setSearch] = useState('');
  const [form, setForm] = useState<EpisodeReview>(blankReview());
  const [introEndSeconds, setIntroEndSeconds] = useState<number | null>(null);
  const [outroStartSeconds, setOutroStartSeconds] = useState<number | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [episodeResult, reviewResult] = await Promise.all([
        supabase
          .from('episodes')
          .select('id,title,duration_seconds,intro_end_seconds,outro_start_seconds,podcast:podcasts(title)')
          .order('published_at', { ascending: false })
          .limit(2000),
        supabase.from('episode_learning_reviews').select('*').order('updated_at', { ascending: false }).limit(2000),
      ]);
      if (episodeResult.error) throw episodeResult.error;
      if (reviewResult.error) throw reviewResult.error;
      setEpisodes((episodeResult.data || []) as EpisodeOption[]);
      setReviews((reviewResult.data || []) as EpisodeReview[]);
    } catch (err) {
      console.error('Loading episode review editor failed:', err);
      setError(err instanceof Error ? err.message : 'تعذّر تحميل بيانات مراجعات الحلقات.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { void loadData(); }, [loadData]);

  useEffect(() => {
    if (!selectedId) {
      setForm(blankReview());
      return;
    }
    const existing = reviews.find((review) => review.episode_id === selectedId);
    setForm(existing ? { ...existing } : blankReview(selectedId));
    setError(null);
    setNotice(null);
  }, [selectedId, reviews]);

  useEffect(() => {
    const episode = episodes.find((item) => item.id === selectedId);
    setIntroEndSeconds(episode?.intro_end_seconds ?? null);
    setOutroStartSeconds(episode?.outro_start_seconds ?? null);
  }, [selectedId, episodes]);

  const visibleEpisodes = useMemo(() => {
    const normalized = search.trim().toLocaleLowerCase('ar');
    return episodes.filter((episode) => {
      const podcast = Array.isArray(episode.podcast) ? episode.podcast[0]?.title : episode.podcast?.title;
      return !normalized || `${episode.title} ${podcast || ''}`.toLocaleLowerCase('ar').includes(normalized);
    }).slice(0, 100);
  }, [episodes, search]);

  const updateText = (key: TextField, value: string) => {
    setForm((current) => ({ ...current, [key]: value }));
  };

  const updateOption = (question: 1 | 2 | 3, option: number, value: string) => {
    const key = `options_${question}` as 'options_1' | 'options_2' | 'options_3';
    setForm((current) => ({
      ...current,
      [key]: current[key].map((item, index) => index === option ? value : item),
    }));
  };

  const saveReview = async () => {
    if (!form.episode_id) return;
    setSaving(true);
    setError(null);
    setNotice(null);
    try {
      const requiredText = [
        form.key_point_1, form.key_point_2, form.key_point_3, form.practical_idea,
        form.reflection_question, form.question_1, form.question_2, form.question_3,
        form.explanation_1, form.explanation_2, form.explanation_3, form.source_label,
        ...form.options_1, ...form.options_2, ...form.options_3,
      ];
      if (requiredText.some((value) => !value.trim())) {
        throw new Error('أكمل النقاط الثلاث وفكرة التطبيق وسؤال التأمل والأسئلة والاختيارات والتفسيرات واسم المصدر.');
      }
      let source: URL;
      try {
        source = new URL(form.source_url.trim());
      } catch {
        throw new Error('أدخل رابط مصدر صحيحاً يبدأ بـ https://');
      }
      if (source.protocol !== 'https:') throw new Error('رابط المصدر يجب أن يبدأ بـ https://');
      if (!Number.isInteger(form.completion_threshold) || form.completion_threshold < 50 || form.completion_threshold > 100) {
        throw new Error('نسبة فتح المراجعة يجب أن تكون بين 50 و100.');
      }
      const { data: authData, error: authError } = await supabase.auth.getUser();
      if (authError) throw authError;
      const payload = {
        ...form,
        source_url: form.source_url.trim(),
        source_label: form.source_label.trim(),
        created_by: authData.user?.id,
        updated_at: new Date().toISOString(),
      };
      if (!payload.created_by) throw new Error('سجّل الدخول من جديد قبل الحفظ.');
      const { data, error: saveError } = await supabase
        .from('episode_learning_reviews')
        .upsert(payload, { onConflict: 'episode_id' })
        .select('*')
        .single();
      if (saveError) throw saveError;
      setReviews((current) => [data as EpisodeReview, ...current.filter((item) => item.episode_id !== form.episode_id)]);
      setNotice(form.is_published ? 'تم حفظ المراجعة ونشرها.' : 'تم حفظ المسودة. لن تظهر للمستمعين قبل نشرها.');
    } catch (err) {
      console.error('Saving episode review failed:', err);
      setError(err instanceof Error ? err.message : 'تعذّر حفظ المراجعة.');
    } finally {
      setSaving(false);
    }
  };

  const saveSkipMarkers = async () => {
    const episode = episodes.find((item) => item.id === selectedId);
    if (!selectedId || !episode) return;
    setSaving(true);
    setError(null);
    setNotice(null);
    try {
      const markers = [introEndSeconds, outroStartSeconds];
      if (markers.some((value) => value !== null && (!Number.isInteger(value) || value < 0))) {
        throw new Error('أدخل أوقاتًا صحيحة بالثواني أو اترك الحقل فارغًا.');
      }
      if (markers.some((value) => value !== null && episode.duration_seconds > 0 && value >= episode.duration_seconds)) {
        throw new Error('وقت التخطي يجب أن يكون قبل نهاية الحلقة.');
      }
      if (introEndSeconds !== null && outroStartSeconds !== null && introEndSeconds >= outroStartSeconds) {
        throw new Error('نهاية المقدمة يجب أن تسبق بداية الخاتمة.');
      }

      const { data, error: updateError } = await supabase
        .from('episodes')
        .update({
          intro_end_seconds: introEndSeconds,
          outro_start_seconds: outroStartSeconds,
        })
        .eq('id', selectedId)
        .select('id,intro_end_seconds,outro_start_seconds')
        .single();
      if (updateError) throw updateError;
      setEpisodes((current) => current.map((item) => (
        item.id === selectedId
          ? {
            ...item,
            intro_end_seconds: data.intro_end_seconds,
            outro_start_seconds: data.outro_start_seconds,
          }
          : item
      )));
      setNotice('تم حفظ نقاط تخطي المقدمة والخاتمة.');
    } catch (err) {
      console.error('Saving episode skip markers failed:', err);
      setError(err instanceof Error ? err.message : 'تعذّر حفظ نقاط التخطي.');
    } finally {
      setSaving(false);
    }
  };

  const removeReview = async () => {
    if (!selectedId || !window.confirm('حذف مراجعة هذه الحلقة نهائياً؟')) return;
    setSaving(true);
    setError(null);
    setNotice(null);
    const { error: deleteError } = await supabase
      .from('episode_learning_reviews')
      .delete()
      .eq('episode_id', selectedId);
    if (deleteError) {
      setError(deleteError.message);
    } else {
      setReviews((current) => current.filter((item) => item.episode_id !== selectedId));
      setForm(blankReview(selectedId));
      setNotice('تم حذف المراجعة.');
    }
    setSaving(false);
  };

  const questionFields = ([1, 2, 3] as const).map((question) => {
    const textKey = `question_${question}` as 'question_1' | 'question_2' | 'question_3';
    const optionsKey = `options_${question}` as 'options_1' | 'options_2' | 'options_3';
    const answerKey = `correct_option_${question}` as 'correct_option_1' | 'correct_option_2' | 'correct_option_3';
    const explanationKey = `explanation_${question}` as 'explanation_1' | 'explanation_2' | 'explanation_3';
    return (
      <fieldset key={question} className="space-y-2 rounded-xl border border-neutral-200 p-3 dark:border-neutral-700">
        <legend className="px-1 text-sm font-bold">السؤال {question}</legend>
        <input className={inputClass} value={form[textKey]} onChange={(event) => updateText(textKey, event.target.value)} placeholder="نص السؤال" />
        {form[optionsKey].map((option, index) => (
          <div key={index} className="flex items-center gap-2">
            <input
              type="radio"
              name={`answer-${question}`}
              checked={form[answerKey] === index + 1}
              onChange={() => setForm((current) => ({ ...current, [answerKey]: index + 1 }))}
              aria-label={`الإجابة الصحيحة ${index + 1}`}
              className="accent-primary-600"
            />
            <input className={inputClass} value={option} onChange={(event) => updateOption(question, index, event.target.value)} placeholder={`اختيار ${index + 1}${form[answerKey] === index + 1 ? ' (الصحيح)' : ''}`} />
          </div>
        ))}
        <textarea className={inputClass} rows={2} value={form[explanationKey]} onChange={(event) => updateText(explanationKey, event.target.value)} placeholder="تفسير الإجابة الصحيحة" />
      </fieldset>
    );
  });

  return (
    <Card className="p-4 sm:p-5">
      <CardHeader
        title="مراجعات الحلقات"
        subtitle="اكتب المحتوى من الحلقة أو مصدر موثوق، وأضف رابطاً يمكن للمستمع التحقق منه."
      />
      {loading ? (
        <div className="flex justify-center py-8"><Loader2 className="animate-spin text-primary-600" /></div>
      ) : (
        <div className="space-y-4">
          <label className="block space-y-1.5 text-sm font-semibold">
            ابحث عن الحلقة
            <input className={inputClass} value={search} onChange={(event) => setSearch(event.target.value)} placeholder="اسم الحلقة أو البودكاست" />
          </label>
          <label className="block space-y-1.5 text-sm font-semibold">
            اختر الحلقة ({visibleEpisodes.length}{episodes.length >= 100 ? '+' : ''})
            <select className={inputClass} value={selectedId} onChange={(event) => setSelectedId(event.target.value)}>
              <option value="">اختر حلقة لإضافة مراجعة أو تعديلها</option>
              {visibleEpisodes.map((episode) => {
                const podcast = Array.isArray(episode.podcast) ? episode.podcast[0]?.title : episode.podcast?.title;
                const review = reviews.find((item) => item.episode_id === episode.id);
                return <option key={episode.id} value={episode.id}>{review?.is_published ? '✓ ' : ''}{episode.title}{podcast ? ` — ${podcast}` : ''}</option>;
              })}
            </select>
          </label>
          {selectedId && (
            <div className="space-y-4">
              <fieldset className="space-y-3 rounded-xl border border-neutral-200 p-3 dark:border-neutral-700">
                <legend className="px-1 text-sm font-bold">اختصارات تخطي المقدمة والخاتمة</legend>
                <p className="text-xs leading-relaxed text-neutral-600 dark:text-neutral-400">
                  أدخل الوقت بالثواني. تظهر أزرار التخطي للمستمع عند توفر هذه العلامات.
                </p>
                <div className="grid gap-3 sm:grid-cols-2">
                  <label className="space-y-1.5 text-sm font-semibold">
                    نهاية المقدمة
                    <input
                      type="number"
                      min={0}
                      max={episodes.find((item) => item.id === selectedId)?.duration_seconds}
                      step={1}
                      value={introEndSeconds ?? ''}
                      onChange={(event) => setIntroEndSeconds(event.target.value === '' ? null : Number(event.target.value))}
                      className={inputClass}
                      placeholder="مثال: 35"
                    />
                  </label>
                  <label className="space-y-1.5 text-sm font-semibold">
                    بداية الخاتمة
                    <input
                      type="number"
                      min={0}
                      max={episodes.find((item) => item.id === selectedId)?.duration_seconds}
                      step={1}
                      value={outroStartSeconds ?? ''}
                      onChange={(event) => setOutroStartSeconds(event.target.value === '' ? null : Number(event.target.value))}
                      className={inputClass}
                      placeholder="مثال: 1680"
                    />
                  </label>
                </div>
                <button
                  type="button"
                  onClick={() => void saveSkipMarkers()}
                  disabled={saving}
                  className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2 text-sm font-bold text-white disabled:opacity-50"
                >
                  {saving ? <Loader2 size={16} className="animate-spin" /> : <Save size={16} />}
                  حفظ نقاط التخطي
                </button>
              </fieldset>
              <div className="grid gap-3 sm:grid-cols-3">
                {[1, 2, 3].map((point) => {
                  const key = `key_point_${point}` as 'key_point_1' | 'key_point_2' | 'key_point_3';
                  return <label key={point} className="space-y-1.5 text-sm font-semibold">النقطة الرئيسية {point}<textarea className={inputClass} rows={3} value={form[key]} onChange={(event) => updateText(key, event.target.value)} /></label>;
                })}
              </div>
              <label className="block space-y-1.5 text-sm font-semibold">فكرة للتطبيق العملي<textarea className={inputClass} rows={2} value={form.practical_idea} onChange={(event) => updateText('practical_idea', event.target.value)} /></label>
              <label className="block space-y-1.5 text-sm font-semibold">سؤال للتأمل<textarea className={inputClass} rows={2} value={form.reflection_question} onChange={(event) => updateText('reflection_question', event.target.value)} /></label>
              <div className="space-y-3">{questionFields}</div>
              <div className="grid gap-3 sm:grid-cols-2">
                <label className="space-y-1.5 text-sm font-semibold">اسم المصدر<input className={inputClass} value={form.source_label} onChange={(event) => updateText('source_label', event.target.value)} placeholder="مثال: الحلقة الأصلية، دراسة..." /></label>
                <label className="space-y-1.5 text-sm font-semibold">رابط المصدر (HTTPS)<input className={inputClass} type="url" value={form.source_url} onChange={(event) => updateText('source_url', event.target.value)} placeholder="https://" dir="ltr" /></label>
              </div>
              <div className="flex flex-wrap items-center gap-4 rounded-xl bg-neutral-50 p-3 dark:bg-neutral-800/50">
                <label className="flex items-center gap-2 text-sm font-semibold">
                  نسبة فتح المراجعة
                  <input type="number" min={50} max={100} value={form.completion_threshold} onChange={(event) => setForm((current) => ({ ...current, completion_threshold: Number(event.target.value) }))} className={`${inputClass} w-24`} />
                  %
                </label>
                <label className="flex items-center gap-2 text-sm font-semibold">
                  <input type="checkbox" checked={form.is_published} onChange={(event) => setForm((current) => ({ ...current, is_published: event.target.checked }))} className="accent-primary-600" />
                  نشر للمستمعين
                </label>
              </div>
              <p className="text-xs leading-5 text-neutral-600 dark:text-neutral-400">
                لا تنشر إلا بعد مراجعة النقاط والإجابات ومطابقة المصدر. يلزم تعبئة النقاط الثلاث، وفكرة التطبيق، وسؤال التأمل، وثلاثة أسئلة بأربعة اختيارات لكل سؤال.
              </p>
            </div>
          )}
          {error && <p role="alert" className="flex items-center gap-2 text-sm text-rose-600"><AlertCircle size={16} />{error}</p>}
          {notice && <p role="status" className="flex items-center gap-2 text-sm text-emerald-700 dark:text-emerald-300"><Check size={16} />{notice}</p>}
          {selectedId && (
            <div className="flex flex-wrap gap-2">
              <button type="button" onClick={() => void saveReview()} disabled={saving} className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white disabled:opacity-50">
                {saving ? <Loader2 size={16} className="animate-spin" /> : <Save size={16} />} حفظ المراجعة
              </button>
              {reviews.some((review) => review.episode_id === selectedId) && (
                <button type="button" onClick={() => void removeReview()} disabled={saving} className="rounded-xl border border-rose-200 px-4 py-2.5 text-sm font-bold text-rose-600 disabled:opacity-50 dark:border-rose-900">
                  حذف المراجعة
                </button>
              )}
            </div>
          )}
        </div>
      )}
      {!loading && episodes.length === 0 && !error && (
        <p className="mt-4 flex items-center gap-2 text-sm text-neutral-600 dark:text-neutral-400"><BookOpenCheck size={16} /> لا توجد حلقات للاختيار.</p>
      )}
    </Card>
  );
}
