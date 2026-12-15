import {
  createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode,
} from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/context/AuthContext';
import { useAudioPlayer, useAudioProgress } from '@/context/AudioPlayerContext';
import type { Episode } from '@/types/podcast';
import {
  cacheAudioInServiceWorker, deleteDownload, downloadAudio, downloadAudioNative, hydrateLocalUrls,
  isDownloaded, listDownloads, localUrlFor, markSwCached, prefersServiceWorker, recordFromEpisode,
  saveDownloadMeta, storageInfo, type DownloadRecord,
} from '@/lib/downloads';
import { canUseNativeDownloads, getDeviceDownloadConditions, type DeviceDownloadConditions } from '@/lib/nativeDownload';
import { loadAllPodcastEpisodes } from '@/lib/podcastFeed';
import { calculateDownloadProgress } from '@/lib/downloadProgress';
import {
  canReserveLearningDownload, estimateAudioBytes,
  isSmartDownloadEligible, latestReachedEpisodes, learningStorageUsage,
  nextLearningEpisodes, readSmartDownloadSettings, SMART_DOWNLOADS_KEY,
  type LearningPathEpisodeStep, type SmartDownloadSettings,
} from '@/lib/smartDownloads';

const MAX_CONCURRENT = 2;

interface DownloadContextValue {
  downloads: DownloadRecord[];
  active: DownloadRecord[];
  finished: DownloadRecord[];
  problems: DownloadRecord[];
  storage: { usage: number; quota: number };
  smartSettings: SmartDownloadSettings;
  smartConditions: DeviceDownloadConditions | null;
  smartStorageUsage: number;
  smartNotice: string | null;
  loading: boolean;
  busyPodcasts: string[];
  isDownloaded: (episodeId: string) => boolean;
  localUrl: (episodeId: string) => string;
  downloadEpisode: (episode: Episode, podcast?: { id: string; title: string } | null) => void;
  downloadPodcast: (podcastId: string) => Promise<void>;
  cancel: (id: string) => void;
  retry: (id: string) => void;
  remove: (id: string) => Promise<void>;
  clearFinished: () => Promise<void>;
  refreshStorage: () => Promise<void>;
  refreshSmartConditions: () => Promise<void>;
  updateSmartSettings: (settings: SmartDownloadSettings) => void;
}

const DownloadContext = createContext<DownloadContextValue | undefined>(undefined);

export function DownloadProvider({ children }: { children: ReactNode }) {
  const { user } = useAuth();
  const { currentEpisode, queue, queueIndex } = useAudioPlayer();
  const { currentTime, duration } = useAudioProgress();
  const [downloads, setDownloads] = useState<DownloadRecord[]>([]);
  const [storage, setStorage] = useState({ usage: 0, quota: 0 });
  const [smartSettings, setSmartSettings] = useState<SmartDownloadSettings>(readSmartDownloadSettings);
  const [smartConditions, setSmartConditions] = useState<DeviceDownloadConditions | null>(null);
  const [smartNotice, setSmartNotice] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [busyPodcasts, setBusyPodcasts] = useState<string[]>([]);

  const recordsRef = useRef<DownloadRecord[]>([]);
  const smartSettingsRef = useRef(smartSettings);
  const smartConditionsRef = useRef<DeviceDownloadConditions | null>(null);
  const autoScheduleKeyRef = useRef('');
  const pausedAutomaticRef = useRef(new Map<string, string>());
  const controllersRef = useRef<Map<string, AbortController>>(new Map());
  const runningRef = useRef(0);
  const pumpRef = useRef<() => void>(() => {});

  const refreshStorage = useCallback(async () => {
    setStorage(await storageInfo());
  }, []);

  const patch = useCallback((id: string, changes: Partial<DownloadRecord>, persist = true) => {
    const current = recordsRef.current.find((r) => r.id === id);
    if (!current) return;
    const merged = { ...current, ...changes };
    recordsRef.current = recordsRef.current.map((r) => (r.id === id ? merged : r));
    setDownloads(recordsRef.current);
    if (persist) saveDownloadMeta(merged).catch(() => {});
  }, []);

  const pauseAutomatic = useCallback((id: string, reason: string) => {
    pausedAutomaticRef.current.set(id, reason);
    controllersRef.current.get(id)?.abort();
  }, []);

  const updateSmartSettings = useCallback((settings: SmartDownloadSettings) => {
    try {
      localStorage.setItem(SMART_DOWNLOADS_KEY, JSON.stringify(settings));
      smartSettingsRef.current = settings;
      setSmartSettings(settings);
      setSmartNotice(null);
      if (!settings.enabled) {
        recordsRef.current
          .filter((record) => record.autoDownload && record.status === 'downloading')
          .forEach((record) => pauseAutomatic(record.id, 'التنزيل الذكي متوقف.'));
      } else if (isSmartDownloadEligible(smartConditionsRef.current)) {
        recordsRef.current
          .filter((record) => record.autoDownload && record.status === 'queued' && record.waitingReason)
          .forEach((record) => patch(record.id, { waitingReason: undefined, error: undefined }));
      }
      pumpRef.current();
    } catch (error) {
      console.error('Unable to save smart download settings', error);
      setSmartNotice('تعذّر حفظ إعدادات التنزيل الذكي على هذا الجهاز.');
    }
  }, [patch, pauseAutomatic]);

  const refreshSmartConditions = useCallback(async () => {
    try {
      const conditions = await getDeviceDownloadConditions();
      smartConditionsRef.current = conditions;
      setSmartConditions(conditions);
      if (!conditions.supported && smartSettingsRef.current.enabled) {
        setSmartNotice('لا يدعم هذا المتصفح التحقق من Wi-Fi والشحن؛ لن يبدأ التنزيل الذكي تلقائيًا.');
      } else if (smartSettingsRef.current.enabled && isSmartDownloadEligible(conditions)) {
        const waiting = recordsRef.current.filter(
          (record) => record.status === 'queued' && record.autoDownload && record.waitingReason,
        );
        waiting.forEach((record) => patch(record.id, { waitingReason: undefined, error: undefined }));
      }
      if (!canUseNativeDownloads() && !isSmartDownloadEligible(conditions)) {
        recordsRef.current
          .filter((record) => record.autoDownload && record.status === 'downloading')
          .forEach((record) => pauseAutomatic(
            record.id,
            'بانتظار عودة اتصال Wi-Fi والشحن.',
          ));
      }
      pumpRef.current();
    } catch (error) {
      console.error('Unable to read smart download conditions', error);
      smartConditionsRef.current = null;
      setSmartConditions(null);
      if (smartSettingsRef.current.enabled) {
        setSmartNotice('تعذّر التحقق من اتصال الجهاز والشحن؛ أعد المحاولة لاحقًا.');
      }
    }
  }, [patch, pauseAutomatic]);

  const run = useCallback(async (record: DownloadRecord) => {
    const controller = new AbortController();
    controllersRef.current.set(record.id, controller);
    patch(record.id, { status: 'downloading', progress: 0, error: undefined }, false);

    // On Android the system downloader streams to disk and keeps going in the
    // background. Browsers keep the existing fetch/IndexedDB path.
    const native = canUseNativeDownloads();
    const opaqueOnly = !native && prefersServiceWorker(record.audioUrl);
    let lastUi = 0;
    let lastPersist = 0;

    const report = (progress: number, loaded: number, total: number) => {
      const now = Date.now();
      const final = progress >= 1;
      // Network chunks arrive many times a second; repainting on each one was
      // the main reason long downloads felt frozen.
      if (!final && now - lastUi < 120) return;
      lastUi = now;
      const persist = final || now - lastPersist > 1500;
      if (persist) lastPersist = now;
      const knownTotal = total || record.totalBytes || 0;
      const current = recordsRef.current.find((row) => row.id === record.id);
      const realProgress = knownTotal > 0
        ? calculateDownloadProgress(loaded, knownTotal, current?.progress || record.progress)
        : progress;
      patch(record.id, {
        progress: realProgress,
        size: loaded || record.size,
        downloadedBytes: loaded || record.downloadedBytes,
        totalBytes: knownTotal || record.totalBytes,
      }, persist);
    };

    const saveOpaque = async () => {
      patch(record.id, { status: 'downloading', progress: 0.05, error: undefined }, false);
      await cacheAudioInServiceWorker(record.id, record.audioUrl);
      markSwCached(record.id);
      patch(record.id, {
        status: 'done', progress: 1, size: 0,
        mime: record.mime || 'audio/mpeg', error: undefined, storage: 'cache', waitingReason: undefined,
      }, true);
    };

    const runWeb = async () => {
      if (opaqueOnly) {
        await saveOpaque();
      } else {
        const done = await downloadAudio(record, report, controller.signal);
        patch(record.id, { ...done, waitingReason: undefined }, true);
      }
    };

    const fail = (error: unknown) => {
      const message = error instanceof Error ? error.message : 'تعذر إكمال التنزيل';
      if (record.autoDownload) {
        patch(record.id, {
          status: 'queued',
          error: undefined,
          waitingReason: 'انقطع الاتصال؛ سيُستأنف التنزيل تلقائيًا عند عودة الشروط المناسبة.',
        }, true);
        setSmartNotice('توقف تنزيل ذكي بسبب انقطاع الشبكة، وسيُعاد عند عودة Wi-Fi والشحن.');
      } else {
        patch(record.id, { status: 'error', error: message }, true);
      }
    };

    try {
      if (native) {
        const done = await downloadAudioNative(record, report, controller.signal);
        patch(record.id, { ...done, waitingReason: undefined }, true);
      } else {
        await runWeb();
      }
    } catch (err) {
      if (controller.signal.aborted) {
        const pauseReason = pausedAutomaticRef.current.get(record.id);
        if (record.autoDownload && pauseReason) {
          pausedAutomaticRef.current.delete(record.id);
          patch(record.id, { status: 'queued', error: undefined, waitingReason: pauseReason }, true);
        } else {
          patch(record.id, { status: 'canceled', progress: 0 }, true);
        }
      } else if (native && record.autoDownload) {
        fail(err);
      } else if (native) {
        // Native transfer failed — try the browser downloader, then opaque SW.
        try {
          const done = await downloadAudio(record, report, controller.signal);
          patch(record.id, done, true);
        } catch {
          try {
            await saveOpaque();
          } catch (fallbackError) {
            fail(fallbackError);
          }
        }
      } else {
        const raw = err instanceof Error ? err.message : 'تعذر إكمال التنزيل';
        const maybeCors = /failed to fetch|networkerror|load failed/i.test(raw);
        if (maybeCors) {
          try {
            await saveOpaque();
          } catch (fallbackError) {
            fail(fallbackError);
          }
        } else {
          fail(err);
        }
      }
    } finally {
      controllersRef.current.delete(record.id);
      runningRef.current = Math.max(0, runningRef.current - 1);
      void refreshStorage();
      pumpRef.current();
    }
  }, [patch, refreshStorage]);

  const pump = useCallback(() => {
    while (runningRef.current < MAX_CONCURRENT) {
      const next = recordsRef.current.find((record) => {
        if (record.status !== 'queued') return false;
        if (!record.autoDownload) return true;
        return smartSettingsRef.current.enabled
          && !record.waitingReason
          && isSmartDownloadEligible(smartConditionsRef.current)
          && canReserveLearningDownload(
            recordsRef.current,
            record.id,
            record.expectedBytes || estimateAudioBytes(record.durationSeconds, record.totalBytes || record.size),
            smartSettingsRef.current.budgetBytes,
            smartConditionsRef.current?.availableBytes ?? null,
          );
      });
      if (!next) break;
      runningRef.current += 1;
      void run(next);
    }
  }, [run]);
  pumpRef.current = pump;

  useEffect(() => {
    void refreshSmartConditions();
    const timer = window.setInterval(() => void refreshSmartConditions(), 30_000);
    const onOnline = () => void refreshSmartConditions();
    const onVisible = () => {
      if (document.visibilityState === 'visible') void refreshSmartConditions();
    };
    window.addEventListener('online', onOnline);
    document.addEventListener('visibilitychange', onVisible);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener('online', onOnline);
      document.removeEventListener('visibilitychange', onVisible);
    };
  }, [refreshSmartConditions]);

  // Restore files from previous sessions and resume anything that was interrupted.
  useEffect(() => {
    let alive = true;
    (async () => {
      try {
        await hydrateLocalUrls();
        const rows = await listDownloads();
        const restored = rows.map((r) => (
          r.status === 'downloading' || r.status === 'queued'
            ? { ...r, status: 'queued' as const, progress: 0, error: undefined }
            : r
        ));
        if (!alive) return;
        recordsRef.current = restored;
        setDownloads(restored);
      } catch {
        // IndexedDB unavailable (private mode): the rest of the app still works.
      } finally {
        if (alive) {
          setLoading(false);
          void refreshStorage();
          pumpRef.current();
        }
      }
    })();
    return () => { alive = false; };
  }, [refreshStorage]);

  const enqueue = useCallback((records: DownloadRecord[]) => {
    const existing = new Set(recordsRef.current.map((r) => r.id));
    const fresh = records.filter((r) => r.audioUrl && !existing.has(r.id));
    if (fresh.length === 0) return;
    recordsRef.current = [...fresh, ...recordsRef.current];
    setDownloads(recordsRef.current);
    fresh.forEach((r) => saveDownloadMeta(r).catch(() => {}));
    pumpRef.current();
  }, []);

  const scheduleAutomatic = useCallback((
    episode: Episode,
    pathEntries: Array<{ id: string; title: string }>,
    protectedForPaths: Array<{ id: string; title: string }> = [],
  ) => {
    if (!smartSettingsRef.current.enabled || !episode.audio_url) return;
    const expectedBytes = estimateAudioBytes(episode.duration_seconds);
    const existing = recordsRef.current.find((record) => record.id === episode.id);
    const metadata: Partial<DownloadRecord> = {
      expectedBytes,
      learningPathIds: [...new Set(pathEntries.map((path) => path.id))],
      protectedForPaths,
    };

    if (existing) {
      patch(existing.id, metadata);
      if (existing.status === 'done' || existing.status === 'queued' || existing.status === 'downloading') return;
      if (!existing.autoDownload) return;
      if (!canReserveLearningDownload(
        recordsRef.current,
        existing.id,
        expectedBytes,
        smartSettingsRef.current.budgetBytes,
        smartConditionsRef.current?.availableBytes ?? null,
      )) {
        setSmartNotice('وصلت تنزيلات التعلّم إلى حد المساحة؛ أوقفنا الإضافة دون حذف أي ملف.');
        return;
      }
      patch(existing.id, { ...metadata, status: 'queued', progress: 0, error: undefined, waitingReason: undefined });
      pumpRef.current();
      return;
    }

    if (!canReserveLearningDownload(
      recordsRef.current,
      episode.id,
      expectedBytes,
      smartSettingsRef.current.budgetBytes,
      smartConditionsRef.current?.availableBytes ?? null,
    )) {
      setSmartNotice('لا توجد مساحة كافية لجدولة الحلقة التالية؛ لم نحذف أي تنزيل.');
      return;
    }

    const record = recordFromEpisode(episode, episode.podcast);
    enqueue([{
      ...record,
      ...metadata,
      autoDownload: true,
    }]);
  }, [enqueue, patch]);

  const pathSyncRunningRef = useRef(false);
  const pendingPathSyncRef = useRef<{ episode?: Episode } | null>(null);
  const syncLearningPathDownloads = useCallback(async (reachedEpisode?: Episode): Promise<void> => {
    if (pathSyncRunningRef.current) {
      pendingPathSyncRef.current = { episode: reachedEpisode };
      return;
    }
    if (loading) return;
    pathSyncRunningRef.current = true;
    try {
      let enrolledPathIds: string[] = [];
      let steps: LearningPathEpisodeStep[] = [];
      let completedStepIds = new Set<string>();
      let history: Array<{ episodeId: string; progressSeconds: number; completed: boolean }> = [];

      if (user) {
        const { data: enrollments, error: enrollError } = await supabase
          .from('user_path_enrollments')
          .select('path_id')
          .eq('user_id', user.id);
        if (enrollError) throw enrollError;
        enrolledPathIds = (enrollments || []).map((row) => row.path_id);

        if (enrolledPathIds.length) {
          const [pathsResult, stepsResult, progressResult] = await Promise.all([
            supabase.from('learning_paths').select('id,title').in('id', enrolledPathIds),
            supabase
              .from('learning_path_steps')
              .select('id,path_id,step_order,step_type,linked_episode_id')
              .in('path_id', enrolledPathIds)
              .order('step_order', { ascending: true }),
            supabase.from('user_path_step_progress').select('step_id').eq('user_id', user.id),
          ]);
          if (pathsResult.error) throw pathsResult.error;
          if (stepsResult.error) throw stepsResult.error;
          if (progressResult.error) throw progressResult.error;

          const pathTitles = new Map((pathsResult.data || []).map((path) => [path.id, path.title]));
          steps = (stepsResult.data || []).map((step) => ({
            id: step.id,
            pathId: step.path_id,
            pathTitle: pathTitles.get(step.path_id) || 'مسار تعلّم',
            stepOrder: step.step_order,
            stepType: step.step_type,
            episodeId: step.linked_episode_id,
          }));
          completedStepIds = new Set((progressResult.data || []).map((row) => row.step_id));

          const episodeIds = [...new Set(steps.flatMap((step) => step.episodeId ? [step.episodeId] : []))];
          if (episodeIds.length) {
            const { data: historyRows, error: historyError } = await supabase
              .from('listening_history')
              .select('episode_id,progress_seconds,completed')
              .eq('user_id', user.id)
              .in('episode_id', episodeIds);
            if (historyError) throw historyError;
            history = (historyRows || []).map((row) => ({
              episodeId: row.episode_id,
              progressSeconds: row.progress_seconds || 0,
              completed: row.completed,
            }));
          }
        }
      }

      const protectedEpisodes = latestReachedEpisodes(
        steps,
        history,
        reachedEpisode?.id,
      );
      const currentEpisodeIsInPath = Boolean(
        reachedEpisode && steps.some((step) => step.episodeId === reachedEpisode.id),
      );
      const protectionChanged: DownloadRecord[] = [];
      if (user) {
        recordsRef.current.forEach((record) => {
          const nextProtection = protectedEpisodes.get(record.episodeId) || [];
          if (JSON.stringify(record.protectedForPaths || []) !== JSON.stringify(nextProtection)) {
            protectionChanged.push({ ...record, protectedForPaths: nextProtection });
          }
        });
        protectionChanged.forEach((record) => patch(record.id, { protectedForPaths: record.protectedForPaths }));
      }

      if (reachedEpisode && !currentEpisodeIsInPath && smartSettingsRef.current.enabled) {
        const nextQueuedEpisode = queue[queueIndex + 1];
        if (nextQueuedEpisode) scheduleAutomatic(nextQueuedEpisode, []);
      }

      if (enrolledPathIds.length) {
        const latestEpisodeIds = [...protectedEpisodes.keys()];
        const nextEpisodes = nextLearningEpisodes(
          steps,
          completedStepIds,
          new Set(recordsRef.current.filter((record) => record.status === 'done').map((record) => record.episodeId)),
          reachedEpisode?.id,
        );
        const episodeIds = [...new Set([...latestEpisodeIds, ...nextEpisodes.keys()])];
        if (episodeIds.length) {
          const { data: episodes, error: episodesError } = await supabase
            .from('episodes')
            .select('*, podcast:podcasts(id,title)')
            .in('id', episodeIds);
          if (episodesError) throw episodesError;
          const episodesById = new Map(((episodes || []) as Episode[]).map((episode) => [episode.id, episode]));
          latestEpisodeIds.forEach((id) => {
            const episode = episodesById.get(id);
            if (episode && recordsRef.current.some((record) => record.id === id)) {
              scheduleAutomatic(episode, protectedEpisodes.get(id) || [], protectedEpisodes.get(id) || []);
            }
          });
          nextEpisodes.forEach((pathEntries, id) => {
            const episode = episodesById.get(id);
            if (episode) scheduleAutomatic(episode, pathEntries);
          });
        }
      }
    } catch (error) {
      console.error('Unable to sync smart learning downloads', error);
      setSmartNotice('تعذّر تحديث تنزيلات مسارات التعلّم. أعد فتح الصفحة للمحاولة مجددًا.');
    } finally {
      pathSyncRunningRef.current = false;
      const pending = pendingPathSyncRef.current;
      pendingPathSyncRef.current = null;
      if (pending) void syncLearningPathDownloads(pending.episode);
    }
  }, [loading, patch, queue, queueIndex, scheduleAutomatic, user]);

  useEffect(() => {
    if (!loading) void syncLearningPathDownloads();
  }, [loading, smartSettings.enabled, syncLearningPathDownloads]);

  useEffect(() => {
    if (!currentEpisode || duration <= 0 || currentTime < duration * 0.9) return;
    if (autoScheduleKeyRef.current === currentEpisode.id) return;
    autoScheduleKeyRef.current = currentEpisode.id;
    void syncLearningPathDownloads(currentEpisode);
  }, [currentEpisode, currentTime, duration, syncLearningPathDownloads]);

  const downloadEpisode = useCallback((episode: Episode, podcast?: { id: string; title: string } | null) => {
    enqueue([recordFromEpisode(episode, podcast)]);
  }, [enqueue]);

  const downloadPodcast = useCallback(async (podcastId: string) => {
    if (busyPodcasts.includes(podcastId)) return;
    setBusyPodcasts((prev) => [...prev, podcastId]);
    try {
      const { data: pod } = await supabase
        .from('podcasts')
        .select('id, title')
        .eq('id', podcastId)
        .maybeSingle();
      if (!pod) return;

      const all = await loadAllPodcastEpisodes(podcastId);
      enqueue(all.map((ep) => recordFromEpisode(ep, pod as { id: string; title: string })));
    } catch {
      // A failed fetch simply leaves the button usable again.
    } finally {
      setBusyPodcasts((prev) => prev.filter((id) => id !== podcastId));
    }
  }, [busyPodcasts, enqueue]);

  const cancel = useCallback((id: string) => {
    const controller = controllersRef.current.get(id);
    if (controller) {
      controller.abort();
    } else {
      patch(id, { status: 'canceled', progress: 0 });
    }
  }, [patch]);

  const retry = useCallback((id: string) => {
    const record = recordsRef.current.find((r) => r.id === id);
    if (!record) return;
    patch(id, { status: 'queued', progress: 0, error: undefined, waitingReason: undefined });
    pumpRef.current();
  }, [patch]);

  const remove = useCallback(async (id: string) => {
    controllersRef.current.get(id)?.abort();
    await deleteDownload(id);
    recordsRef.current = recordsRef.current.filter((r) => r.id !== id);
    setDownloads(recordsRef.current);
    void refreshStorage();
  }, [refreshStorage]);

  const clearFinished = useCallback(async () => {
    const done = recordsRef.current.filter((r) => r.status === 'done' && !r.protectedForPaths?.length);
    for (const row of done) await deleteDownload(row.id);
    recordsRef.current = recordsRef.current.filter(
      (r) => r.status !== 'done' || Boolean(r.protectedForPaths?.length),
    );
    setDownloads(recordsRef.current);
    void refreshStorage();
  }, [refreshStorage]);

  const active = downloads.filter((r) => r.status === 'queued' || r.status === 'downloading');
  const finished = downloads.filter((r) => r.status === 'done');
  const problems = downloads.filter((r) => r.status === 'error' || r.status === 'canceled');

  return (
    <DownloadContext.Provider
      value={{
        downloads, active, finished, problems, storage,
        smartSettings, smartConditions, smartStorageUsage: learningStorageUsage(downloads), smartNotice,
        loading, busyPodcasts,
        isDownloaded: (id) => isDownloaded(id) || recordsRef.current.some((r) => r.id === id && r.status === 'done'),
        localUrl: localUrlFor,
        downloadEpisode, downloadPodcast, cancel, retry, remove, clearFinished, refreshStorage,
        refreshSmartConditions, updateSmartSettings,
      }}
    >
      {children}
    </DownloadContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useDownload() {
  const ctx = useContext(DownloadContext);
  if (!ctx) throw new Error('useDownload must be used within DownloadProvider');
  return ctx;
}
