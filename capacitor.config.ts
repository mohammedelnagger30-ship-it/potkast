import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.potkast.app',
  appName: 'Sada',
  webDir: 'dist',
  // Do not hard-code `android.webContentsDebuggingEnabled`. Capacitor already
  // enables WebView debugging for debuggable (debug) builds and disables it
  // for release builds. Setting it to true unconditionally exposed the
  // release APK to remote DevTools and to anyone with adb access.
};

export default config;
