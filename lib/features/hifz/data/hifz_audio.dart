import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';

import '../../quran/data/quran_global_audio.dart';
import '../../quran/data/quran_riwaya_service.dart';
import 'hifz_text_source.dart';

/// Plays one ayah, optionally several times in a row, for listening while
/// memorizing. Hafs uses the per-ayah files of the reciter chosen in the
/// reader; Qalun plays the surah file between the ayah's MP3Quran timings.
class HifzAudio {
  HifzAudio() {
    _stateSub = _player.playerStateStream.listen(_onState);
    _posSub = _player.positionStream.listen(_onPosition);
  }

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;

  /// Key of the ayah being played ([HifzAyah.key]), or null.
  final ValueNotifier<String?> playingKey = ValueNotifier(null);
  final ValueNotifier<bool> loading = ValueNotifier(false);

  /// Plays left in the current repeat cycle; 0 means repeat without end.
  int _remaining = 1;
  bool _endless = false;
  int _requestId = 0;
  bool _handlingEnd = false;

  // Qalun clip bounds inside the surah file.
  int? _clipStartMs;
  int? _clipEndMs;
  String? _loadedUrl;

  QaloonReciter? _qaloonReciter;

  /// Plays [ayah] [times] times (0 = until stopped). Returns false when the
  /// audio could not be found or loaded.
  Future<bool> play(HifzAyah ayah, {int times = 1}) async {
    final req = ++_requestId;
    _endless = times <= 0;
    _remaining = _endless ? 0 : times;
    _handlingEnd = false;
    playingKey.value = ayah.key;
    loading.value = true;

    try {
      await QuranGlobalAudio.instance.stop();
      if (ayah.riwaya == QuranRiwaya.hafs) {
        _clipStartMs = null;
        _clipEndMs = null;
        final url = _hafsUrl(ayah);
        if (url == null) throw StateError('no url');
        await _player.stop();
        if (req != _requestId) return false;
        await _player.setAudioSource(AudioSource.uri(
          Uri.parse(url),
          tag: MediaItem(
            id: 'hifz_${ayah.key}',
            title: '${HifzTextSource.surahName(ayah.surah)} • آية ${ayah.ayah}',
            artist: _hafsReaderName(),
          ),
        ));
        _loadedUrl = url;
      } else {
        final clip = await _qaloonClip(ayah);
        if (req != _requestId) return false;
        if (clip == null) throw StateError('no timing');
        _clipStartMs = clip.startMs;
        _clipEndMs = clip.endMs;
        if (_loadedUrl != clip.url) {
          await _player.stop();
          if (req != _requestId) return false;
          await _player.setAudioSource(AudioSource.uri(
            Uri.parse(clip.url),
            tag: MediaItem(
              id: 'hifz_qaloon_${ayah.surah}',
              title: '${HifzTextSource.surahName(ayah.surah)} (قالون)',
              artist: clip.reciter,
            ),
          ));
          _loadedUrl = clip.url;
        }
        await _player.seek(Duration(milliseconds: clip.startMs));
      }
      if (req != _requestId) return false;
      loading.value = false;
      unawaited(_player.play());
      return true;
    } catch (e) {
      debugPrint('[Hifz] audio failed for ${ayah.key}: $e');
      if (req == _requestId) {
        _loadedUrl = null;
        loading.value = false;
        playingKey.value = null;
      }
      return false;
    }
  }

  Future<void> stop() async {
    _requestId++;
    playingKey.value = null;
    loading.value = false;
    await _player.pause();
  }

  void _onState(PlayerState ps) {
    if (playingKey.value == null || loading.value) return;
    if (ps.processingState == ProcessingState.completed) {
      _onClipEnd();
    }
  }

  void _onPosition(Duration pos) {
    final end = _clipEndMs;
    if (end == null || playingKey.value == null || loading.value) return;
    if (pos.inMilliseconds >= end) _onClipEnd();
  }

  Future<void> _onClipEnd() async {
    if (_handlingEnd) return;
    _handlingEnd = true;
    final req = _requestId;
    try {
      if (!_endless) _remaining--;
      if (_endless || _remaining > 0) {
        await _player.pause();
        // A short pause between repetitions gives time to repeat after the
        // reciter.
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (req != _requestId) return;
        await _player.seek(Duration(milliseconds: _clipStartMs ?? 0));
        if (req != _requestId) return;
        unawaited(_player.play());
      } else {
        await _player.pause();
        await _player.seek(Duration(milliseconds: _clipStartMs ?? 0));
        if (req == _requestId) playingKey.value = null;
      }
    } finally {
      _handlingEnd = false;
    }
  }

  String _hafsReaderName() {
    final i = _hafsReaderIndex();
    return '${ReadersConstants.ayahReaderInfo[i]['name']}';
  }

  int _hafsReaderIndex() => AudioCtrl.instance.state.ayahReaderIndex.value
      .clamp(0, ReadersConstants.ayahReaderInfo.length - 1);

  String? _hafsUrl(HifzAyah ayah) {
    final reader = ReadersConstants.ayahReaderInfo[_hafsReaderIndex()];
    final baseUrl = reader['url'] as String;
    final dir = reader['readerD'] as String;
    if (baseUrl == ReadersConstants.ayahs1stSource) {
      final uq = ayah.hafsUq;
      if (uq == null) return null;
      return '$baseUrl$dir/$uq.mp3';
    }
    final s = ayah.surah.toString().padLeft(3, '0');
    final a = ayah.ayah.toString().padLeft(3, '0');
    return '$baseUrl$dir/$s$a.mp3';
  }

  Future<({String url, int startMs, int endMs, String reciter})?> _qaloonClip(
    HifzAyah ayah,
  ) async {
    final service = QaloonMushafService.instance;
    final reciters = await service.fetchQaloonReciters();
    final ordered = <QaloonReciter>[
      if (_qaloonReciter != null) _qaloonReciter!,
      ...reciters.where((r) => r.id != _qaloonReciter?.id),
    ];
    for (final r in ordered) {
      if (r.moshafId == null) continue;
      final timings = await service.fetchSurahTimings(ayah.surah, r.moshafId!);
      for (final t in timings) {
        if (t.ayah == ayah.ayah) {
          _qaloonReciter = r;
          final padded = ayah.surah.toString().padLeft(3, '0');
          return (
            url: '${r.surahServerUrl}$padded.mp3',
            startMs: t.startMs,
            endMs: t.endMs,
            reciter: r.name,
          );
        }
      }
    }
    return null;
  }

  Future<void> dispose() async {
    _requestId++;
    await _stateSub?.cancel();
    await _posSub?.cancel();
    playingKey.dispose();
    loading.dispose();
    await _player.dispose();
  }
}
