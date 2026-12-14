import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:quran_library/quran_library.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';
import 'quran_riwaya_service.dart';

class QuranGlobalTrack {
  const QuranGlobalTrack({
    required this.surahNumber,
    required this.surahName,
    required this.reciterName,
    required this.riwaya,
  });

  final int surahNumber;
  final String surahName;
  final String reciterName;
  final QuranRiwaya riwaya;
}

class QuranGlobalAudio {
  QuranGlobalAudio._() {
    _initListeners();
  }

  static final QuranGlobalAudio instance = QuranGlobalAudio._();

  final AudioPlayer qaloonPlayer = AudioPlayer();
  final ValueNotifier<QuranGlobalTrack?> activeTrack = ValueNotifier(null);
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> isBuffering = ValueNotifier(false);

  QaloonReciter? _currentQaloonReciter;

  StreamSubscription<PlayerState>? _qaloonSub;
  StreamSubscription<PlayerState>? _hafsSub;

  AudioCtrl get _audioCtrl => AudioCtrl.instance;

  AudioPlayer? get activePlayer {
    final track = activeTrack.value;
    if (track == null) return null;
    return track.riwaya == QuranRiwaya.qaloon
        ? qaloonPlayer
        : _audioCtrl.state.audioPlayer;
  }

  void _initListeners() {
    _qaloonSub = qaloonPlayer.playerStateStream.listen((ps) {
      if (activeTrack.value?.riwaya == QuranRiwaya.qaloon) {
        isPlaying.value = ps.playing;
        isBuffering.value = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        if (ps.processingState == ProcessingState.idle) {
          activeTrack.value = null;
          isPlaying.value = false;
        }
      }
    });

    _hafsSub = _audioCtrl.state.audioPlayer.playerStateStream.listen((ps) {
      if (activeTrack.value?.riwaya == QuranRiwaya.hafs) {
        isPlaying.value = ps.playing;
        isBuffering.value = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        if (ps.processingState == ProcessingState.idle) {
          activeTrack.value = null;
          isPlaying.value = false;
        }
      }
    });
  }

  Future<void> playQaloonSurah({
    required int surahNum,
    required String surahName,
    required QaloonReciter reciter,
  }) async {
    _currentQaloonReciter = reciter;
    final url =
        '${reciter.surahServerUrl}${surahNum.toString().padLeft(3, '0')}.mp3';
    await _audioCtrl.state.audioPlayer.stop();
    _audioCtrl.state.isPlaying.value = false;
    await qaloonPlayer.stop();

    activeTrack.value = QuranGlobalTrack(
      surahNumber: surahNum,
      surahName: surahName,
      reciterName: reciter.name,
      riwaya: QuranRiwaya.qaloon,
    );

    await qaloonPlayer.setAudioSource(
      AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(
          id: 'qaloon_audio_$surahNum',
          title: '$surahName (قالون)',
          artist: reciter.name,
        ),
      ),
    );
    await qaloonPlayer.play();
  }

  void notifyHafsSurahStarted({
    required int surahNum,
    required String surahName,
    required String reciterName,
  }) {
    qaloonPlayer.stop();
    activeTrack.value = QuranGlobalTrack(
      surahNumber: surahNum,
      surahName: surahName,
      reciterName: reciterName,
      riwaya: QuranRiwaya.hafs,
    );
    isPlaying.value = true;
  }

  Future<void> togglePlayPause() async {
    final track = activeTrack.value;
    if (track == null) return;
    final player = track.riwaya == QuranRiwaya.qaloon
        ? qaloonPlayer
        : _audioCtrl.state.audioPlayer;

    if (player.playing) {
      if (track.riwaya == QuranRiwaya.hafs) {
        _audioCtrl.state.isPlaying.value = false;
      }
      await player.pause();
    } else {
      if (track.riwaya == QuranRiwaya.hafs) {
        _audioCtrl.state.isPlaying.value = true;
      }
      await player.play();
    }
  }

  Future<void> stepSurah(int delta) async {
    final track = activeTrack.value;
    if (track == null) return;
    final nextNum = (track.surahNumber + delta).clamp(1, 114);
    if (nextNum == track.surahNumber) return;

    final surahs = QuranLibrary.quranCtrl.surahs;
    final nextIdx = nextNum - 1;
    final nextName = (nextIdx >= 0 && nextIdx < surahs.length)
        ? surahs[nextIdx].arabicName
        : 'سورة $nextNum';

    if (track.riwaya == QuranRiwaya.qaloon && _currentQaloonReciter != null) {
      await playQaloonSurah(
        surahNum: nextNum,
        surahName: nextName,
        reciter: _currentQaloonReciter!,
      );
    } else if (track.riwaya == QuranRiwaya.hafs) {
      _audioCtrl.state.selectedSurahIndex.value = nextIdx;
      _audioCtrl.saveLastSurahListen();
      _audioCtrl.state.isPlaying.value = true;
      await _audioCtrl.updateMediaItemAndPlay();
      await _audioCtrl.state.audioPlayer.play();
      final rIdx = _audioCtrl.state.surahReaderIndex.value.clamp(
        0,
        ReadersConstants.surahReaderInfo.length - 1,
      );
      notifyHafsSurahStarted(
        surahNum: nextNum,
        surahName: nextName,
        reciterName: '${ReadersConstants.surahReaderInfo[rIdx]['name']}',
      );
    }
  }

  Future<void> stop() async {
    await qaloonPlayer.stop();
    await _audioCtrl.state.audioPlayer.stop();
    _audioCtrl.state.isPlaying.value = false;
    activeTrack.value = null;
    isPlaying.value = false;
    isBuffering.value = false;
  }

  void dispose() {
    _qaloonSub?.cancel();
    _hafsSub?.cancel();
  }
}
