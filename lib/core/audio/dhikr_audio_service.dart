import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../localization/app_strings.dart';

enum DhikrPlaybackStatus { idle, loading, playing }

class DhikrAudioState {
  const DhikrAudioState({
    this.itemId,
    this.status = DhikrPlaybackStatus.idle,
    this.errorMessage,
  });

  final String? itemId;
  final DhikrPlaybackStatus status;
  final String? errorMessage;

  bool isLoading(String id) =>
      itemId == id && status == DhikrPlaybackStatus.loading;

  bool isPlaying(String id) =>
      itemId == id && status == DhikrPlaybackStatus.playing;

  bool isActive(String id) => isLoading(id) || isPlaying(id);
}

final dhikrAudioProvider =
    NotifierProvider<DhikrAudioNotifier, DhikrAudioState>(
  DhikrAudioNotifier.new,
);

class DhikrAudioNotifier extends Notifier<DhikrAudioState> {
  static const _channel = MethodChannel('com.company.athkar/audio');
  static bool _listenerAttached = false;

  @override
  DhikrAudioState build() {
    if (Platform.isAndroid && !_listenerAttached) {
      _listenerAttached = true;
      _channel.setMethodCallHandler(_handleNativeCall);
    }
    return const DhikrAudioState();
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onAudioState') return;
    final args = Map<Object?, Object?>.from(call.arguments as Map);
    final rawState = args['state'] as String? ?? 'idle';
    final itemId = args['itemId'] as String?;

    switch (rawState) {
      case 'loading':
        state = DhikrAudioState(
          itemId: itemId,
          status: DhikrPlaybackStatus.loading,
        );
      case 'playing':
        state = DhikrAudioState(
          itemId: itemId,
          status: DhikrPlaybackStatus.playing,
        );
      case 'offline':
        state = DhikrAudioState(
          itemId: itemId,
          status: DhikrPlaybackStatus.idle,
          errorMessage: AppStrings.audioNoInternet,
        );
      case 'error':
        state = DhikrAudioState(
          itemId: itemId,
          status: DhikrPlaybackStatus.idle,
          errorMessage: AppStrings.audioError,
        );
      default:
        state = const DhikrAudioState();
    }
  }

  /// Toggles audio playback for [itemId] and [audioUrl].
  /// Returns `null` on success, or an Arabic message if offline / unavailable.
  Future<String?> togglePlay({
    required String itemId,
    required String? audioUrl,
  }) async {
    if (audioUrl == null || audioUrl.trim().isEmpty) {
      return null;
    }

    if (state.isActive(itemId)) {
      await stop();
      return null;
    }

    if (!Platform.isAndroid) {
      return AppStrings.audioError;
    }

    state = DhikrAudioState(
      itemId: itemId,
      status: DhikrPlaybackStatus.loading,
    );

    try {
      final connected =
          await _channel.invokeMethod<bool>('hasInternet') ?? false;
      if (!connected) {
        state = const DhikrAudioState(status: DhikrPlaybackStatus.idle);
        return AppStrings.audioNoInternet;
      }

      await _channel.invokeMethod<void>('play', {
        'itemId': itemId,
        'url': audioUrl,
      });
      return null;
    } on MissingPluginException {
      state = const DhikrAudioState(status: DhikrPlaybackStatus.idle);
      return 'يرجى إعادة تشغيل التطبيق بالكامل (Rebuild) لتفعيل الصوت';
    } catch (_) {
      state = const DhikrAudioState(status: DhikrPlaybackStatus.idle);
      return AppStrings.audioError;
    }
  }

  Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {}
    state = const DhikrAudioState();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = DhikrAudioState(itemId: state.itemId, status: state.status);
    }
  }
}
