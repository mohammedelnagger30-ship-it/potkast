import { Capacitor, registerPlugin, type PluginListenerHandle } from '@capacitor/core';

export interface ApkProgress {
  downloadId?: number;
  status: 'IDLE' | 'PENDING' | 'RUNNING' | 'PAUSED' | 'SUCCESSFUL' | 'FAILED' | 'MISSING';
  bytes?: number;
  total?: number;
  reason?: number;
}

/** Emitted only after DownloadManager reports STATUS_SUCCESSFUL. */
export interface ApkDownloadCompleteEvent {
  downloadId: number;
  status: ApkProgress['status'];
}

export interface ApkInstallOptions {
  downloadId: number;
  /** SHA-256 of the GitHub release asset (without the `sha256:` prefix). */
  expectedSha256: string;
  /** Version published with that asset, checked again by the native side. */
  expectedVersion: string;
}

interface ApkUpdatePlugin {
  startDownload(options: { url: string; fileName: string }): Promise<{ downloadId: number }>;
  getProgress(options: { downloadId: number }): Promise<ApkProgress>;
  cancelDownload(options?: { downloadId?: number }): Promise<void>;
  canInstall(): Promise<{ canInstall: boolean }>;
  requestInstallPermission(): Promise<void>;
  install(options: ApkInstallOptions): Promise<void>;
  addListener(
    eventName: 'downloadComplete',
    listenerFunc: (event: ApkDownloadCompleteEvent) => void,
  ): Promise<PluginListenerHandle>;
}

const ApkUpdate = registerPlugin<ApkUpdatePlugin>('ApkUpdate');

export const isNativeUpdateSupported = (): boolean => Capacitor.isNativePlatform();

export { ApkUpdate };
