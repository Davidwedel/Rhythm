package com.rhythm.bpm;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

public class OverlayManager {
    private static final String TAG = "OverlayManager";
    private static OverlayService overlayService;

    public static void showOverlay(Context context, int bpm) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (!Settings.canDrawOverlays(context)) {
                Log.w(TAG, "Overlay permission not granted");
                return;
            }
        }

        Intent intent = new Intent(context, OverlayService.class);
        intent.setAction(OverlayService.ACTION_SHOW);
        intent.putExtra(OverlayService.EXTRA_BPM, bpm);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent);
        } else {
            context.startService(intent);
        }

        Log.d(TAG, "Showing overlay with BPM: " + bpm);
    }

    public static void hideOverlay() {
        if (overlayService != null) {
            overlayService.hideOverlay();
        }
        Log.d(TAG, "Hiding overlay");
    }

    public static void updateBpm(int bpm) {
        if (overlayService != null) {
            overlayService.updateBpm(bpm);
        }
        Log.d(TAG, "Updating BPM: " + bpm);
    }

    public static void requestOverlayPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (!Settings.canDrawOverlays(context)) {
                Intent intent = new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:" + context.getPackageName()));
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(intent);
                Log.d(TAG, "Requesting overlay permission");
            } else {
                Log.d(TAG, "Overlay permission already granted");
            }
        }
    }

    public static void setOverlayService(OverlayService service) {
        overlayService = service;
    }

    public static void clearOverlayService() {
        overlayService = null;
    }
}
