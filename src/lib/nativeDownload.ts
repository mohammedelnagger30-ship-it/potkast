import { Capacitor, registerPlugin } from '@capacitor/core';

export type NativeDownloadStatus =
  | 'IDLE'
  | 'PENDING'
  | 'RUNNING'
  | 'PAUSED'
  | 'SUCCESSFUL'
  | 'FAILED'
  | 'MISSING'
  | 'UNKNOWN';

export interface NativeDownloadState {
  id: number;
  episodeId: string;
  status: NativeDownloadStatus;
  bytes: number;
  total: number;
  reason: number;
  uri: string;
}

export interface DeviceDownloadConditions {
  online: boolean;
  wifi: boolean;
  charging: boolean;
  availableBytes: number | null;
  supported: boolean;
}

interface AudioDownloadPlugin {
  start(options: { url: string; episodeId: string; title: string; automatic?: boolean }): Promise<NativeDownloadState>;
  status(options: { id: number; episodeId: string }): Promise<NativeDownloadState>;
  cancel(options: { id: number; episodeId: string }): Promise<void>;
  delete(options: { episodeId: string }): Promise<void>;
  conditions(): Promise<DeviceDownloadConditions>;
}

const AudioDownload = registerPlugin<AudioDownloadPlugin>('AudioDownload');

export const canUseNativeDownloads = (): boolean => Capacitor.isNativePlatform();

export function startNativeDownload(options: {
  url: string;
  episodeId: string;
  title: string;
  automatic?: boolean;
}): Promise<NativeDownloadState> {
  return AudioDownload.start(options);
}

export function getNativeDownloadStatus(id: number, episodeId: string): Promise<NativeDownloadState> {
  return AudioDownload.status({ id, episodeId });
}

export function cancelNativeDownload(id: number, episodeId: string): Promise<void> {
  return AudioDownload.cancel({ id, episodeId });
}

export function deleteNativeDownload(episodeId: string): Promise<void> {
  return AudioDownload.delete({ episodeId });
}

export async function getDeviceDownloadConditions(): Promise<DeviceDownloadConditions> {
  if (Capacitor.isNativePlatform()) {
    const conditions = await AudioDownload.conditions();
    return {
      ...conditions,
      availableBytes:
        conditions.availableBytes != null && conditions.availableBytes >= 0
          ? conditions.availableBytes
          : null,
    };
  }

  const browser = navigator as Navigator & {
    connection?: { type?: string };
    getBattery?: () => Promise<{ charging: boolean }>;
  };
  const connection = browser.connection;
  const getBattery = browser.getBattery;
  const supported = Boolean(connection && typeof getBattery === 'function');
  let charging = false;
  if (typeof getBattery === 'function') {
    charging = (await getBattery.call(browser)).charging;
  }

  let availableBytes: number | null = null;
  if (navigator.storage?.estimate) {
    const estimate = await navigator.storage.estimate();
    if (typeof estimate.quota === 'number' && typeof estimate.usage === 'number') {
      availableBytes = Math.max(0, estimate.quota - estimate.usage);
    }
  }

  return {
    online: navigator.onLine,
    wifi: connection?.type === 'wifi',
    charging,
    availableBytes,
    supported,
  };
}

/** Capacitor serves app-local files through the same-origin local bridge. */
export function localSourceForNativeUri(uri: string): string {
  if (!uri) return '';
  return Capacitor.convertFileSrc ? Capacitor.convertFileSrc(uri) : uri;
}
