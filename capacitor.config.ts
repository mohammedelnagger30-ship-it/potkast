import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.potkast.app',
  appName: 'Sada',
  webDir: 'dist',
  android: {
    webContentsDebuggingEnabled: true
  }
};

export default config;
