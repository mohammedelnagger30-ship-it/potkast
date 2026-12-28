import { useCallback, useEffect, useState } from 'react';
import {
  AlertCircle,
  BookOpen,
  CheckCircle2,
  Clock3,
  Download,
  FileText,
  Headphones,
  LockKeyhole,
  NotebookPen,
  RefreshCw,
  Share2,
  Sparkles,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { Card, CardHeader } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import {
  getNextWeekPlan,
  parseWeeklyProgressReport,
  type WeeklyProgressReport as WeeklyProgressReportData,
} from '@/lib/weeklyProgressReport';

function formatDate(value: string): string {
  const [year, month, day] = value.split('-').map(Number);
  if (!year || !month || !day) return value;
  return new Date(year, month - 1, day).toLocaleDateString('ar-EG', {
    day: 'numeric',
    month: 'long',
  });
}

function formatPeriod(report: WeeklyProgressReportData): string {
  return `من ${formatDate(report.weekStart)} إلى ${formatDate(report.weekEnd)}`;
}

function pluralCount(value: number, singular: string, dual: string, plural: string): string {
  if (value === 1) return `واحد ${singular}`;
  if (value === 2) return dual;
  return `${value} ${plural}`;
}

function createReportBlob(
  canvas: HTMLCanvasElement,
  report: WeeklyProgressReportData,
  includeDetails: boolean,
): Promise<Blob> {
  const width = 1080;
  const padding = 72;
  canvas.width = width;
  canvas.height = 1440;

  const context = canvas.getContext('2d');
  if (!context) return Promise.reject(new Error('تعذّر تجهيز صورة التقرير على هذا الجهاز.'));

  const gradient = context.createLinearGradient(0, 0, width, canvas.height);
  gradient.addColorStop(0, '#f0fdfa');
  gradient.addColorStop(1, '#ffffff');
  context.fillStyle = gradient;
  context.fillRect(0, 0, width, canvas.height);

  context.direction = 'rtl';
  context.textAlign = 'right';
  context.fillStyle = '#0f766e';
  context.font = 'bold 42px sans-serif';
  context.fillText('تقرير التقدم الأسبوعي', width - padding, 100);
  context.fillStyle = '#64748b';
  context.font = '24px sans-serif';
  context.fillText(formatPeriod(report), width - padding, 146);

  const totalMinutes = Math.floor(report.listeningSeconds / 60);
  const weeklyPathSteps = report.learningPaths.reduce(
    (total, path) => total + path.stepsCompletedThisWeek,
    0,
  );
  const sections: Array<{ title: string; lines: string[] }> = [
    {
      title: 'وقت الاستماع',
      lines: [`${totalMinutes} دقيقة`],
    },
    {
      title: 'الحلقة الأبرز (الأكثر استماعاً)',
      lines: [
        includeDetails && report.topEpisode
          ? report.topEpisode.title
          : report.topEpisode
            ? 'حلقة من اختياراتك هذا الأسبوع'
            : 'لا يوجد استماع مسجل لحلقة هذا الأسبوع',
        ...(report.topEpisode
          ? [`${Math.floor(report.topEpisode.seconds / 60)} دقيقة استماع`]
          : []),
      ],
    },
    {
      title: 'المهام المكتملة',
      lines: [
        `${report.completedMissions.length} مهمة`,
        ...(includeDetails ? report.completedMissions.slice(0, 3) : []),
      ],
    },
    {
      title: 'الملاحظات',
      lines: [
        `${report.journalEntriesCount} تدوينة يومية · ${report.episodeNotesCount} ملاحظة على حلقة`,
        'محتوى الملاحظات خاص ولا يظهر في هذا الملف.',
      ],
    },
    {
      title: 'مسارات التعلّم',
      lines: [
        `${weeklyPathSteps} خطوة مكتملة هذا الأسبوع في ${report.learningPaths.length} مسار`,
        ...(includeDetails
          ? report.learningPaths.slice(0, 3).map((path) =>
              `${path.title} · ${path.completedSteps} من ${path.totalSteps} خطوة`,
            )
          : []),
      ],
    },
    {
      title: 'اقتراح الأسبوع القادم',
      lines: [getNextWeekPlan(report)],
    },
  ];

  let y = 205;
  const maxTextWidth = width - padding * 2 - 36;
  for (const section of sections) {
    context.fillStyle = '#ffffff';
    context.fillRect(padding, y, width - padding * 2, 44 + section.lines.length * 38);
    context.fillStyle = '#0f766e';
    context.font = 'bold 26px sans-serif';
    context.fillText(section.title, width - padding - 20, y + 34);
    context.fillStyle = '#1e293b';
    context.font = '23px sans-serif';
    section.lines.forEach((line, index) => {
      context.fillText(line, width - padding - 20, y + 76 + index * 36, maxTextWidth);
    });
    y += 62 + section.lines.length * 38;
  }

  context.fillStyle = '#64748b';
  context.font = '18px sans-serif';
  context.fillText('صدى · ملخصك يبقى على جهازك حتى تختار مشاركته', width - padding, y + 24);

  return new Promise((resolve, reject) => {
    canvas.toBlob((blob) => {
      if (blob) resolve(blob);
      else reject(new Error('تعذّر إنشاء صورة التقرير.'));
    }, 'image/png');
  });
}

function ReportPrintContent({
  report,
  includeDetails,
}: {
  report: WeeklyProgressReportData;
  includeDetails: boolean;
}) {
  const weeklyPathSteps = report.learningPaths.reduce(
    (total, path) => total + path.stepsCompletedThisWeek,
    0,
  );

  return (
    <div className="weekly-report-print-only">
      <div className="weekly-report-print-card">
        <h1>تقرير التقدم الأسبوعي</h1>
        <p className="weekly-report-print-period">{formatPeriod(report)}</p>
        <div className="weekly-report-print-section">
          <h2>دقائق الاستماع</h2>
          <p>{Math.floor(report.listeningSeconds / 60)} دقيقة</p>
        </div>
        <div className="weekly-report-print-section">
          <h2>الحلقة الأبرز (الأكثر استماعاً)</h2>
          <p>
            {includeDetails && report.topEpisode
              ? report.topEpisode.title
              : report.topEpisode
                ? 'حلقة من اختياراتك هذا الأسبوع'
                : 'لا يوجد استماع مسجل لحلقة هذا الأسبوع'}
          </p>
        </div>
        <div className="weekly-report-print-section">
          <h2>المهام المكتملة</h2>
          <p>{report.completedMissions.length} مهمة</p>
          {includeDetails && report.completedMissions.length > 0 && (
            <p>{report.completedMissions.slice(0, 3).join('، ')}</p>
          )}
        </div>
        <div className="weekly-report-print-section">
          <h2>الملاحظات</h2>
          <p>
            {report.journalEntriesCount} تدوينة يومية · {report.episodeNotesCount} ملاحظة على حلقة
          </p>
          <p>محتوى الملاحظات خاص ولا يظهر في هذا الملف.</p>
        </div>
        <div className="weekly-report-print-section">
          <h2>التقدم في مسارات التعلّم</h2>
          <p>
            {weeklyPathSteps} خطوة مكتملة هذا الأسبوع في {report.learningPaths.length} مسار
          </p>
          {includeDetails && report.learningPaths.slice(0, 3).map((path) => (
            <p key={path.title}>
              {path.title} · {path.completedSteps} من {path.totalSteps} خطوة
            </p>
          ))}
        </div>
        <div className="weekly-report-print-section">
          <h2>اقتراح الأسبوع القادم</h2>
          <p>{getNextWeekPlan(report)}</p>
        </div>
        <p className="weekly-report-print-footer">صدى · اختر بعناية ما تشاركه.</p>
      </div>
    </div>
  );
}

export function WeeklyProgressReport() {
  const { user } = useAuth();
  const [report, setReport] = useState<WeeklyProgressReportData | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [includeDetails, setIncludeDetails] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);

  const loadReport = useCallback(async () => {
    if (!user?.id) {
      setReport(null);
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const { data, error: requestError } = await supabase.rpc('get_my_weekly_progress_report');
      if (requestError) throw new Error(requestError.message);
      setReport(parseWeeklyProgressReport(data));
    } catch (loadError) {
      setError(loadError instanceof Error ? loadError.message : 'تعذّر تحميل تقرير الأسبوع.');
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    void loadReport();
  }, [loadReport]);

  const getImageBlob = useCallback(async () => {
    const canvas = document.createElement('canvas');
    await document.fonts?.ready;
    if (!report) throw new Error('تقرير الأسبوع غير جاهز بعد.');
    return createReportBlob(canvas, report, includeDetails);
  }, [includeDetails, report]);

  const downloadImage = useCallback(async () => {
    setNotice(null);
    setError(null);
    try {
      const blob = await getImageBlob();
      const url = URL.createObjectURL(blob);
      const anchor = document.createElement('a');
      anchor.href = url;
      anchor.download = `sada-weekly-report-${report?.weekStart || 'week'}.png`;
      anchor.click();
      window.setTimeout(() => URL.revokeObjectURL(url), 1000);
      setNotice('تم تنزيل صورة التقرير. راجع الأسماء الظاهرة قبل مشاركتها.');
    } catch (exportError) {
      setError(exportError instanceof Error ? exportError.message : 'تعذّر تصدير صورة التقرير.');
    }
  }, [getImageBlob, report?.weekStart]);

  const shareImage = useCallback(async () => {
    setNotice(null);
    setError(null);
    try {
      const blob = await getImageBlob();
      const file = new File([blob], `sada-weekly-report-${report?.weekStart || 'week'}.png`, {
        type: 'image/png',
      });
      if (typeof navigator.share !== 'function' || !navigator.canShare?.({ files: [file] })) {
        const url = URL.createObjectURL(blob);
        const anchor = document.createElement('a');
        anchor.href = url;
        anchor.download = file.name;
        anchor.click();
        window.setTimeout(() => URL.revokeObjectURL(url), 1000);
        setNotice('المشاركة المباشرة غير مدعومة هنا؛ تم تنزيل الصورة لتشاركها بنفسك.');
        return;
      }
      await navigator.share({
        title: 'تقرير التقدم الأسبوعي',
        text: 'ملخص تقدمي الأسبوعي في صدى',
        files: [file],
      });
    } catch (shareError) {
      if (shareError instanceof DOMException && shareError.name === 'AbortError') return;
      setError(shareError instanceof Error ? shareError.message : 'تعذّرت مشاركة صورة التقرير.');
    }
  }, [getImageBlob, report?.weekStart]);

  const printReport = useCallback(() => {
    setError(null);
    setNotice(null);
    try {
      window.print();
    } catch {
      setError('تعذّر فتح نافذة الطباعة. جرّب حفظ صورة التقرير بدلاً منها.');
    }
  }, []);

  if (loading) {
    return (
      <Card className="mb-6">
        <div className="flex items-center gap-3 py-5 text-sm text-neutral-500 dark:text-neutral-400">
          <span className="h-5 w-5 animate-spin rounded-full border-2 border-primary-600 border-t-transparent" />
          جاري إعداد تقرير الأسبوع الماضي...
        </div>
      </Card>
    );
  }

  if (error && !report) {
    return (
      <Card className="mb-6">
        <div className="flex items-start gap-3">
          <AlertCircle className="mt-1 shrink-0 text-amber-600" size={20} />
          <div className="flex-1">
            <h2 className="font-bold text-neutral-900 dark:text-white">تعذّر تحميل التقرير الأسبوعي</h2>
            <p className="mt-1 text-sm text-neutral-600 dark:text-neutral-300">{error}</p>
          </div>
          <button
            type="button"
            onClick={() => { void loadReport(); }}
            className="inline-flex shrink-0 items-center gap-1 rounded-lg px-3 py-2 text-sm font-bold text-primary-700 hover:bg-primary-50 dark:text-primary-300 dark:hover:bg-primary-900/20"
          >
            <RefreshCw size={15} /> إعادة المحاولة
          </button>
        </div>
      </Card>
    );
  }

  if (!report) return null;

  const totalMinutes = Math.floor(report.listeningSeconds / 60);
  const weeklyPathSteps = report.learningPaths.reduce(
    (total, path) => total + path.stepsCompletedThisWeek,
    0,
  );

  return (
    <>
      <Card className="mb-6 print:hidden">
        <CardHeader
          title="تقرير التقدم الأسبوعي"
          subtitle={formatPeriod(report)}
        />
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          <div className="rounded-xl bg-primary-50 p-4 dark:bg-primary-900/20">
            <div className="mb-2 flex items-center gap-2 text-primary-700 dark:text-primary-300">
              <Headphones size={18} />
              <span className="text-sm font-bold">دقائق الاستماع</span>
            </div>
            <p className="text-2xl font-extrabold text-neutral-900 dark:text-white">{totalMinutes}</p>
          </div>
          <div className="rounded-xl bg-neutral-50 p-4 dark:bg-neutral-800/60">
            <div className="mb-2 flex items-center gap-2 text-neutral-600 dark:text-neutral-300">
              <Clock3 size={18} />
              <span className="text-sm font-bold">الحلقة الأبرز (الأكثر استماعاً)</span>
            </div>
            <p className="text-sm font-bold text-neutral-900 dark:text-white">
              {report.topEpisode?.title || 'لا توجد حلقة مسجلة'}
            </p>
            {report.topEpisode && (
              <p className="mt-1 text-xs text-neutral-500 dark:text-neutral-400">
                {Math.floor(report.topEpisode.seconds / 60)} دقيقة
                {report.topEpisode.podcastTitle ? ` · ${report.topEpisode.podcastTitle}` : ''}
              </p>
            )}
          </div>
          <div className="rounded-xl bg-emerald-50 p-4 dark:bg-emerald-900/20">
            <div className="mb-2 flex items-center gap-2 text-emerald-700 dark:text-emerald-300">
              <CheckCircle2 size={18} />
              <span className="text-sm font-bold">المهام المكتملة</span>
            </div>
            <p className="text-2xl font-extrabold text-neutral-900 dark:text-white">
              {report.completedMissions.length}
            </p>
            {report.completedMissions.length > 0 && (
              <p className="mt-1 text-xs text-neutral-600 dark:text-neutral-300">
                {report.completedMissions.slice(0, 3).join('، ')}
                {report.completedMissions.length > 3 ? '، والمزيد' : ''}
              </p>
            )}
          </div>
          <div className="rounded-xl bg-amber-50 p-4 dark:bg-amber-900/20">
            <div className="mb-2 flex items-center gap-2 text-amber-700 dark:text-amber-300">
              <NotebookPen size={18} />
              <span className="text-sm font-bold">الملاحظات التي كتبتها</span>
            </div>
            <p className="text-sm font-bold text-neutral-900 dark:text-white">
              {pluralCount(report.journalEntriesCount, 'تدوينة', 'تدوينتان', 'تدوينات')}
            </p>
            <p className="mt-1 text-xs text-neutral-600 dark:text-neutral-300">
              {pluralCount(report.episodeNotesCount, 'ملاحظة', 'ملاحظتان', 'ملاحظات')} على الحلقات
            </p>
            <p className="mt-2 flex items-center gap-1 text-[11px] text-neutral-500 dark:text-neutral-400">
              <LockKeyhole size={12} /> محتوى الملاحظات لا يُحمّل ولا يُشارك
            </p>
          </div>
          <div className="rounded-xl bg-violet-50 p-4 dark:bg-violet-900/20 sm:col-span-2 lg:col-span-2">
            <div className="mb-2 flex items-center gap-2 text-violet-700 dark:text-violet-300">
              <BookOpen size={18} />
              <span className="text-sm font-bold">التقدم في مسارات التعلّم</span>
            </div>
            {report.learningPaths.length === 0 ? (
              <p className="text-sm text-neutral-600 dark:text-neutral-300">لا توجد مسارات مسجل بها حالياً.</p>
            ) : (
              <div className="space-y-2">
                {report.learningPaths.slice(0, 3).map((path) => {
                  const percentage = path.totalSteps > 0
                    ? Math.min(100, Math.round((path.completedSteps / path.totalSteps) * 100))
                    : 0;
                  return (
                    <div key={path.title} className="flex items-center justify-between gap-3 text-sm">
                      <span className="min-w-0 truncate font-semibold text-neutral-800 dark:text-neutral-200">
                        {path.title}
                      </span>
                      <span className="shrink-0 text-xs text-neutral-600 dark:text-neutral-300">
                        {path.stepsCompletedThisWeek} هذا الأسبوع · {percentage}%
                      </span>
                    </div>
                  );
                })}
                {report.learningPaths.length > 3 && (
                  <p className="text-xs text-neutral-600 dark:text-neutral-400">ومسارات أخرى: {report.learningPaths.length - 3}</p>
                )}
              </div>
            )}
            {report.learningPaths.length > 0 && (
              <p className="mt-2 text-xs text-neutral-500 dark:text-neutral-400">
                {weeklyPathSteps} خطوة مكتملة خلال الأسبوع
              </p>
            )}
          </div>
        </div>

        <div className="mt-4 flex items-start gap-3 rounded-xl border border-primary-200 bg-primary-50/70 p-4 dark:border-primary-800 dark:bg-primary-900/20">
          <Sparkles className="mt-0.5 shrink-0 text-primary-700 dark:text-primary-300" size={19} />
          <div>
            <h3 className="font-bold text-neutral-900 dark:text-white">اقتراح الخطة للأسبوع القادم</h3>
            <p className="mt-1 text-sm text-neutral-700 dark:text-neutral-300">{getNextWeekPlan(report)}</p>
          </div>
        </div>

        <div className="weekly-report-actions mt-5 border-t border-neutral-200 pt-4 dark:border-neutral-800">
          <label className="mb-3 flex cursor-pointer items-start gap-2 text-sm text-neutral-700 dark:text-neutral-300">
            <input
              type="checkbox"
              checked={includeDetails}
              onChange={(event) => setIncludeDetails(event.target.checked)}
              className="mt-1 h-4 w-4 accent-primary-600"
            />
            <span>
              تضمين أسماء الحلقات والمهام والمسارات في الصورة وPDF
              <span className="mt-0.5 block text-xs text-neutral-500 dark:text-neutral-400">
                أسماء المحتوى مخفية افتراضياً؛ نصوص اليوميات والملاحظات لا تدخل في التصدير مطلقاً.
              </span>
            </span>
          </label>
          <div className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={() => { void downloadImage(); }}
              className="inline-flex items-center gap-2 rounded-xl bg-primary-600 px-4 py-2.5 text-sm font-bold text-white hover:bg-primary-700"
            >
              <Download size={16} /> حفظ صورة
            </button>
            <button
              type="button"
              onClick={() => { void shareImage(); }}
              className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-4 py-2.5 text-sm font-bold text-neutral-700 hover:bg-neutral-50 dark:border-neutral-700 dark:text-neutral-200 dark:hover:bg-neutral-800"
            >
              <Share2 size={16} /> مشاركة صورة
            </button>
            <button
              type="button"
              onClick={printReport}
              className="inline-flex items-center gap-2 rounded-xl border border-neutral-300 px-4 py-2.5 text-sm font-bold text-neutral-700 hover:bg-neutral-50 dark:border-neutral-700 dark:text-neutral-200 dark:hover:bg-neutral-800"
            >
              <FileText size={16} /> حفظ PDF
            </button>
          </div>
          {(error || notice) && (
            <p
              role={error ? 'alert' : 'status'}
              className={`mt-3 text-sm ${error ? 'text-red-700 dark:text-red-300' : 'text-neutral-600 dark:text-neutral-300'}`}
            >
              {error || notice}
            </p>
          )}
        </div>
      </Card>
      <ReportPrintContent report={report} includeDetails={includeDetails} />
    </>
  );
}
