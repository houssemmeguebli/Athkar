package com.company.athkar;

import android.content.Intent;
import android.os.Bundle;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.ryanheise.audioservice.AudioServiceActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends AudioServiceActivity {
    private static final String OVERLAY_CHANNEL = "com.company.athkar/overlay";
    private static final String AUDIO_CHANNEL = "com.company.athkar/audio";

    private MethodChannel overlayChannel;
    private String pendingDhikrId;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        captureIntentDhikrId(getIntent());
    }

    @Override
    protected void onDestroy() {
        DhikrAudioManager.releasePlayer();
        DhikrAudioManager.setChannel(null);
        super.onDestroy();
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        String dhikrId = intent.getStringExtra("dhikrId");
        if (dhikrId != null && !dhikrId.isEmpty()) {
            if (overlayChannel != null) {
                overlayChannel.invokeMethod("openDhikr", dhikrId);
            } else {
                pendingDhikrId = dhikrId;
            }
        }
    }

    private void captureIntentDhikrId(@Nullable Intent intent) {
        if (intent == null) return;
        String dhikrId = intent.getStringExtra("dhikrId");
        if (dhikrId != null && !dhikrId.isEmpty()) {
            pendingDhikrId = dhikrId;
        }
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        overlayChannel = new MethodChannel(
            flutterEngine.getDartExecutor().getBinaryMessenger(),
            OVERLAY_CHANNEL
        );
        overlayChannel.setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "hasOverlayPermission":
                    result.success(DhikrOverlayManager.hasOverlayPermission(this));
                    break;
                case "requestOverlayPermission":
                    DhikrOverlayManager.requestOverlayPermission(this);
                    result.success(null);
                    break;
                case "canScheduleExactAlarms":
                    result.success(DhikrOverlayManager.canScheduleExactAlarms(this));
                    break;
                case "requestExactAlarmPermission":
                    DhikrOverlayManager.requestExactAlarmPermission(this);
                    result.success(null);
                    break;
                case "isIgnoringBatteryOptimizations":
                    result.success(DhikrOverlayManager.isIgnoringBatteryOptimizations(this));
                    break;
                case "requestIgnoreBatteryOptimizations":
                    DhikrOverlayManager.requestIgnoreBatteryOptimizations(this);
                    result.success(null);
                    break;
                case "syncAndSchedule": {
                    String itemsJson = call.argument("itemsJson");
                    Integer freqObj = call.argument("frequencyMinutes");
                    Boolean enabledObj = call.argument("enabled");
                    String themeVariant = call.argument("themeVariant");
                    int frequencyMinutes = freqObj != null ? freqObj : 40;
                    boolean enabled = enabledObj != null ? enabledObj : true;

                    DhikrOverlayManager.saveConfig(
                        this,
                        itemsJson != null ? itemsJson : "[]",
                        frequencyMinutes,
                        enabled,
                        themeVariant
                    );
                    DhikrOverlayManager.scheduleNextAlarm(this);
                    result.success(null);
                    break;
                }
                case "cancelOverlayAlarm":
                    DhikrOverlayManager.cancelAlarm(this);
                    result.success(null);
                    break;
                case "showTestOverlay":
                    if (!DhikrOverlayManager.hasOverlayPermission(this)) {
                        result.success(false);
                    } else {
                        DhikrOverlayManager.showRandomDhikrOverlay(this);
                        result.success(true);
                    }
                    break;
                case "getInitialDhikrId": {
                    String id = pendingDhikrId;
                    pendingDhikrId = null;
                    android.content.SharedPreferences overlayPrefs =
                        getSharedPreferences("athkar_overlay_prefs", MODE_PRIVATE);
                    if (id == null || id.isEmpty()) {
                        id = overlayPrefs.getString("pending_open_dhikr_id", null);
                    }
                    overlayPrefs.edit().remove("pending_open_dhikr_id").apply();
                    result.success(id);
                    break;
                }
                default:
                    result.notImplemented();
                    break;
            }
        });

        MethodChannel audioChannel = new MethodChannel(
            flutterEngine.getDartExecutor().getBinaryMessenger(),
            AUDIO_CHANNEL
        );
        DhikrAudioManager.setChannel(audioChannel);
        audioChannel.setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "hasInternet":
                    result.success(DhikrAudioManager.hasInternetConnection(this));
                    break;
                case "play": {
                    String itemId = call.argument("itemId");
                    String url = call.argument("url");
                    if (itemId == null || url == null || url.isEmpty()) {
                        result.error("INVALID_ARGS", "Missing itemId or url", null);
                    } else {
                        DhikrAudioManager.play(this, itemId, url);
                        result.success(null);
                    }
                    break;
                }
                case "stop":
                    DhikrAudioManager.stop();
                    result.success(null);
                    break;
                default:
                    result.notImplemented();
                    break;
            }
        });
    }
}
