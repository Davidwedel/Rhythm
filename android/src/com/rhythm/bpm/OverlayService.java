package com.rhythm.bpm;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.view.WindowManager;
import android.widget.TextView;

public class OverlayService extends Service {
    private static final String TAG = "OverlayService";
    private static final String CHANNEL_ID = "OverlayServiceChannel";
    private static final int NOTIFICATION_ID = 1;

    public static final String ACTION_SHOW = "com.rhythm.bpm.ACTION_SHOW";
    public static final String ACTION_HIDE = "com.rhythm.bpm.ACTION_HIDE";
    public static final String ACTION_UPDATE = "com.rhythm.bpm.ACTION_UPDATE";
    public static final String EXTRA_BPM = "bpm";

    private WindowManager windowManager;
    private View overlayView;
    private TextView bpmTextView;
    private int currentBpm = 0;

    @Override
    public void onCreate() {
        super.onCreate();
        OverlayManager.setOverlayService(this);

        createNotificationChannel();
        startForeground(NOTIFICATION_ID, createNotification());

        Log.d(TAG, "Service created");
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && intent.getAction() != null) {
            String action = intent.getAction();

            if (ACTION_SHOW.equals(action)) {
                int bpm = intent.getIntExtra(EXTRA_BPM, 0);
                showOverlay(bpm);
            } else if (ACTION_HIDE.equals(action)) {
                hideOverlay();
                stopSelf();
            } else if (ACTION_UPDATE.equals(action)) {
                int bpm = intent.getIntExtra(EXTRA_BPM, 0);
                updateBpm(bpm);
            }
        }

        return START_STICKY;
    }

    private void showOverlay(int bpm) {
        if (overlayView != null) {
            updateBpm(bpm);
            return;
        }

        currentBpm = bpm;
        windowManager = (WindowManager) getSystemService(WINDOW_SERVICE);

        int layoutFlag;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            layoutFlag = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY;
        } else {
            layoutFlag = WindowManager.LayoutParams.TYPE_PHONE;
        }

        WindowManager.LayoutParams params = new WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                layoutFlag,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE |
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL |
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT
        );

        params.gravity = Gravity.TOP | Gravity.CENTER_HORIZONTAL;
        params.x = 0;
        params.y = 100;

        // Create a simple text view for the overlay
        bpmTextView = new TextView(this);
        bpmTextView.setText(bpm > 0 ? bpm + " BPM" : "-- BPM");
        bpmTextView.setTextColor(Color.WHITE);
        bpmTextView.setTextSize(32);
        bpmTextView.setBackgroundColor(Color.argb(200, 33, 33, 33));
        bpmTextView.setPadding(40, 20, 40, 20);
        bpmTextView.setShadowLayer(10, 0, 0, Color.BLACK);

        overlayView = bpmTextView;

        try {
            windowManager.addView(overlayView, params);
            Log.d(TAG, "Overlay shown with BPM: " + bpm);
        } catch (Exception e) {
            Log.e(TAG, "Error showing overlay", e);
        }
    }

    public void hideOverlay() {
        if (overlayView != null && windowManager != null) {
            try {
                windowManager.removeView(overlayView);
                overlayView = null;
                bpmTextView = null;
                Log.d(TAG, "Overlay hidden");
            } catch (Exception e) {
                Log.e(TAG, "Error hiding overlay", e);
            }
        }
        stopSelf();
    }

    public void updateBpm(int bpm) {
        currentBpm = bpm;
        if (bpmTextView != null) {
            bpmTextView.post(() -> {
                bpmTextView.setText(bpm > 0 ? bpm + " BPM" : "-- BPM");
                Log.d(TAG, "BPM updated to: " + bpm);
            });
        }
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
        hideOverlay();
        OverlayManager.clearOverlayService();
        Log.d(TAG, "Service destroyed");
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Rhythm BPM Overlay",
                    NotificationManager.IMPORTANCE_LOW
            );
            channel.setDescription("Shows BPM overlay when app is in background");

            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
                manager.createNotificationChannel(channel);
            }
        }
    }

    private Notification createNotification() {
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(this, CHANNEL_ID);
        } else {
            builder = new Notification.Builder(this);
        }

        return builder
                .setContentTitle("Rhythm BPM")
                .setContentText("BPM overlay active")
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .build();
    }
}
