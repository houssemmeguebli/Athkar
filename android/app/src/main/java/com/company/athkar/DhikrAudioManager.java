package com.company.athkar;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.NetworkInfo;
import android.os.Handler;
import android.os.Looper;

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

import io.flutter.plugin.common.MethodChannel;

public final class DhikrAudioManager {
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final ExecutorService downloadExecutor = Executors.newSingleThreadExecutor();
    private static final AtomicInteger requestSeq = new AtomicInteger(0);

    private static MediaPlayer mediaPlayer;
    private static MethodChannel audioChannel;

    private DhikrAudioManager() {}

    public static void setChannel(MethodChannel channel) {
        audioChannel = channel;
    }

    @SuppressWarnings("deprecation")
    public static boolean hasInternetConnection(Context context) {
        ConnectivityManager cm =
            (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (cm == null) return false;

        Network activeNetwork = cm.getActiveNetwork();
        if (activeNetwork != null) {
            NetworkCapabilities caps = cm.getNetworkCapabilities(activeNetwork);
            if (caps != null) {
                return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                    || caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
                    || caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
                    || caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET);
            }
        }

        NetworkInfo activeInfo = cm.getActiveNetworkInfo();
        return activeInfo != null && activeInfo.isConnected();
    }

    public static void play(Context context, final String itemId, final String rawUrl) {
        final Context appContext = context.getApplicationContext();
        if (!hasInternetConnection(appContext)) {
            stop();
            notifyState("offline", itemId);
            return;
        }

        final int mySeq = requestSeq.incrementAndGet();
        releasePlayer();
        notifyState("loading", itemId);

        downloadExecutor.execute(() -> {
            if (requestSeq.get() != mySeq) return;

            try {
                File cacheDir = new File(appContext.getCacheDir(), "audio_cache");
                if (!cacheDir.exists()) {
                    cacheDir.mkdirs();
                }

                String safeName = itemId.replaceAll("[^a-zA-Z0-9_-]", "_");
                File cachedFile = new File(cacheDir, safeName + ".mp3");

                if (!cachedFile.exists() || cachedFile.length() == 0) {
                    downloadFollowingRedirects(rawUrl, cachedFile);
                }

                if (requestSeq.get() != mySeq) return;

                mainHandler.post(() -> {
                    if (requestSeq.get() != mySeq) return;
                    startLocalPlayback(itemId, cachedFile);
                });
            } catch (Exception e) {
                if (requestSeq.get() != mySeq) return;
                notifyState("error", itemId);
            }
        });
    }

    private static void downloadFollowingRedirects(String urlString, File targetFile) throws Exception {
        String currentUrl = urlString;
        HttpURLConnection conn = null;

        try {
            for (int redirect = 0; redirect < 6; redirect++) {
                URL url = new URL(currentUrl);
                conn = (HttpURLConnection) url.openConnection();
                conn.setInstanceFollowRedirects(false);
                conn.setConnectTimeout(10_000);
                conn.setReadTimeout(15_000);
                conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Android) AthkarApp/1.0");
                conn.connect();

                int code = conn.getResponseCode();
                if (code == HttpURLConnection.HTTP_MOVED_PERM
                        || code == HttpURLConnection.HTTP_MOVED_TEMP
                        || code == HttpURLConnection.HTTP_SEE_OTHER
                        || code == 307
                        || code == 308) {
                    String location = conn.getHeaderField("Location");
                    conn.disconnect();
                    conn = null;
                    if (location == null || location.isEmpty()) {
                        throw new Exception("Empty redirect location");
                    }
                    URL base = new URL(currentUrl);
                    currentUrl = new URL(base, location).toString();
                    continue;
                }

                if (code < 200 || code >= 300) {
                    throw new Exception("HTTP status " + code);
                }

                File tempFile = new File(targetFile.getAbsolutePath() + ".tmp");
                try (InputStream in = conn.getInputStream();
                     FileOutputStream out = new FileOutputStream(tempFile)) {
                    byte[] buffer = new byte[8192];
                    int read;
                    while ((read = in.read(buffer)) != -1) {
                        out.write(buffer, 0, read);
                    }
                    out.flush();
                }

                if (targetFile.exists()) {
                    targetFile.delete();
                }
                if (!tempFile.renameTo(targetFile)) {
                    throw new Exception("Failed to rename audio cache file");
                }
                return;
            }
            throw new Exception("Too many redirects");
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    private static void startLocalPlayback(final String itemId, final File file) {
        releasePlayer();
        final MediaPlayer mp = new MediaPlayer();
        mediaPlayer = mp;

        try {
            mp.setAudioAttributes(
                new AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .build()
            );
            mp.setDataSource(file.getAbsolutePath());
            mp.setOnCompletionListener(completedMp -> {
                if (completedMp == mediaPlayer) {
                    releasePlayer();
                    notifyState("idle", null);
                }
            });
            mp.setOnErrorListener((errorMp, what, extra) -> {
                if (errorMp == mediaPlayer) {
                    releasePlayer();
                    if (file.exists()) file.delete();
                    notifyState("error", itemId);
                }
                return true;
            });
            mp.prepare();
            mp.start();
            notifyState("playing", itemId);
        } catch (Exception e) {
            releasePlayer();
            if (file.exists()) file.delete();
            notifyState("error", itemId);
        }
    }

    public static void stop() {
        requestSeq.incrementAndGet();
        releasePlayer();
        notifyState("idle", null);
    }

    public static void releasePlayer() {
        if (mediaPlayer != null) {
            final MediaPlayer mp = mediaPlayer;
            mediaPlayer = null;
            try {
                mp.setOnPreparedListener(null);
                mp.setOnCompletionListener(null);
                mp.setOnErrorListener(null);
                if (mp.isPlaying()) {
                    mp.stop();
                }
                mp.reset();
            } catch (Exception ignored) {
            }
            try {
                mp.release();
            } catch (Exception ignored) {
            }
        }
    }

    private static void notifyState(final String state, final String itemId) {
        mainHandler.post(() -> {
            if (audioChannel == null) return;
            Map<String, Object> args = new HashMap<>();
            args.put("state", state);
            args.put("itemId", itemId);
            audioChannel.invokeMethod("onAudioState", args);
        });
    }
}
