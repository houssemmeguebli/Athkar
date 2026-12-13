package com.company.athkar;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.PowerManager;

public class DhikrOverlayReceiver extends BroadcastReceiver {
    public static final String ACTION_SHOW_DHIKR = "com.company.athkar.ACTION_SHOW_DHIKR";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null) return;
        String action = intent.getAction();

        if (ACTION_SHOW_DHIKR.equals(action)) {
            PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            PowerManager.WakeLock wakeLock = null;
            if (pm != null) {
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "athkar:dhikr_alarm");
                wakeLock.acquire(2_000L);
            }
            try {
                DhikrOverlayManager.showRandomDhikrOverlay(context);
                DhikrOverlayManager.scheduleNextAlarm(context);
            } finally {
                if (wakeLock != null && wakeLock.isHeld()) {
                    wakeLock.release();
                }
            }
        }
    }
}
