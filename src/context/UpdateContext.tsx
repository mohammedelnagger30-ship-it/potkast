import {
  createContext, useCallback, useContext, useEffect, useRef, useState,
  type ReactNode,
} from 'react';
import type { PluginListenerHandle } from '@capacitor/core';
import { useAuth } from './AuthContext';
import { ApkUpdate, isNativeUpdateSupported, type ApkProgress } from '@/lib/apkUpdate';
import {
  BUNDLED_VERSION, UPDATE_CHECK_INTERVAL_MS, compareVersions,
  fetchLatestRelease, fetchRecentReleases, getCurrentVersion, isNewer,
  readDismissedVersion, readNotifiedVersion, readUpdateCache,
  writeDismissedVersion, writeNotifiedVersion, writeUpdateCache,
  type AppRelease,
} from '@/lib/appUpdate';
import { createNotification, showLocalNotification } from '@/lib/notifications';
import { appUpdateCopy } from '@/lib/notificationCopy';

type DownloadStatus = 'idle' | 'starting' | 'downloading' | 'ready' | 'installing' | 'error';

interface DownloadState {
  status: DownloadStatus;
  progress: number;
  bytes: number;
  total: number;
  error: string | null;
  /** Technical detail from the native bridge / DownloadManager, for diagnosis. */
  errorDetail: string | null;
  downloadId: number | null;
  webUrl: string | null;
  /** Release identity captured when the download started, for install verification. */
  expectedSha256: string | null;
  expectedVersion: string | null;
}

interface UpdateContextValue {
  currentVersion: string;
  latest: AppRelease | null;
  recent: AppRelease[];
  /** APK-only: the browser never prompts, it updates silently via the SW. */
  available: boolean;
  checking: boolean;
  lastCheckedAt: number | null;
  error: string | null;
  dismissed: boolean;
  download: DownloadState;
  checkForUpdates: (force?: boolean) => Promise<void>;
  dismissUpdate: () => void;
  startDownload: () => Promise<void>;
  installUpdate: () => Promise<void>;
  cancelDownload: () => Promise<void>;
  openDownloadUrl: () => void;
}

const emptyDownload: DownloadState = {
  status: 'idle',
  progress: 0,
  bytes: 0,
  total: 0,
  error: null,
  errorDetail: null,
  downloadId: null,
  webUrl: null,
  expectedSha256: null,
  expectedVersion: null,
};

/** DownloadManager writes either an HTTP code or one of its ERROR_* codes to COLUMN_REASON. */
function describeDownloadReason(reason?: number): string {
  if (!reason) return 'سبب غير معروف';
  if (reason >= 400 && reason < 600) return `استجابة الخادم HTTP ${reason}`;
  const known: Record<number, string> = {
    1000: 'خطأ غير معروف في مدير التنزيل',
    1001: 'مشكلة في مساحة التخزين',
    1002: 'استجابة غير متوقعة من الخادم',
    1004: 'قطع في الاتصال أثناء تحميل الملف',
    1005: 'تحويلات كتير جداً في رابط التحميل',
    1006: 'المساحة على الجهاز غير كافية',
    1007: 'مكان حفظ الملف غير متاح',
    1008: 'التنزيل اتوقف وماقدرش يكمل',
    1009: 'الملف موجود بالفعل — امسحه من مجلد التنزيلات وجرب تاني',
    1010: 'الجهاز منع التنزيل',
  };
  return known[reason] || `رمز الخطأ ${reason}`;
}

function errorText(cause: unknown): string {
  return cause instanceof Error ? cause.message : String(cause);
}

const UpdateContext = createContext<UpdateContextValue | undefined>(undefined);

const initialCache = readUpdateCache();

export function UpdateProvider({ children }: { children: ReactNode }) {
  const { user } = useAuth();
  const userIdRef = useRef<string | null>(user?.id || null);
  const currentVersionRef = useRef(BUNDLED_VERSION);
  const checkingRef = useRef(false);
  const pollRef = useRef<number | null>(null);

  const [currentVersion, setCurrentVersion] = useState(BUNDLED_VERSION);
  const [latest, setLatest] = useState<AppRelease | null>(initialCache?.latest || null);
  const [recent, setRecent] = useState<AppRelease[]>(initialCache?.recent || []);
  const [lastCheckedAt, setLastCheckedAt] = useState<number | null>(initialCache?.checkedAt || null);
  const [checking, setChecking] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [dismissedVersion, setDismissedVersion] = useState<string | null>(() => readDismissedVersion());
  const [download, setDownload] = useState<DownloadState>(emptyDownload);

  useEffect(() => { userIdRef.current = user?.id || null; }, [user]);

  useEffect(() => {
    let cancelled = false;
    void getCurrentVersion().then((version) => {
      if (cancelled) return;
      currentVersionRef.current = version;
      setCurrentVersion(version);
    });
    return () => { cancelled = true; };
  }, []);

  const stopPolling = useCallback(() => {
    if (pollRef.current !== null) {
      window.clearInterval(pollRef.current);
      pollRef.current = null;
    }
  }, []);

  useEffect(() => () => stopPolling(), [stopPolling]);

  const checkForUpdates = useCallback(async (force = false) => {
    if (checkingRef.current) return;
    if (!force && lastCheckedAt && Date.now() - lastCheckedAt < UPDATE_CHECK_INTERVAL_MS) return;

    checkingRef.current = true;
    setChecking(true);
    setError(null);
    try {
      const [release, history] = await Promise.all([
        fetchLatestRelease(),
        fetchRecentReleases().catch(() => []),
      ]);
      setLatest(release);
      setRecent(history.length ? history : [release]);
      const checkedAt = Date.now();
      setLastCheckedAt(checkedAt);
      writeUpdateCache({ latest: release, recent: history.length ? history : [release], checkedAt });

      if (isNativeUpdateSupported() && isNewer(release.version, currentVersionRef.current) && release.apkUrl) {
        if (readNotifiedVersion() !== release.version) {
          writeNotifiedVersion(release.version);
          const copy = appUpdateCopy(release.version);
          showLocalNotification(copy.title, copy.body);
          const userId = userIdRef.current;
          if (userId) {
            void createNotification(
              userId, 'app_update', copy.title, copy.body, copy.link,
            ).catch(() => {});
          }
        }
      }
    } catch {
      setError('تعذّر الوصول لخادم التحديثات. هاتحاول تاني بعدين.');
    } finally {
      checkingRef.current = false;
      setChecking(false);
    }
  }, [lastCheckedAt]);

  useEffect(() => {
    if (!isNativeUpdateSupported()) return undefined;
    // GitHub is not on the critical path of opening the app. Wait for real idle
    // time so the release check cannot steal bandwidth from the first screen.
    let cancelled = false;
    const run = () => { if (!cancelled) void checkForUpdates(false); };
    const win = window as Window & {
      requestIdleCallback?: (cb: () => void, opts?: { timeout: number }) => number;
      cancelIdleCallback?: (id: number) => void;
    };

    if (typeof win.requestIdleCallback === 'function') {
      const idleId = win.requestIdleCallback(run, { timeout: 6000 });
      return () => {
        cancelled = true;
        win.cancelIdleCallback?.(idleId);
      };
    }

    const timer = window.setTimeout(run, 2000);
    return () => {
      cancelled = true;
      window.clearTimeout(timer);
    };
  }, [checkForUpdates]);

  useEffect(() => {
    if (!isNativeUpdateSupported()) return undefined;
    const timer = window.setInterval(() => { void checkForUpdates(false); }, UPDATE_CHECK_INTERVAL_MS);
    const onVisible = () => {
      if (document.visibilityState === 'visible') void checkForUpdates(false);
    };
    document.addEventListener('visibilitychange', onVisible);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener('visibilitychange', onVisible);
    };
  }, [checkForUpdates]);

  const pollProgress = useCallback(async (downloadId: number) => {
    try {
      const progress: ApkProgress = await ApkUpdate.getProgress({ downloadId });
      const total = progress.total || 0;
      const bytes = progress.bytes || 0;
      if (progress.status === 'FAILED') {
        stopPolling();
        setDownload((prev) => ({
          ...prev,
          status: 'error',
          error: 'التنزيل فشل. تأكد من الاتصال بالإنترنت وجرب تاني.',
          errorDetail: describeDownloadReason(progress.reason),
          webUrl: latest?.apkUrl || prev.webUrl,
        }));
        return;
      }
      if (progress.status === 'SUCCESSFUL') {
        stopPolling();
        setDownload((prev) => ({
          ...prev,
          status: 'ready',
          progress: 100,
          bytes: total || bytes,
          total: total || bytes,
          error: null,
        }));
        return;
      }
      if (progress.status === 'MISSING') {
        stopPolling();
        setDownload((prev) => ({
          ...prev,
          status: 'error',
          error: 'ملف التحديث مش متاح دلوقتي.',
          errorDetail: 'تعذّر قراءة حالة التنزيل من الجهاز',
          webUrl: latest?.apkUrl || prev.webUrl,
        }));
        return;
      }
      setDownload((prev) => ({
        ...prev,
        status: 'downloading',
        bytes,
        total,
        progress: total > 0 ? Math.min(100, Math.round((bytes / total) * 100)) : prev.progress,
        error: null,
      }));
    } catch {
      // A transient bridge failure should not kill the download; keep polling.
    }
  }, [stopPolling, latest?.apkUrl]);

  useEffect(() => {
    if (!isNativeUpdateSupported()) return;
    let handle: PluginListenerHandle | undefined;
    void ApkUpdate.addListener('downloadComplete', ({ downloadId }) => {
      stopPolling();
      setDownload((prev) => (
        prev.downloadId === downloadId
          ? { ...prev, status: 'ready', progress: 100, error: null }
          : prev
      ));
    }).then((listener) => { handle = listener; }).catch(() => {});
    return () => { void handle?.remove(); };
  }, [stopPolling]);

  const startDownload = useCallback(async () => {
    if (!latest?.apkUrl) {
      setDownload({ ...emptyDownload, status: 'error', error: 'ما لقيناش ملف تحديث في الإصدار ده.' });
      return;
    }
    setDownload({
      ...emptyDownload,
      status: 'starting',
      total: latest.apkSize || 0,
      expectedSha256: latest.apkSha256,
      expectedVersion: latest.version,
    });

    try {
      if (isNativeUpdateSupported()) {
        const { downloadId } = await ApkUpdate.startDownload({
          url: latest.apkUrl,
          fileName: `sada-update-${Date.now()}.apk`,
        });
        setDownload((prev) => ({ ...prev, status: 'downloading', downloadId }));
        stopPolling();
        void pollProgress(downloadId);
        pollRef.current = window.setInterval(() => { void pollProgress(downloadId); }, 800);
        return;
      }

      // Browser / PWA fallback. GitHub release downloads do not send CORS
      // headers, so a fetch() stream cannot read them. A normal link click is
      // not subject to CORS and lets the browser save the APK instead.
      const link = document.createElement('a');
      link.href = latest.apkUrl;
      link.download = latest.apkName || 'sada-update.apk';
      link.rel = 'noopener';
      document.body.appendChild(link);
      link.click();
      link.remove();
      setDownload((prev) => ({
        ...prev,
        status: 'ready',
        progress: 100,
        bytes: latest.apkSize || 0,
        total: latest.apkSize || 0,
        webUrl: latest.apkUrl,
      }));
    } catch (cause) {
      // Keep the real bridge error: the generic message alone hid why the
      // tablet refused the download (permission, storage, plugin, etc.).
      setDownload((prev) => ({
        ...prev,
        status: 'error',
        error: 'ما قدرناش نحمّل التحديث. جرب تاني بعدين.',
        errorDetail: errorText(cause),
        webUrl: latest.apkUrl,
      }));
    }
  }, [latest, pollProgress, stopPolling]);

  const installUpdate = useCallback(async () => {
    if (download.status !== 'ready') return;
    try {
      if (isNativeUpdateSupported() && download.downloadId) {
        const expectedSha256 = download.expectedSha256 || latest?.apkSha256 || null;
        const expectedVersion = download.expectedVersion || latest?.version || '';
        if (!expectedSha256) {
          setDownload((prev) => ({
            ...prev,
            status: 'ready',
            error: 'ما لقيناش بصمة تحقق للملف ده. حدّث قائمة الإصدارات وجرب التثبيت تاني.',
            errorDetail: 'GitHub release asset digest is missing',
          }));
          return;
        }
        const { canInstall } = await ApkUpdate.canInstall();
        if (!canInstall) {
          await ApkUpdate.requestInstallPermission();
          setDownload((prev) => ({
            ...prev,
            error: 'فعّل السماح بتثبيت التطبيقات من مصادر خارجية عشان تكمل التحديث.',
          }));
          return;
        }
        setDownload((prev) => ({ ...prev, status: 'installing', error: null }));
        await ApkUpdate.install({
          downloadId: download.downloadId,
          expectedSha256,
          expectedVersion,
        });
        setDownload((prev) => ({ ...prev, status: 'ready' }));
        return;
      }
      if (download.webUrl) {
        const link = document.createElement('a');
        link.href = download.webUrl;
        link.download = latest?.apkName || 'sada-update.apk';
        document.body.appendChild(link);
        link.click();
        link.remove();
      }
    } catch (cause) {
      setDownload((prev) => ({
        ...prev,
        status: 'ready',
        error: 'ما قدرناش نفتح المثبّت. حمّل الملف من مجلد التنزيلات وثبّته يدوياً.',
        errorDetail: errorText(cause),
      }));
    }
  }, [download, latest]);

  /** Last-resort path when the native DownloadManager is unavailable/blocked. */
  const openDownloadUrl = useCallback(() => {
    const url = latest?.apkUrl || download.webUrl;
    if (!url) return;
    const link = document.createElement('a');
    link.href = url;
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
    document.body.appendChild(link);
    link.click();
    link.remove();
  }, [latest, download.webUrl]);

  const cancelDownload = useCallback(async () => {
    stopPolling();
    if (isNativeUpdateSupported() && download.downloadId) {
      try { await ApkUpdate.cancelDownload({ downloadId: download.downloadId }); } catch { /* ignore */ }
    }
    setDownload(emptyDownload);
  }, [download, stopPolling]);

  const dismissUpdate = useCallback(() => {
    const version = latest?.version || null;
    setDismissedVersion(version);
    writeDismissedVersion(version);
  }, [latest]);

  // The browser has no update UI: a new deploy is applied silently by the SW.
  const available = isNativeUpdateSupported()
    && !!latest && !!latest.apkUrl && isNewer(latest.version, currentVersion);
  const dismissed = !!dismissedVersion && !!latest && compareVersions(dismissedVersion, latest.version) >= 0;

  return (
    <UpdateContext.Provider value={{
      currentVersion,
      latest,
      recent,
      available,
      checking,
      lastCheckedAt,
      error,
      dismissed,
      download,
      checkForUpdates,
      dismissUpdate,
      startDownload,
      installUpdate,
      cancelDownload,
      openDownloadUrl,
    }}>
      {children}
    </UpdateContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useUpdate() {
  const ctx = useContext(UpdateContext);
  if (!ctx) throw new Error('useUpdate must be used within UpdateProvider');
  return ctx;
}
