package com.company.athkar;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class DhikrBootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null) return;
        DhikrOverlayManager.handleSystemEvent(context, intent.getAction());
    }
}
