package com.potkast.app;

import android.app.DownloadManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.Settings;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

/**
 * Handles downloading and installing newer APK releases from inside the app.
 * Uses the system DownloadManager so the transfer survives backgrounding.
 * Installs are gated on the published SHA-256, the pinned signing certificate
 * and a strictly newer version name.
 */
@CapacitorPlugin(name = "ApkUpdate")
public class UpdatePlugin extends Plugin {

    private static final String EVENT_DOWNLOAD_COMPLETE = "downloadComplete";
    private static final String PREFS_NAME = "sada_update";
    private static final String KEY_ACTIVE_DOWNLOAD_ID = "activeDownloadId";
    private static final String PINNED_CERT_SHA256 =
            "7f4feca0cf134e38cec36ed4fef31ce49ae0c00f23bcc74aa20ce8ec4a9560b7";
    private static final Set<String> ALLOWED_HOSTS = Collections.unmodifiableSet(new HashSet<>(
            Arrays.asList(
                    "github.com",
                    "api.github.com",
                    "objects.githubusercontent.com",
                    "release-assets.githubusercontent.com"
            )
    ));

    private long activeDownloadId = -1L;
    private boolean receiverRegistered = false;

    private final BroadcastReceiver downloadReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (!DownloadManager.ACTION_DOWNLOAD_COMPLETE.equals(intent.getAction())) return;
            long finishedId = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L);
            if (finishedId <= 0 || finishedId != activeDownloadId()) return;
            int status = downloadStatus(finishedId);
            if (status != DownloadManager.STATUS_SUCCESSFUL) return;
            JSObject payload = new JSObject();
            payload.put("downloadId", finishedId);
            payload.put("status", statusName(status));
            notifyListeners(EVENT_DOWNLOAD_COMPLETE, payload);
        }
    };

    private DownloadManager manager() {
        return (DownloadManager) getContext().getSystemService(Context.DOWNLOAD_SERVICE);
    }

    private SharedPreferences prefs() {
        return getContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    /** Survives a WebView/plugin restart while a download is still in flight. */
    private long activeDownloadId() {
        if (activeDownloadId <= 0) {
            activeDownloadId = prefs().getLong(KEY_ACTIVE_DOWNLOAD_ID, -1L);
        }
        return activeDownloadId;
    }

    private void rememberDownloadId(long id) {
        activeDownloadId = id;
        prefs().edit().putLong(KEY_ACTIVE_DOWNLOAD_ID, id).apply();
    }

    private void clearDownloadId() {
        activeDownloadId = -1L;
        prefs().edit().remove(KEY_ACTIVE_DOWNLOAD_ID).apply();
    }

    private void ensureReceiver() {
        if (receiverRegistered) return;
        IntentFilter filter = new IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE);
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                getContext().registerReceiver(downloadReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
            } else {
                getContext().registerReceiver(downloadReceiver, filter);
            }
            receiverRegistered = true;
        } catch (Exception ignored) {
            // Progress polling still works without the broadcast.
        }
    }

    private long resolveId(PluginCall call) {
        Double raw = call.getDouble("downloadId");
        return raw == null ? activeDownloadId() : raw.longValue();
    }

    private static boolean isAllowedUrl(String url) {
        if (url == null || url.isEmpty()) return false;
        Uri uri;
        try {
            uri = Uri.parse(url);
        } catch (Exception ex) {
            return false;
        }
        if (!"https".equalsIgnoreCase(uri.getScheme())) return false;
        if (uri.getUserInfo() != null) return false;
        if (uri.getPort() >= 0 && uri.getPort() != 443) return false;
        String host = uri.getHost();
        return host != null && ALLOWED_HOSTS.contains(host.toLowerCase(Locale.ROOT));
    }

    private int downloadStatus(long id) {
        DownloadManager dm = manager();
        if (dm == null || id <= 0) return -1;
        Cursor cursor = dm.query(new DownloadManager.Query().setFilterById(id));
        if (cursor == null) return -1;
        try {
            if (!cursor.moveToFirst()) return -1;
            return cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS));
        } catch (Exception ex) {
            return -1;
        } finally {
            cursor.close();
        }
    }

    @PluginMethod
    public void startDownload(PluginCall call) {
        String url = call.getString("url");
        if (!isAllowedUrl(url)) {
            call.reject("APK url must be HTTPS on an allowed GitHub host");
            return;
        }
        String fileName = call.getString("fileName", "sada-update.apk");
        DownloadManager dm = manager();
        if (dm == null) {
            call.reject("Download manager unavailable on this device");
            return;
        }

        ensureReceiver();
        long previous = activeDownloadId();
        if (previous > 0) {
            try {
                dm.remove(previous);
            } catch (Exception ignored) {
                // The previous download may already be gone; a new one is safe.
            }
        }

        DownloadManager.Request request = new DownloadManager.Request(Uri.parse(url));
        request.setTitle("Sada - تحديث جديد");
        request.setDescription("جارٍ تنزيل تحديث التطبيق");
        request.setMimeType("application/vnd.android.package-archive");
        request.setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED);

        try {
            // DownloadManager executes in a separate system process and rejects
            // internal getFilesDir() on most Android devices. App-specific
            // external storage requires no runtime storage permission on API 24+
            // and is writable by DownloadManager across Android 7 through 16.
            File baseDir = null;
            if (Environment.MEDIA_MOUNTED.equals(Environment.getExternalStorageState())) {
                baseDir = getContext().getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
            }
            if (baseDir == null) {
                baseDir = getContext().getFilesDir();
            }
            File updateDir = new File(baseDir, "updates");
            if (!updateDir.exists() && !updateDir.mkdirs()) {
                throw new IllegalStateException("Could not prepare update directory");
            }
            String safeName = fileName == null ? "sada-update.apk" : fileName.replaceAll("[^A-Za-z0-9._-]", "_");
            if (safeName.isEmpty()) safeName = "sada-update.apk";
            if (!safeName.endsWith(".apk")) safeName = safeName + ".apk";
            File targetApk = new File(updateDir, safeName);
            if (targetApk.exists() && !targetApk.delete()) {
                // Best effort cleanup before DownloadManager writes the new release.
            }
            request.setDestinationUri(Uri.fromFile(targetApk));
            request.setAllowedOverMetered(true);
            request.setAllowedOverRoaming(true);
            request.addRequestHeader("User-Agent", "Sada-Updater/1.0");
            long id = dm.enqueue(request);
            rememberDownloadId(id);
            JSObject result = new JSObject();
            result.put("downloadId", id);
            call.resolve(result);
        } catch (Exception ex) {
            // Surface the real cause (storage, permission, invalid URL...) so the
            // UI can show it instead of a generic "try again" message.
            call.reject("Could not start download: " + ex.getMessage(), ex);
        }
    }

    @PluginMethod
    public void getProgress(PluginCall call) {
        long id = resolveId(call);
        JSObject result = new JSObject();
        if (id <= 0 || manager() == null) {
            result.put("status", "IDLE");
            call.resolve(result);
            return;
        }

        Cursor cursor = manager().query(new DownloadManager.Query().setFilterById(id));
        if (cursor == null) {
            result.put("status", "MISSING");
            call.resolve(result);
            return;
        }
        try {
            if (!cursor.moveToFirst()) {
                result.put("status", "MISSING");
                call.resolve(result);
                return;
            }
            int status = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS));
            long bytes = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR));
            long total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES));
            int reason = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON));

            result.put("downloadId", id);
            result.put("bytes", bytes);
            result.put("total", total);
            result.put("reason", reason);
            result.put("status", statusName(status));
            call.resolve(result);
        } finally {
            cursor.close();
        }
    }

    @PluginMethod
    public void cancelDownload(PluginCall call) {
        long id = resolveId(call);
        if (id > 0 && manager() != null) manager().remove(id);
        clearDownloadId();
        call.resolve();
    }

    @PluginMethod
    public void canInstall(PluginCall call) {
        JSObject result = new JSObject();
        boolean allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O
                || getContext().getPackageManager().canRequestPackageInstalls();
        result.put("canInstall", allowed);
        call.resolve(result);
    }

    @PluginMethod
    public void requestInstallPermission(PluginCall call) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                && !getContext().getPackageManager().canRequestPackageInstalls()) {
            Intent intent = new Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + getContext().getPackageName())
            );
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            try {
                getContext().startActivity(intent);
            } catch (Exception ex) {
                call.reject("Could not open install settings", ex);
                return;
            }
        }
        call.resolve();
    }

    @PluginMethod
    public void install(PluginCall call) {
        long id = resolveId(call);
        DownloadManager dm = manager();
        if (id <= 0 || dm == null) {
            call.reject("No downloaded update found");
            return;
        }
        if (downloadStatus(id) != DownloadManager.STATUS_SUCCESSFUL) {
            call.reject("The download has not completed successfully. Please try again.");
            return;
        }
        Uri uri = dm.getUriForDownloadedFile(id);
        if (uri == null) {
            call.reject("The downloaded update is no longer available. Please download it again.");
            return;
        }

        String expectedSha256 = call.getString("expectedSha256");
        String expectedVersion = call.getString("expectedVersion");
        PackageManager pm = getContext().getPackageManager();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !pm.canRequestPackageInstalls()) {
            call.reject("Install from unknown sources is not allowed yet");
            return;
        }

        PackageInfo installed;
        try {
            installed = pm.getPackageInfo(getContext().getPackageName(), signatureFlags());
        } catch (Exception ex) {
            call.reject("Could not verify the installed app certificate", ex);
            return;
        }
        if (!PINNED_CERT_SHA256.equals(signingCertSha256(installed))) {
            call.reject("The installed app is not signed by the pinned certificate");
            return;
        }

        File staged = new File(getContext().getCacheDir(), "sada-pending-update.apk");
        try {
            String actualSha256 = hashAndCopy(uri, staged);
            if (normalizeHash(expectedSha256) == null
                    || !actualSha256.equals(normalizeHash(expectedSha256))) {
                call.reject("The APK SHA-256 does not match the published release");
                return;
            }

            PackageInfo candidate = pm.getPackageArchiveInfo(staged.getAbsolutePath(), signatureFlags());
            if (candidate == null || candidate.versionName == null) {
                call.reject("Could not read the version of the downloaded APK");
                return;
            }
            if (!getContext().getPackageName().equals(candidate.packageName)) {
                call.reject("The downloaded APK is not Sada");
                return;
            }
            if (!PINNED_CERT_SHA256.equals(signingCertSha256(candidate))) {
                call.reject("The APK is not signed by the pinned certificate");
                return;
            }
            if (expectedVersion != null && !expectedVersion.trim().isEmpty()
                    && compareVersions(candidate.versionName, expectedVersion) != 0) {
                call.reject("The APK version does not match the published release");
                return;
            }
            if (compareVersions(candidate.versionName, BuildConfig.VERSION_NAME) <= 0) {
                call.reject("The APK is not newer than the installed version");
                return;
            }

            Intent intent = new Intent(Intent.ACTION_VIEW);
            intent.setDataAndType(uri, "application/vnd.android.package-archive");
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
            getContext().startActivity(intent);
            call.resolve();
        } catch (Exception ex) {
            call.reject("Could not verify the downloaded update: " + ex.getMessage(), ex);
        } finally {
            if (staged.exists() && !staged.delete()) staged.deleteOnExit();
        }
    }

    private static int signatureFlags() {
        int flags = PackageManager.GET_SIGNATURES;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            flags |= PackageManager.GET_SIGNING_CERTIFICATES;
        }
        return flags;
    }

    private static String signingCertSha256(PackageInfo info) {
        if (info == null) return null;
        Signature signature = null;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && info.signingInfo != null) {
            Signature[] signs = info.signingInfo.getApkContentsSigners();
            if (signs != null && signs.length > 0) signature = signs[0];
        }
        if (signature == null && info.signatures != null && info.signatures.length > 0) {
            signature = info.signatures[0];
        }
        return signature == null ? null : sha256Hex(signature.toByteArray());
    }

    /** Streams the APK to a cache file once: hashes it and makes it readable by PackageManager. */
    private String hashAndCopy(Uri uri, File target) throws Exception {
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        try (InputStream input = getContext().getContentResolver().openInputStream(uri);
             FileOutputStream output = new FileOutputStream(target)) {
            if (input == null) throw new IllegalStateException("Downloaded file is not readable");
            byte[] buffer = new byte[8192];
            int count;
            while ((count = input.read(buffer)) != -1) {
                digest.update(buffer, 0, count);
                output.write(buffer, 0, count);
            }
        }
        return sha256Hex(digest.digest());
    }

    private static String sha256Hex(byte[] bytes) {
        char[] hex = "0123456789abcdef".toCharArray();
        StringBuilder result = new StringBuilder(bytes.length * 2);
        for (byte value : bytes) {
            int unsigned = value & 0xff;
            result.append(hex[unsigned >>> 4]).append(hex[unsigned & 0x0f]);
        }
        return result.toString();
    }

    private static String normalizeHash(String raw) {
        if (raw == null) return null;
        String value = raw.trim().toLowerCase(Locale.ROOT);
        if (value.startsWith("sha256:")) value = value.substring(7).trim();
        return value;
    }

    private static int compareVersions(String left, String right) {
        String[] a = versionParts(left);
        String[] b = versionParts(right);
        for (int i = 0; i < Math.max(a.length, b.length); i += 1) {
            int diff = versionPart(a, i) - versionPart(b, i);
            if (diff != 0) return diff > 0 ? 1 : -1;
        }
        return 0;
    }

    private static String[] versionParts(String raw) {
        String value = raw == null ? "" : raw.trim().replaceFirst("(?i)^v", "");
        int suffix = value.indexOf('-');
        if (suffix >= 0) value = value.substring(0, suffix);
        return value.split("\\.");
    }

    private static int versionPart(String[] parts, int index) {
        if (index >= parts.length) return 0;
        String digits = parts[index].replaceAll("\\D", "");
        if (digits.isEmpty()) return 0;
        try {
            return Integer.parseInt(digits);
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    private static String statusName(int status) {
        if (status == DownloadManager.STATUS_SUCCESSFUL) return "SUCCESSFUL";
        if (status == DownloadManager.STATUS_FAILED) return "FAILED";
        if (status == DownloadManager.STATUS_RUNNING) return "RUNNING";
        if (status == DownloadManager.STATUS_PENDING) return "PENDING";
        if (status == DownloadManager.STATUS_PAUSED) return "PAUSED";
        return "UNKNOWN";
    }

    @Override
    protected void handleOnDestroy() {
        if (receiverRegistered) {
            try {
                getContext().unregisterReceiver(downloadReceiver);
            } catch (Exception ignored) {
                // Already unregistered.
            }
            receiverRegistered = false;
        }
        super.handleOnDestroy();
    }
}
