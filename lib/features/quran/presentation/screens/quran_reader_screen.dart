import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_library/quran_library.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/quran_fonts_service.dart';
import '../../data/quran_pin_service.dart';
import '../widgets/quran_fahres_sheet.dart';
import '../widgets/quran_fonts_sheet.dart';
import '../widgets/quran_tafsir_sheet.dart';
import '../widgets/quran_zoom_control.dart';
import 'quran_audio_screen.dart';

enum _AyahPlayMode { singleStop, repeatAyah, autoNext }

class QuranReaderScreen extends ConsumerStatefulWidget {
  const QuranReaderScreen({
    super.key,
    this.initialPage,
    this.onPageChanged,
  });

  /// 1-based page number (1..604). When null, resumes from last read page
  /// or any pending jumpToSurah/Joz/Hizb/Bookmark page.
  final int? initialPage;
  final void Function(int pageIndex)? onPageChanged;

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {
  late int _targetPage;
  late int _displayPage;

  AyahModel? _activeAyah;
  bool _showAyahPlayer = false;
  _AyahPlayMode _ayahPlayMode = _AyahPlayMode.singleStop;
  bool _ayahFinishedPrompt = false;
  bool _isLoadingAyah = false;
  bool _playerForceOpaque = false;
  int _ayahReaderIndex = 0;
  int _playRequestId = 0;
  int? _handledCompletionForUq;
  final AudioPlayer _ayahPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<int?>? _indexSub;
  List<AyahModel> _playlistAyahs = [];
  bool _isAppendingPlaylist = false;

  AudioCtrl get _audioCtrl => AudioCtrl.instance;
  QuranCtrl get _quranCtrl => QuranLibrary.quranCtrl;

  /// Zoom steps for quran_library's text scale. The library keeps the mushaf
  /// page layout up to 1.3 and switches to a larger flowing text above it;
  /// pinching on the page (built into the library) uses the same value.
  static const List<double> _zoomSteps = [1.0, 1.4, 1.7, 2.0, 2.4, 2.8, 3.2];

  double _pinchBaseScale = 1.0;

  double get _scaleFactor => _quranCtrl.state.scaleFactor.value;

  void _setScaleFactor(double value) {
    _quranCtrl.state.scaleFactor.value = value;
    _quranCtrl.state.baseScaleFactor.value = value;
    _quranCtrl.update(['_pageViewBuild']);
    if (mounted) setState(() {});
  }

  void _zoomIn() {
    final next = _zoomSteps.firstWhere(
      (s) => s > _scaleFactor + 0.01,
      orElse: () => _zoomSteps.last,
    );
    _setScaleFactor(next);
  }

  void _zoomOut() {
    final prev = _zoomSteps.lastWhere(
      (s) => s < _scaleFactor - 0.01,
      orElse: () => _zoomSteps.first,
    );
    _setScaleFactor(prev);
  }

  @override
  void initState() {
    super.initState();
    _ayahReaderIndex = _audioCtrl.state.ayahReaderIndex.value
        .clamp(0, ReadersConstants.ayahReaderInfo.length - 1);

    if (widget.initialPage != null) {
      _targetPage = widget.initialPage!.clamp(1, 604);
    } else if (!_quranCtrl.quranPagesController.hasClients &&
        _quranCtrl.quranPagesController.initialPage > 0) {
      _targetPage =
          (_quranCtrl.quranPagesController.initialPage + 1).clamp(1, 604);
    } else {
      _targetPage = QuranLibrary().currentPageNumber.clamp(1, 604);
    }
    _displayPage = _targetPage;

    if (_targetPage > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jumpToPage(_targetPage);
      });
    }

    _playerSub = _ayahPlayer.playerStateStream.listen((ps) {
      if (!mounted ||
          !_showAyahPlayer ||
          _activeAyah == null ||
          _isLoadingAyah) {
        return;
      }
      if (ps.processingState == ProcessingState.completed) {
        if (_ayahPlayMode == _AyahPlayMode.singleStop) {
          final activeUq = _activeAyah!.ayahUQNumber;
          if (_handledCompletionForUq == activeUq) return;
          _handledCompletionForUq = activeUq;
          _audioCtrl.state.isPlaying.value = false;
          _ayahPlayer.pause();
          _ayahPlayer.seek(Duration.zero);
          setState(() {
            _ayahFinishedPrompt = true;
            _playerForceOpaque = true;
          });
        } else if (_ayahPlayMode == _AyahPlayMode.autoNext) {
          // Reached the very end of the Quran
          _audioCtrl.state.isPlaying.value = false;
          setState(() {
            _ayahPlayMode = _AyahPlayMode.singleStop;
            _ayahFinishedPrompt = false;
            _playerForceOpaque = true;
          });
        }
      }
    });

    _indexSub = _ayahPlayer.currentIndexStream.listen((index) {
      if (!mounted ||
          !_showAyahPlayer ||
          _isLoadingAyah ||
          _ayahPlayMode != _AyahPlayMode.autoNext ||
          index == null ||
          index < 0 ||
          index >= _playlistAyahs.length) {
        return;
      }
      final ayah = _playlistAyahs[index];
      if (_activeAyah?.ayahUQNumber != ayah.ayahUQNumber) {
        _syncUiToAyah(ayah);
      }
      if (index >= _playlistAyahs.length - 5) {
        _appendNextPlaylistBatch();
      }
    });
  }

  bool _showZoom = false;
  Timer? _zoomHideTimer;

  /// Shows the zoom buttons for a few seconds; each zoom tap keeps them open.
  void _keepZoomOpen() {
    _zoomHideTimer?.cancel();
    _zoomHideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showZoom = false);
    });
  }

  void _toggleZoom() {
    setState(() => _showZoom = !_showZoom);
    if (_showZoom) {
      _keepZoomOpen();
    } else {
      _zoomHideTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _zoomHideTimer?.cancel();
    _playerSub?.cancel();
    _indexSub?.cancel();
    _ayahPlayer.dispose();
    if (_showAyahPlayer) {
      _quranCtrl.clearSelection();
    }
    super.dispose();
  }

  void _jumpToPage(int page, {bool animate = false}) {
    final p = page.clamp(1, 604);
    final pc = _quranCtrl.quranPagesController;
    if (pc.hasClients) {
      if (animate) {
        pc.animateToPage(
          p - 1,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      } else {
        pc.jumpToPage(p - 1);
      }
      _quranCtrl.state.currentPageNumber.value = p;
      _quranCtrl.saveLastPage(p);
      if (mounted) setState(() => _displayPage = p);
    }
  }

  String _buildAyahAudioUrl(AyahModel ayah, int readerIndex) {
    final reader = ReadersConstants.ayahReaderInfo[readerIndex];
    final baseUrl = reader['url'] as String;
    final dir = reader['readerD'] as String;
    if (baseUrl == ReadersConstants.ayahs1stSource) {
      return '$baseUrl$dir/${ayah.ayahUQNumber}.mp3';
    }
    final surahNum = ayah.surahNumber ??
        _quranCtrl.getSurahDataByAyahUQ(ayah.ayahUQNumber).surahNumber;
    final surahPad = surahNum.toString().padLeft(3, '0');
    final ayahPad = ayah.ayahNumber.toString().padLeft(3, '0');
    return '$baseUrl$dir/$surahPad$ayahPad.mp3';
  }

  AudioSource _buildAudioSourceForAyah(AyahModel ayah) {
    final url = _buildAyahAudioUrl(ayah, _ayahReaderIndex);
    final readerName =
        '${ReadersConstants.ayahReaderInfo[_ayahReaderIndex]['name']}';
    final targetPage = ayah.page.clamp(1, 604);
    final surahLabel = _surahNameForPage(targetPage);
    return AudioSource.uri(
      Uri.parse(url),
      tag: MediaItem(
        id: 'ayah_${ayah.ayahUQNumber}',
        title: '$surahLabel • آية ${ayah.ayahNumber}',
        artist: readerName,
      ),
    );
  }

  void _syncUiToAyah(AyahModel ayah) {
    final targetPage = ayah.page.clamp(1, 604);
    if (targetPage != _displayPage) {
      _jumpToPage(targetPage, animate: true);
    }
    _quranCtrl.toggleAyahSelection(ayah.ayahUQNumber, forceAddition: true);
    _audioCtrl.state.currentAyahUniqueNumber = ayah.ayahUQNumber;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _activeAyah?.ayahUQNumber != ayah.ayahUQNumber) return;
      _quranCtrl.toggleAyahSelection(ayah.ayahUQNumber, forceAddition: true);
    });
    setState(() {
      _activeAyah = ayah;
      _showAyahPlayer = true;
      _ayahFinishedPrompt = false;
      _playerForceOpaque = false;
    });
  }

  Future<void> _startAutoPlaylistFrom(AyahModel startAyah) async {
    final reqId = ++_playRequestId;
    _isLoadingAyah = true;
    _handledCompletionForUq = null;

    final all = _quranCtrl.state.allAyahs;
    final startIdx =
        all.indexWhere((a) => a.ayahUQNumber == startAyah.ayahUQNumber);
    if (startIdx < 0) {
      _isLoadingAyah = false;
      return;
    }

    final endIdx = math.min(startIdx + 40, all.length);
    final batch = all.sublist(startIdx, endIdx);
    _playlistAyahs = List<AyahModel>.from(batch);

    _syncUiToAyah(startAyah);

    try {
      await _audioCtrl.state.audioPlayer.stop();
      await _ayahPlayer.stop();
      await _ayahPlayer.setLoopMode(LoopMode.off);
      if (!mounted || reqId != _playRequestId) return;
      await _ayahPlayer.setAudioSources(
        batch.map(_buildAudioSourceForAyah).toList(),
        initialIndex: 0,
      );
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      _audioCtrl.state.isPlaying.value = true;
      await _ayahPlayer.play();
    } catch (_) {
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      _audioCtrl.state.isPlaying.value = false;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل الآية، يرجى التحقق من اتصال الإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
    }
  }

  Future<void> _appendNextPlaylistBatch() async {
    if (_isAppendingPlaylist || _playlistAyahs.isEmpty) return;
    _isAppendingPlaylist = true;
    try {
      final last = _playlistAyahs.last;
      final all = _quranCtrl.state.allAyahs;
      final lastIdx =
          all.indexWhere((a) => a.ayahUQNumber == last.ayahUQNumber);
      if (lastIdx >= 0 && lastIdx + 1 < all.length) {
        final nextEnd = math.min(lastIdx + 1 + 40, all.length);
        final nextBatch = all.sublist(lastIdx + 1, nextEnd);
        _playlistAyahs.addAll(nextBatch);
        await _ayahPlayer.addAudioSources(
          nextBatch.map(_buildAudioSourceForAyah).toList(),
        );
      }
    } finally {
      _isAppendingPlaylist = false;
    }
  }

  Future<void> _playAyah(AyahModel ayah) async {
    if (_ayahPlayMode == _AyahPlayMode.autoNext) {
      await _startAutoPlaylistFrom(ayah);
      return;
    }

    final reqId = ++_playRequestId;
    _isLoadingAyah = true;
    _handledCompletionForUq = null;
    _playlistAyahs = [];

    _syncUiToAyah(ayah);

    try {
      await _audioCtrl.state.audioPlayer.stop();
      await _ayahPlayer.stop();
      await _ayahPlayer.setLoopMode(
        _ayahPlayMode == _AyahPlayMode.repeatAyah
            ? LoopMode.one
            : LoopMode.off,
      );
      if (!mounted || reqId != _playRequestId) return;
      await _ayahPlayer.setAudioSource(_buildAudioSourceForAyah(ayah));
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      _audioCtrl.state.isPlaying.value = true;
      await _ayahPlayer.play();
    } catch (_) {
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      _audioCtrl.state.isPlaying.value = false;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل الآية، يرجى التحقق من اتصال الإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
    }
  }

  Future<void> _playNextAyah() async {
    final current = _activeAyah;
    if (current == null) return;
    if (_ayahPlayMode == _AyahPlayMode.autoNext &&
        _ayahPlayer.hasNext &&
        _playlistAyahs.isNotEmpty) {
      await _ayahPlayer.seekToNext();
      return;
    }
    final all = _quranCtrl.state.allAyahs;
    final idx = all.indexWhere((a) => a.ayahUQNumber == current.ayahUQNumber);
    if (idx < 0 || idx + 1 >= all.length) {
      _audioCtrl.state.isPlaying.value = false;
      setState(() {
        _ayahPlayMode = _AyahPlayMode.singleStop;
        _ayahFinishedPrompt = false;
      });
      return;
    }
    await _playAyah(all[idx + 1]);
  }

  Future<void> _playPreviousAyah() async {
    final current = _activeAyah;
    if (current == null) return;
    if (_ayahPlayMode == _AyahPlayMode.autoNext &&
        _ayahPlayer.hasPrevious &&
        _playlistAyahs.isNotEmpty) {
      await _ayahPlayer.seekToPrevious();
      return;
    }
    final all = _quranCtrl.state.allAyahs;
    final idx = all.indexWhere((a) => a.ayahUQNumber == current.ayahUQNumber);
    if (idx <= 0) return;
    await _playAyah(all[idx - 1]);
  }

  Future<void> _closeAyahPlayer() async {
    _playlistAyahs = [];
    await _ayahPlayer.setLoopMode(LoopMode.off);
    await _ayahPlayer.stop();
    _audioCtrl.state.isPlaying.value = false;
    _quranCtrl.clearSelection();
    if (mounted) {
      setState(() {
        _showAyahPlayer = false;
        _activeAyah = null;
        _ayahFinishedPrompt = false;
        _ayahPlayMode = _AyahPlayMode.singleStop;
      });
    }
  }

  Future<void> _showAyahReaderPicker() async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final readers = ReadersConstants.ayahReaderInfo;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.88,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'اختيار قارئ الآيات',
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${readers.length} قارئاً',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                itemCount: readers.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs + 2),
                itemBuilder: (_, i) {
                  final name = '${readers[i]['name']}';
                  final isSelected = i == _ayahReaderIndex;
                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () async {
                        Navigator.pop(ctx);
                        setState(() => _ayahReaderIndex = i);
                        _audioCtrl.state.ayahReaderIndex.value = i;
                        _audioCtrl.state.box.write('ayahReaderIndex', i);
                        if (_activeAyah != null) {
                          await _playAyah(_activeAyah!);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accent.withValues(alpha: isDark ? 0.18 : 0.10)
                              : theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : theme.colorScheme.outline
                                    .withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            Icon(
                              Icons.record_voice_over_rounded,
                              color: accent,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                name,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle_rounded,
                                  color: accent, size: 22),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _surahNameForPage(int pageNumber) {
    final ctrl = _quranCtrl;
    if (ctrl.surahs.isEmpty || ctrl.surahsStart.isEmpty) return 'القرآن الكريم';
    var matchIndex = 0;
    for (var i = 0; i < ctrl.surahsStart.length; i++) {
      if (ctrl.surahsStart[i] + 1 <= pageNumber) {
        matchIndex = i;
      } else {
        break;
      }
    }
    if (matchIndex < ctrl.surahs.length) {
      final name = ctrl.surahs[matchIndex].arabicName;
      return name.startsWith('سورة') || name.startsWith('سُورَة')
          ? name
          : 'سورة $name';
    }
    return 'القرآن الكريم';
  }

  Future<void> _openFahres() async {
    final chosenPage = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => QuranFahresSheet(currentPage: _displayPage),
    );
    if (chosenPage != null && mounted) {
      _jumpToPage(chosenPage);
    }
  }

  Future<void> _togglePinCurrentPage() async {
    HapticFeedback.lightImpact();
    final pinned = await QuranPinService.togglePin(ref, _displayPage);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            pinned
                ? 'تم تثبيت الفاصل عند صفحة $_displayPage'
                : 'تم إزالة الفاصل من صفحة $_displayPage',
            textDirection: TextDirection.rtl,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _openFontsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const QuranFontsSheet(),
    );
  }

  void _openSearch(bool isDark) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Theme(
          data: ThemeData(
            useMaterial3: false,
            brightness: isDark ? Brightness.dark : Brightness.light,
          ),
          child: QuranLibrarySearchScreen(isDark: isDark),
        ),
      ),
    );
  }

  void _openAudio() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const QuranAudioScreen()),
    );
  }

  void _showAyahActionsSheet(AyahModel ayah, bool isDark) {
    final surahData = _quranCtrl.getSurahDataByAyahUQ(ayah.ayahUQNumber);
    final selectedUiFont = ref.read(quranUiFontProvider);
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    const bookmarkColors = [
      (color: Color(0xFFD4A853), code: 0xFFD4A853),
      (color: Color(0xFF1A5C57), code: 0xFF1A5C57),
      (color: Color(0xFFB83B3B), code: 0xFFB83B3B),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            18 + MediaQuery.of(sheetCtx).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Column(
                  children: [
                    Text(
                      '﴿ ${ayah.text} ﴾',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: selectedUiFont,
                        color: textPrimary,
                        fontSize: 17,
                        height: 1.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${surahData.arabicName} • آية ${ayah.ayahNumber} • صفحة ${ayah.page}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _AyahActionTile(
                      icon: Icons.menu_book_rounded,
                      label: 'التفسير',
                      color: primary,
                      accent: accent,
                      surface: surface,
                      textColor: textPrimary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        QuranTafsirSheet.show(
                          context,
                          ayah: ayah,
                          isDark: isDark,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AyahActionTile(
                      icon: Icons.play_circle_filled_rounded,
                      label: 'استماع',
                      color: primary,
                      accent: accent,
                      surface: surface,
                      textColor: textPrimary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _playAyah(ayah);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AyahActionTile(
                      icon: Icons.copy_rounded,
                      label: 'نسخ',
                      color: primary,
                      accent: accent,
                      surface: surface,
                      textColor: textPrimary,
                      onTap: () async {
                        Navigator.of(sheetCtx).pop();
                        await Clipboard.setData(
                          ClipboardData(
                            text:
                                '﴿ ${ayah.text} ﴾\n[${surahData.arabicName}: ${ayah.ayahNumber}]',
                          ),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم نسخ الآية'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bookmark_add_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'حفظ علامة الآية',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    for (final entry in bookmarkColors) ...[
                      GestureDetector(
                        onTap: () {
                          BookmarksCtrl.instance.saveBookmark(
                            surahName: surahData.arabicName,
                            ayahNumber: ayah.ayahNumber,
                            ayahId: ayah.ayahUQNumber,
                            page: ayah.page,
                            colorCode: entry.code,
                          );
                          Navigator.of(sheetCtx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم حفظ العلامة المرجعية'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: entry.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedUiFont = ref.watch(quranUiFontProvider);
    final pinnedPage = ref.watch(quranPinnedPageProvider);
    final isCurrentPagePinned = pinnedPage == _displayPage;

    final bgColor =
        isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surfaceColor =
        isDark ? AppColors.modernSurface : AppColors.classicBackground;
    final textColor =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final primary = isDark ? AppColors.modernPrimary : AppColors.classicPrimary;

    const appBarFg = Colors.white;
    final surahTitle = _surahNameForPage(_displayPage);

    final customAppBar = AppBar(
      backgroundColor: surfaceColor,
      foregroundColor: appBarFg,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      title: InkWell(
        onTap: _openFahres,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      surahTitle,
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: selectedUiFont,
                        color: appBarFg,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: accent, size: 18),
                ],
              ),
              // Shortcut back to the pinned page, shown when you are elsewhere
              if (pinnedPage != null && pinnedPage != _displayPage)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: InkWell(
                    onTap: () => _jumpToPage(pinnedPage, animate: true),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: accent.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        textDirection: TextDirection.rtl,
                        children: [
                          Icon(Icons.bookmark_rounded,
                              size: 13, color: accent),
                          const SizedBox(width: 4),
                          Text(
                            'الانتقال إلى العلامة',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'حجم الخط',
          onPressed: _toggleZoom,
          icon: Icon(
            _showZoom ? Icons.zoom_in_map_rounded : Icons.zoom_in_rounded,
            color: _showZoom ? accent : null,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: isCurrentPagePinned ? 'إزالة الفاصل' : 'تثبيت فاصل القراءة',
          onPressed: _togglePinCurrentPage,
          icon: Icon(
            isCurrentPagePinned
                ? Icons.bookmark_rounded
                : Icons.bookmark_add_outlined,
            color: isCurrentPagePinned ? accent : appBarFg,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'استماع',
          onPressed: _openAudio,
          icon: const Icon(Icons.headphones_rounded),
        ),
        // Less used actions live in this menu so the bar fits on small phones
        PopupMenuButton<String>(
          tooltip: 'المزيد',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            switch (value) {
              case 'fahres':
                _openFahres();
              case 'fonts':
                _openFontsSheet();
              case 'search':
                _openSearch(isDark);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'fahres',
              child: ListTile(
                leading: Icon(Icons.format_list_bulleted_rounded),
                title: Text('الفهرس', textDirection: TextDirection.rtl),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'fonts',
              child: ListTile(
                leading: Icon(Icons.text_fields_rounded),
                title: Text('الخطوط', textDirection: TextDirection.rtl),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'search',
              child: ListTile(
                leading: Icon(Icons.search_rounded),
                title: Text('بحث', textDirection: TextDirection.rtl),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(
          height: 1.5,
          color: accent.withValues(alpha: 0.35),
        ),
      ),
    );

    return Theme(
      data: ThemeData(
        useMaterial3: false,
        brightness: isDark ? Brightness.dark : Brightness.light,
        primaryColor: primary,
        scaffoldBackgroundColor: bgColor,
        fontFamily: AppTypography.uiFontClassic,
      ),
      child: Stack(
        children: [
          // Two-finger pinch to zoom. quran_library also has its own pinch;
          // both write the same scale value, this one just doesn't depend on
          // winning the gesture arena against page swipes.
          QuranPinchListener(
            onPinchStart: () => _pinchBaseScale = _scaleFactor,
            onPinchUpdate: (ratio) {
              final v = (_pinchBaseScale * ratio)
                  .clamp(_zoomSteps.first, _zoomSteps.last)
                  .toDouble();
              _quranCtrl.state.scaleFactor.value = v;
              _quranCtrl.update(['_pageViewBuild']);
            },
            onPinchEnd: () {
              _quranCtrl.state.baseScaleFactor.value = _scaleFactor;
              if (mounted) setState(() {});
            },
            child: QuranLibraryScreen(
            parentContext: context,
            appBar: customAppBar,
            useDefaultAppBar: false,
            isDark: isDark,
            backgroundColor: bgColor,
            textColor: textColor,
            ayahIconColor: primary,
            bookmarksColor: accent,
            ayahSelectedBackgroundColor:
                accent.withValues(alpha: isDark ? 0.30 : 0.24),
            ayahSelectedFontColor: textColor,
            basmalaStyle: BasmalaStyle(
              basmalaColor: isDark ? accent : AppColors.classicPrimary,
            ),
            surahNameStyle: SurahNameStyle(
              surahNameColor: isDark ? accent : AppColors.classicPrimary,
            ),
            onAyahLongPress: (details, ayah) =>
                _showAyahActionsSheet(ayah, isDark),
            isShowAudioSlider: false,
            showAyahBookmarkedIcon: true,
            juzName: 'الجزء',
            sajdaName: 'سجدة',
            languageCode: 'en',
            onPageChanged: (pageIndex) {
              final nextPage = (pageIndex + 1).clamp(1, 604);
              if (mounted && nextPage != _displayPage) {
                setState(() => _displayPage = nextPage);
              }
              widget.onPageChanged?.call(pageIndex);
            },
          ),
          ),

          // Islamic geometric Mushaf page border
          Positioned(
            top: MediaQuery.of(context).padding.top + kToolbarHeight + 4,
            left: 4,
            right: 4,
            bottom: MediaQuery.of(context).padding.bottom + 4,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _IslamicMushafBorderPainter(
                  goldColor: const Color(0xFFCDAD80)
                      .withValues(alpha: isDark ? 0.68 : 0.90),
                  slateColor: isDark
                      ? accent.withValues(alpha: 0.45)
                      : const Color(0xFF404C6E).withValues(alpha: 0.72),
                  creamColor: isDark
                      ? const Color(0xFF1A1B1F).withValues(alpha: 0.75)
                      : const Color(0xFFFFF9F2).withValues(alpha: 0.92),
                ),
              ),
            ),
          ),

          // Pinned Bookmark Ribbon Line when viewing the pinned page
          if (isCurrentPagePinned)
            Positioned(
              top: MediaQuery.of(context).padding.top + kToolbarHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Column(
                  children: [
                    Container(
                      height: 2.5,
                      color: accent.withValues(alpha: 0.75),
                    ),
                    Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: _PinnedRibbonBadge(color: accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Zoom buttons, opened from the app bar, auto-hide
          if (_showZoom)
            Positioned(
              top: MediaQuery.of(context).padding.top + kToolbarHeight + 10,
              left: 0,
              right: 0,
              child: Center(
                child: QuranZoomControl(
                  accent: accent,
                  surfaceColor: surfaceColor,
                  canZoomIn: _scaleFactor < _zoomSteps.last - 0.01,
                  canZoomOut: _scaleFactor > _zoomSteps.first + 0.01,
                  onZoomIn: () {
                    _keepZoomOpen();
                    _zoomIn();
                  },
                  onZoomOut: () {
                    _keepZoomOpen();
                    _zoomOut();
                  },
                ),
              ),
            ),

          // Floating Modern Ayah Player Bar (when an ayah is selected for audio)
          if (_showAyahPlayer && _activeAyah != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: MediaQuery.of(context).padding.bottom + 12,
              child: _AyahPlayerBar(
                ayah: _activeAyah!,
                surahName: _surahNameForPage(_activeAyah!.page),
                readerName:
                    '${ReadersConstants.ayahReaderInfo[_ayahReaderIndex]['name']}',
                playMode: _ayahPlayMode,
                showFinishedChoices: _ayahFinishedPrompt,
                forceOpaque: _playerForceOpaque,
                audioPlayer: _ayahPlayer,
                isDark: isDark,
                accent: accent,
                surfaceColor: surfaceColor,
                onInteract: () {
                  if (!_playerForceOpaque) {
                    setState(() => _playerForceOpaque = true);
                  }
                },
                onPickReader: _showAyahReaderPicker,
                onPrevious: _playPreviousAyah,
                onNext: _playNextAyah,
                onChooseRepeat: () async {
                  setState(() {
                    _ayahPlayMode = _AyahPlayMode.repeatAyah;
                    _ayahFinishedPrompt = false;
                    _playerForceOpaque = false;
                  });
                  await _ayahPlayer.setLoopMode(LoopMode.one);
                  _audioCtrl.state.isPlaying.value = true;
                  await _ayahPlayer.seek(Duration.zero);
                  await _ayahPlayer.play();
                },
                onChooseAutoNext: () {
                  final current = _activeAyah;
                  if (current == null) return;
                  final all = _quranCtrl.state.allAyahs;
                  final idx = all.indexWhere(
                      (a) => a.ayahUQNumber == current.ayahUQNumber);
                  if (idx < 0 || idx + 1 >= all.length) return;
                  setState(() {
                    _ayahPlayMode = _AyahPlayMode.autoNext;
                    _ayahFinishedPrompt = false;
                    _playerForceOpaque = false;
                  });
                  _startAutoPlaylistFrom(all[idx + 1]);
                },
                onClearMode: () async {
                  _playlistAyahs = [];
                  await _ayahPlayer.setLoopMode(LoopMode.off);
                  if (mounted) {
                    setState(() => _ayahPlayMode = _AyahPlayMode.singleStop);
                  }
                },
                onClose: _closeAyahPlayer,
              ),
            ),
        ],
      ),
    );
  }
}

class _AyahPlayerBar extends StatelessWidget {
  const _AyahPlayerBar({
    required this.ayah,
    required this.surahName,
    required this.readerName,
    required this.playMode,
    required this.showFinishedChoices,
    required this.forceOpaque,
    required this.audioPlayer,
    required this.isDark,
    required this.accent,
    required this.surfaceColor,
    required this.onInteract,
    required this.onPickReader,
    required this.onPrevious,
    required this.onNext,
    required this.onChooseRepeat,
    required this.onChooseAutoNext,
    required this.onClearMode,
    required this.onClose,
  });

  final AyahModel ayah;
  final String surahName;
  final String readerName;
  final _AyahPlayMode playMode;
  final bool showFinishedChoices;
  final bool forceOpaque;
  final AudioPlayer audioPlayer;
  final bool isDark;
  final Color accent;
  final Color surfaceColor;
  final VoidCallback onInteract;
  final VoidCallback onPickReader;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onChooseRepeat;
  final VoidCallback onChooseAutoNext;
  final VoidCallback onClearMode;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlayerState>(
      stream: audioPlayer.playerStateStream,
      builder: (_, snap) {
        final playing = snap.data?.playing ?? false;
        final proc = snap.data?.processingState;
        final isReading = playing && proc != ProcessingState.completed;
        final opacity = (isReading && !forceOpaque && !showFinishedChoices)
            ? 0.28
            : 1.0;

        return Listener(
          onPointerDown: (_) => onInteract(),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: opacity,
            child: Material(
              color: Colors.transparent,
              child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              textDirection: TextDirection.rtl,
              children: [
                InkWell(
                  onTap: onPickReader,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.rtl,
                      children: [
                        Icon(Icons.record_voice_over_rounded,
                            size: 14, color: accent),
                        const SizedBox(width: 5),
                        Text(
                          readerName,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded,
                            size: 16, color: accent),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$surahName • آية ${ayah.ayahNumber}',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'إغلاق',
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white70, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Builder(
              builder: (_) {
                final buffering = proc == ProcessingState.loading ||
                    proc == ProcessingState.buffering;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: 'الآية السابقة',
                      onPressed: onPrevious,
                      icon: const Icon(Icons.skip_previous_rounded,
                          color: Colors.white, size: 26),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (playing) {
                          audioPlayer.pause();
                        } else {
                          audioPlayer.play();
                        }
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                        child: buffering
                            ? const Padding(
                                padding: EdgeInsets.all(11),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF0F3D3A),
                                ),
                              )
                            : Icon(
                                playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: const Color(0xFF0F3D3A),
                                size: 28,
                              ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'الآية التالية',
                      onPressed: onNext,
                      icon: const Icon(Icons.skip_next_rounded,
                          color: Colors.white, size: 26),
                    ),
                    IconButton(
                      tooltip: 'تغيير القارئ',
                      onPressed: onPickReader,
                      icon: Icon(Icons.person_search_rounded,
                          color: accent, size: 22),
                    ),
                  ],
                );
              },
            ),
            if (showFinishedChoices) ...[
              const SizedBox(height: 8),
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onChooseRepeat,
                      icon: Icon(Icons.repeat_one_rounded,
                          color: accent, size: 18),
                      label: const Text(
                        'تكرار الآية',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: accent.withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onChooseAutoNext,
                      icon: const Icon(Icons.playlist_play_rounded, size: 19),
                      label: const Text(
                        'تلقائي آية بآية',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: const Color(0xFF0F3D3A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (playMode != _AyahPlayMode.singleStop) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: onClearMode,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.rtl,
                    children: [
                      Icon(
                        playMode == _AyahPlayMode.repeatAyah
                            ? Icons.repeat_one_rounded
                            : Icons.playlist_play_rounded,
                        size: 14,
                        color: accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        playMode == _AyahPlayMode.repeatAyah
                            ? 'تكرار الآية مفعّل • إيقاف'
                            : 'الانتقال التلقائي مفعّل • إيقاف',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
          ),
        );
      },
    );
  }
}

class _PinnedRibbonBadge extends StatelessWidget {
  const _PinnedRibbonBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RibbonPainter(color: color),
      child: const SizedBox(
        width: 28,
        height: 42,
        child: Padding(
          padding: EdgeInsets.only(top: 6),
          child: Align(
            alignment: Alignment.topCenter,
            child: Icon(
              Icons.star_rounded,
              size: 14,
              color: Color(0xFF0F3D3A),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 10)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 4, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AyahActionTile extends StatelessWidget {
  const _AyahActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.accent,
    required this.surface,
    required this.textColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color accent;
  final Color surface;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mushaf page border inspired by `quran_library`'s Surah beginning banner
/// (`surahSvgBanner.svg`): antique gold `#CDAD80`, deep slate `#404C6E`,
/// warm cream `#FFF9F2` highlights, beveled center cartouches, and scalloped
/// corner medallions.
class _IslamicMushafBorderPainter extends CustomPainter {
  const _IslamicMushafBorderPainter({
    required this.goldColor,
    required this.slateColor,
    required this.creamColor,
  });

  final Color goldColor;
  final Color slateColor;
  final Color creamColor;

  @override
  void paint(Canvas canvas, Size size) {
    final goldStroke = Paint()
      ..color = goldColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final slateStroke = Paint()
      ..color = slateColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final goldThinStroke = Paint()
      ..color = goldColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final goldFill = Paint()
      ..color = goldColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    final creamFill = Paint()
      ..color = creamColor
      ..style = PaintingStyle.fill;

    final slateFill = Paint()
      ..color = slateColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    // Outer beveled-corner frame (mirroring the Surah banner geometry)
    final outerPath = _beveledRectPath(
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      bevel: 14,
    );
    final midPath = _beveledRectPath(
      Rect.fromLTWH(5.5, 5.5, size.width - 11, size.height - 11),
      bevel: 11.5,
    );
    final innerPath = _beveledRectPath(
      Rect.fromLTWH(9, 9, size.width - 18, size.height - 18),
      bevel: 9,
    );

    canvas.drawPath(outerPath, slateStroke);
    canvas.drawPath(midPath, goldStroke);
    canvas.drawPath(innerPath, goldThinStroke);

    // 4 scalloped corner medallions matching the Surah banner side medallions
    final corners = [
      (center: const Offset(11, 11), startAngle: 0.0),
      (center: Offset(size.width - 11, 11), startAngle: math.pi / 2),
      (center: Offset(size.width - 11, size.height - 11), startAngle: math.pi),
      (center: Offset(11, size.height - 11), startAngle: -math.pi / 2),
    ];
    for (final corner in corners) {
      _drawScallopedCorner(
        canvas,
        corner.center,
        11.0,
        goldStroke,
        slateStroke,
        creamFill,
        goldFill,
      );
    }

    // Top & Bottom beveled Surah-banner style center cartouches
    _drawCenterCartouche(
      canvas,
      Offset(size.width / 2, 5.5),
      width: 96,
      height: 10,
      creamFill: creamFill,
      slateFill: slateFill,
      goldStroke: goldStroke,
      slateStroke: slateStroke,
    );
    _drawCenterCartouche(
      canvas,
      Offset(size.width / 2, size.height - 5.5),
      width: 96,
      height: 10,
      creamFill: creamFill,
      slateFill: slateFill,
      goldStroke: goldStroke,
      slateStroke: slateStroke,
    );
  }

  Path _beveledRectPath(Rect rect, {required double bevel}) {
    return Path()
      ..moveTo(rect.left + bevel, rect.top)
      ..lineTo(rect.right - bevel, rect.top)
      ..lineTo(rect.right, rect.top + bevel)
      ..lineTo(rect.right, rect.bottom - bevel)
      ..lineTo(rect.right - bevel, rect.bottom)
      ..lineTo(rect.left + bevel, rect.bottom)
      ..lineTo(rect.left, rect.bottom - bevel)
      ..lineTo(rect.left, rect.top + bevel)
      ..close();
  }

  void _drawScallopedCorner(
    Canvas canvas,
    Offset center,
    double radius,
    Paint goldStroke,
    Paint slateStroke,
    Paint creamFill,
    Paint goldFill,
  ) {
    final path = Path();
    const petals = 8;
    for (var i = 0; i < petals * 2; i++) {
      final r = i.isEven ? radius : radius * 0.62;
      final angle = i * math.pi / petals;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, creamFill);
    canvas.drawPath(path, goldFill);
    canvas.drawPath(path, slateStroke);
    canvas.drawCircle(center, radius * 0.34, creamFill);
    canvas.drawCircle(center, radius * 0.34, goldStroke);
  }

  void _drawCenterCartouche(
    Canvas canvas,
    Offset center, {
    required double width,
    required double height,
    required Paint creamFill,
    required Paint slateFill,
    required Paint goldStroke,
    required Paint slateStroke,
  }) {
    final halfW = width / 2;
    final halfH = height / 2;
    final tip = halfH * 1.1;

    final cartouche = Path()
      ..moveTo(center.dx - halfW, center.dy)
      ..lineTo(center.dx - halfW + tip, center.dy - halfH)
      ..lineTo(center.dx + halfW - tip, center.dy - halfH)
      ..lineTo(center.dx + halfW, center.dy)
      ..lineTo(center.dx + halfW - tip, center.dy + halfH)
      ..lineTo(center.dx - halfW + tip, center.dy + halfH)
      ..close();

    canvas.drawPath(cartouche, creamFill);
    canvas.drawPath(cartouche, slateFill);
    canvas.drawPath(cartouche, goldStroke);

    // Small gold finial diamonds on left and right tips
    for (final dx in [-halfW - 6, halfW + 6]) {
      final diamond = Path()
        ..moveTo(center.dx + dx, center.dy - 3.2)
        ..lineTo(center.dx + dx + 4.2, center.dy)
        ..lineTo(center.dx + dx, center.dy + 3.2)
        ..lineTo(center.dx + dx - 4.2, center.dy)
        ..close();
      canvas.drawPath(diamond, creamFill);
      canvas.drawPath(diamond, slateStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _IslamicMushafBorderPainter oldDelegate) =>
      oldDelegate.goldColor != goldColor ||
      oldDelegate.slateColor != slateColor ||
      oldDelegate.creamColor != creamColor;
}
