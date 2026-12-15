# Keep rules for release builds (R8 is on by default for Flutter release).
# Quran audio works in debug but fails in release, so make sure the
# audio + network plugins are not stripped or renamed.

# audio_service (background playback, MainActivity extends AudioServiceActivity)
-keep class com.ryanheise.** { *; }
-dontwarn com.ryanheise.**

# just_audio -> ExoPlayer / AndroidX Media3
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**
-keep class com.google.android.exoplayer2.** { *; }
-dontwarn com.google.android.exoplayer2.**
-keep class androidx.media.** { *; }
-keep class android.support.v4.media.** { *; }

# connectivity_plus (used by quran_library before streaming/downloading)
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# path_provider / shared_preferences used for audio cache paths
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# App's own native code (MethodChannels: overlay, dhikr audio)
-keep class com.company.athkar.** { *; }

# Flutter deferred components reference Play Core, which this app doesn't ship
-dontwarn com.google.android.play.core.**
