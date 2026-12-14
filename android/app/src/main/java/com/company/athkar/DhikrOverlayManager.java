package com.company.athkar;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.TextUtils;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.Random;

import io.flutter.FlutterInjector;

public final class DhikrOverlayManager {
    private static final String PREFS_NAME = "athkar_overlay_prefs";
    private static final String KEY_ITEMS_JSON = "dhikr_items_json";
    private static final String KEY_LAST_ID = "last_shown_id";
    private static final String KEY_FREQUENCY_MINUTES = "frequency_minutes";
    private static final String KEY_ENABLED = "enabled";
    private static final String KEY_THEME_VARIANT = "theme_variant";
    private static final String KEY_NEXT_ALARM_AT = "next_alarm_at";

    private static final int ALARM_REQUEST_CODE = 4201;
    private static final long AUTO_DISMISS_MS = 15_000L;

    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static View activeOverlayView;
    private static Runnable pendingDismissRunnable;

    private DhikrOverlayManager() {}

    public static boolean hasOverlayPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            return Settings.canDrawOverlays(context);
        }
        return true;
    }

    public static void requestOverlayPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Intent intent = new Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:" + context.getPackageName())
            );
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(intent);
        }
    }

    public static boolean canScheduleExactAlarms(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            return am != null && am.canScheduleExactAlarms();
        }
        return true;
    }

    public static void requestExactAlarmPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                Intent intent = new Intent(
                    Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                    Uri.parse("package:" + context.getPackageName())
                );
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(intent);
            } catch (Exception ignored) {
            }
        }
    }

    public static boolean isIgnoringBatteryOptimizations(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            return pm != null && pm.isIgnoringBatteryOptimizations(context.getPackageName());
        }
        return true;
    }

    public static void requestIgnoreBatteryOptimizations(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                Intent intent = new Intent(
                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                    Uri.parse("package:" + context.getPackageName())
                );
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(intent);
            } catch (Exception e) {
                try {
                    Intent fallback = new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);
                    fallback.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    context.startActivity(fallback);
                } catch (Exception ignored) {
                }
            }
        }
    }

    public static void saveConfig(
        Context context,
        String itemsJson,
        int frequencyMinutes,
        boolean enabled,
        String themeVariant
    ) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        prefs.edit()
            .putString(KEY_ITEMS_JSON, itemsJson)
            .putInt(KEY_FREQUENCY_MINUTES, Math.max(1, frequencyMinutes))
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_THEME_VARIANT, themeVariant != null ? themeVariant : "classic")
            .apply();
    }

    public static void scheduleNextAlarm(Context context) {
        cancelAlarm(context);

        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        boolean enabled = prefs.getBoolean(KEY_ENABLED, true);
        if (!enabled || !hasOverlayPermission(context)) {
            return;
        }

        String itemsJson = prefs.getString(KEY_ITEMS_JSON, null);
        if (itemsJson == null || itemsJson.isEmpty() || "[]".equals(itemsJson)) {
            return;
        }

        int frequencyMinutes = Math.max(1, prefs.getInt(KEY_FREQUENCY_MINUTES, 40));
        long triggerAtMillis = System.currentTimeMillis() + frequencyMinutes * 60_000L;
        prefs.edit().putLong(KEY_NEXT_ALARM_AT, triggerAtMillis).apply();

        AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (alarmManager == null) return;

        PendingIntent pi = buildAlarmPendingIntent(context);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
        }
    }

    public static void cancelAlarm(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        prefs.edit().remove(KEY_NEXT_ALARM_AT).apply();
        AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (alarmManager == null) return;
        PendingIntent pi = buildAlarmPendingIntent(context);
        alarmManager.cancel(pi);
        pi.cancel();
    }

    public static void handleSystemEvent(Context context, String action) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        if (!prefs.getBoolean(KEY_ENABLED, true) || !hasOverlayPermission(context)) {
            return;
        }

        long now = System.currentTimeMillis();
        long nextAlarmAt = prefs.getLong(KEY_NEXT_ALARM_AT, 0L);

        if (Intent.ACTION_USER_PRESENT.equals(action)) {
            if (nextAlarmAt > 0 && now >= nextAlarmAt) {
                showRandomDhikrOverlay(context);
                scheduleNextAlarm(context);
            } else if (nextAlarmAt == 0L) {
                scheduleNextAlarm(context);
            }
            return;
        }

        // Reboot, app update, or clock/timezone change: re-register exact alarm.
        scheduleNextAlarm(context);
    }

    private static PendingIntent buildAlarmPendingIntent(Context context) {
        Intent intent = new Intent(context, DhikrOverlayReceiver.class);
        intent.setAction(DhikrOverlayReceiver.ACTION_SHOW_DHIKR);
        return PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
    }

    public static void showRandomDhikrOverlay(Context context) {
        if (!hasOverlayPermission(context)) return;

        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        if (!prefs.getBoolean(KEY_ENABLED, true)) return;

        String itemsJson = prefs.getString(KEY_ITEMS_JSON, null);
        if (itemsJson == null || itemsJson.isEmpty()) return;

        try {
            JSONArray array = new JSONArray(itemsJson);
            if (array.length() == 0) return;

            String lastId = prefs.getString(KEY_LAST_ID, null);
            int chosenIndex = pickIndex(array, lastId);
            JSONObject item = array.getJSONObject(chosenIndex);

            String id = item.optString("id", "");
            String arabic = item.optString("arabic", "");
            int repeat = Math.max(1, item.optInt("repeat", 1));
            String themeVariant = prefs.getString(KEY_THEME_VARIANT, "classic");

            if (arabic.isEmpty()) return;

            prefs.edit().putString(KEY_LAST_ID, id).apply();
            showOverlay(context.getApplicationContext(), id, arabic, repeat, themeVariant);
        } catch (Exception ignored) {
        }
    }

    private static int pickIndex(JSONArray array, String lastId) {
        int len = array.length();
        if (len <= 1) return 0;

        Random random = new Random();
        if (lastId == null) {
            return random.nextInt(len);
        }

        for (int attempt = 0; attempt < 5; attempt++) {
            int idx = random.nextInt(len);
            if (!lastId.equals(array.optJSONObject(idx).optString("id", ""))) {
                return idx;
            }
        }
        return random.nextInt(len);
    }

    public static void showOverlay(
        final Context appContext,
        final String dhikrId,
        final String arabicText,
        final int repeat,
        final String themeVariant
    ) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            showOverlayOnMainThread(appContext, dhikrId, arabicText, repeat, themeVariant);
        } else {
            mainHandler.post(() -> showOverlayOnMainThread(appContext, dhikrId, arabicText, repeat, themeVariant));
        }
    }

    private static void showOverlayOnMainThread(
        final Context appContext,
        final String dhikrId,
        final String arabicText,
        final int repeat,
        final String themeVariant
    ) {
        if (!hasOverlayPermission(appContext)) return;

        final WindowManager wm = (WindowManager) appContext.getSystemService(Context.WINDOW_SERVICE);
        if (wm == null) return;

        dismissOverlayImmediate(wm);

        final boolean isModern = "modern".equals(themeVariant);
        final int bgColor = isModern ? Color.parseColor("#F5141518") : Color.parseColor("#F50F3D3A");
        final int textColor = isModern ? Color.parseColor("#F0EDE8") : Color.parseColor("#F5F0E8");
        final int accentColor = isModern ? Color.parseColor("#C9A227") : Color.parseColor("#D4A853");
        final int pillBgColor = isModern ? Color.parseColor("#26C9A227") : Color.parseColor("#26D4A853");

        final FrameLayout root = new FrameLayout(appContext);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        int sideMargin = dp(appContext, 16);
        int topMargin = dp(appContext, 42);
        root.setPadding(sideMargin, topMargin, sideMargin, dp(appContext, 8));

        final LinearLayout card = new LinearLayout(appContext);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        int cardPadH = dp(appContext, 18);
        int cardPadV = dp(appContext, 14);
        card.setPadding(cardPadH, cardPadV, cardPadH, cardPadV);

        GradientDrawable cardBg = new GradientDrawable();
        cardBg.setColor(bgColor);
        cardBg.setCornerRadius(dp(appContext, 18));
        cardBg.setStroke(dp(appContext, 1), accentColor);
        card.setBackground(cardBg);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            card.setElevation(dp(appContext, 10));
        }

        // Header row: title + repeat badge + close button
        LinearLayout header = new LinearLayout(appContext);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);
        header.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);

        Typeface uiFont = loadAssetTypeface(appContext, "assets/fonts/Tajawal-Bold.ttf");
        Typeface arabicFont = loadAssetTypeface(appContext, "assets/fonts/Amiri-Regular.ttf");

        TextView titleView = new TextView(appContext);
        titleView.setText("أذكاري");
        titleView.setTextColor(accentColor);
        titleView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        if (uiFont != null) titleView.setTypeface(uiFont, Typeface.BOLD);

        LinearLayout.LayoutParams titleParams = new LinearLayout.LayoutParams(
            0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f
        );
        header.addView(titleView, titleParams);

        TextView repeatBadge = new TextView(appContext);
        repeatBadge.setText(repeat == 1 ? "مرة واحدة" : repeat + " مرات");
        repeatBadge.setTextColor(accentColor);
        repeatBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        repeatBadge.setPadding(dp(appContext, 10), dp(appContext, 3), dp(appContext, 10), dp(appContext, 3));
        if (uiFont != null) repeatBadge.setTypeface(uiFont);
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setColor(pillBgColor);
        pillBg.setCornerRadius(dp(appContext, 12));
        repeatBadge.setBackground(pillBg);

        LinearLayout.LayoutParams badgeParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT
        );
        badgeParams.setMarginEnd(dp(appContext, 8));
        header.addView(repeatBadge, badgeParams);

        TextView closeBtn = new TextView(appContext);
        closeBtn.setText("✕");
        closeBtn.setTextColor(textColor);
        closeBtn.setAlpha(0.75f);
        closeBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        closeBtn.setGravity(Gravity.CENTER);
        closeBtn.setPadding(dp(appContext, 8), dp(appContext, 2), dp(appContext, 4), dp(appContext, 2));
        closeBtn.setOnClickListener(v -> dismissOverlayAnimated(wm));
        header.addView(closeBtn);

        card.addView(header);

        // Dhikr body text
        TextView bodyView = new TextView(appContext);
        bodyView.setText(arabicText);
        bodyView.setTextColor(textColor);
        bodyView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        bodyView.setLineSpacing(0f, 1.45f);
        bodyView.setGravity(Gravity.CENTER);
        bodyView.setMaxLines(6);
        bodyView.setEllipsize(TextUtils.TruncateAt.END);
        if (arabicFont != null) bodyView.setTypeface(arabicFont);
        LinearLayout.LayoutParams bodyParams = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT
        );
        bodyParams.topMargin = dp(appContext, 10);
        bodyParams.bottomMargin = dp(appContext, 8);
        card.addView(bodyView, bodyParams);

        // Subtle footer hint
        TextView hintView = new TextView(appContext);
        hintView.setText("اضغط لفتح الذكر أو اسحب للإغلاق");
        hintView.setTextColor(textColor);
        hintView.setAlpha(0.55f);
        hintView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        hintView.setGravity(Gravity.CENTER);
        if (uiFont != null) hintView.setTypeface(uiFont);
        card.addView(hintView);

        // Tap card to open fullscreen dhikr, or swipe up/sideways to dismiss
        final float[] touchDown = new float[2];
        card.setOnTouchListener(new View.OnTouchListener() {
            private boolean moved = false;

            @Override
            public boolean onTouch(View v, MotionEvent event) {
                switch (event.getActionMasked()) {
                    case MotionEvent.ACTION_DOWN:
                        touchDown[0] = event.getRawX();
                        touchDown[1] = event.getRawY();
                        moved = false;
                        return true;
                    case MotionEvent.ACTION_MOVE:
                        float dx = event.getRawX() - touchDown[0];
                        float dy = event.getRawY() - touchDown[1];
                        if (Math.abs(dx) > dp(appContext, 12) || dy < -dp(appContext, 12)) {
                            moved = true;
                            card.setTranslationX(dx);
                            if (dy < 0) card.setTranslationY(dy);
                            float progress = Math.min(1f, (Math.abs(dx) + Math.max(0f, -dy)) / dp(appContext, 140));
                            card.setAlpha(1f - progress * 0.7f);
                        }
                        return true;
                    case MotionEvent.ACTION_UP:
                        float totalDx = event.getRawX() - touchDown[0];
                        float totalDy = event.getRawY() - touchDown[1];
                        if (moved && (Math.abs(totalDx) > dp(appContext, 70) || totalDy < -dp(appContext, 45))) {
                            dismissOverlayImmediate(wm);
                        } else if (!moved) {
                            openDhikrInApp(appContext, dhikrId);
                            mainHandler.postDelayed(() -> dismissOverlayImmediate(wm), 300L);
                        } else {
                            card.animate().translationX(0f).translationY(0f).alpha(1f).setDuration(150).start();
                        }
                        return true;
                    default:
                        return false;
                }
            }
        });

        root.addView(card, new FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT
        ));

        int layoutType = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
            ? WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            : WindowManager.LayoutParams.TYPE_PHONE;

        WindowManager.LayoutParams params = new WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        );
        params.gravity = Gravity.TOP | Gravity.CENTER_HORIZONTAL;

        try {
            wm.addView(root, params);
            activeOverlayView = root;

            card.setAlpha(0f);
            card.setTranslationY(-dp(appContext, 36));
            card.animate().alpha(1f).translationY(0f).setDuration(250).start();

            pendingDismissRunnable = () -> dismissOverlayAnimated(wm);
            mainHandler.postDelayed(pendingDismissRunnable, AUTO_DISMISS_MS);
        } catch (Exception ignored) {
            activeOverlayView = null;
        }
    }

    private static void openDhikrInApp(Context appContext, String dhikrId) {
        if (dhikrId != null && !dhikrId.isEmpty()) {
            appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString("pending_open_dhikr_id", dhikrId)
                .apply();
        }
        Intent launch = new Intent(appContext, MainActivity.class);
        launch.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK
                | Intent.FLAG_ACTIVITY_SINGLE_TOP
                | Intent.FLAG_ACTIVITY_CLEAR_TOP
                | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
        );
        if (dhikrId != null && !dhikrId.isEmpty()) {
            launch.putExtra("dhikrId", dhikrId);
        }
        try {
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags |= PendingIntent.FLAG_IMMUTABLE;
            }
            PendingIntent.getActivity(appContext, 4202, launch, flags).send();
        } catch (Exception e) {
            try {
                appContext.startActivity(launch);
            } catch (Exception ignored) {
            }
        }
    }

    private static void dismissOverlayAnimated(final WindowManager wm) {
        if (pendingDismissRunnable != null) {
            mainHandler.removeCallbacks(pendingDismissRunnable);
            pendingDismissRunnable = null;
        }
        final View view = activeOverlayView;
        if (view == null) return;

        view.animate()
            .alpha(0f)
            .translationY(-dp(view.getContext(), 24))
            .setDuration(200)
            .withEndAction(() -> dismissOverlayImmediate(wm))
            .start();
    }

    private static void dismissOverlayImmediate(WindowManager wm) {
        if (pendingDismissRunnable != null) {
            mainHandler.removeCallbacks(pendingDismissRunnable);
            pendingDismissRunnable = null;
        }
        if (activeOverlayView != null) {
            try {
                wm.removeViewImmediate(activeOverlayView);
            } catch (Exception ignored) {
                try {
                    wm.removeView(activeOverlayView);
                } catch (Exception ignored2) {
                }
            }
            activeOverlayView = null;
        }
    }

    private static Typeface loadAssetTypeface(Context context, String assetPath) {
        try {
            String key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(assetPath);
            return Typeface.createFromAsset(context.getAssets(), key);
        } catch (Exception e) {
            try {
                return Typeface.createFromAsset(context.getAssets(), "flutter_assets/" + assetPath);
            } catch (Exception ignored) {
                return null;
            }
        }
    }

    private static int dp(Context context, int value) {
        return Math.round(value * context.getResources().getDisplayMetrics().density);
    }
}
