package com.potkast.app;

import android.graphics.Color;
import android.os.Build;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;

import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/**
 * Keeps the Android system status bar background color and icon contrast aligned
 * across API 24-36 (legacy opaque status bars on Android 7-14 and edge-to-edge on 15+).
 */
@CapacitorPlugin(name = "SystemTheme")
public class SystemThemePlugin extends Plugin {

    @PluginMethod
    public void apply(PluginCall call) {
        final boolean dark = Boolean.TRUE.equals(call.getBoolean("dark", false));
        final String colorHex = call.getString("color", dark ? "#0C0A09" : "#FAFAF9");

        getBridge().executeOnMainThread(() -> {
            if (getActivity() == null) {
                call.resolve();
                return;
            }
            Window window = getActivity().getWindow();
            View decor = window.getDecorView();
            WindowInsetsControllerCompat controller = WindowCompat.getInsetsController(window, decor);
            controller.setAppearanceLightStatusBars(!dark);
            controller.setAppearanceLightNavigationBars(!dark);

            int parsedColor = Color.parseColor(colorHex);
            decor.setBackgroundColor(parsedColor);

            try {
                window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS);
                window.setStatusBarColor(parsedColor);
                window.setNavigationBarColor(Color.parseColor(dark ? "#0C0A09" : "#FAFAF9"));
            } catch (Exception ignored) {
                // Fallback cleanly if a vendor ROM rejects custom bar colors.
            }
            call.resolve();
        });
    }
}
