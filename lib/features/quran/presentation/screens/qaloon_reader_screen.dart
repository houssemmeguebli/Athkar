import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_library/quran_library.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/quran_fonts_service.dart';
import '../../data/quran_riwaya_service.dart';
import '../widgets/quran_fahres_sheet.dart';
import '../widgets/quran_fonts_sheet.dart';
import '../widgets/quran_tafsir_sheet.dart';
import '../widgets/quran_zoom_control.dart';

enum _QaloonAyahPlayMode { singleStop, repeatAyah, autoNext }

class QaloonReaderScreen extends ConsumerStatefulWidget {
  const QaloonReaderScreen({
    super.key,
    this.initialPage,
  });

  final int? initialPage;

  @override
  ConsumerState<QaloonReaderScreen> createState() => _QaloonReaderScreenState();
}

class _QaloonReaderScreenState extends ConsumerState<QaloonReaderScreen> {
  final _service = QaloonMushafService.instance;
  final QuranCtrl _quranCtrl = QuranLibrary.quranCtrl;
  final AudioPlayer _surahPlayer = AudioPlayer();
  final AudioPlayer _ayahPlayer = AudioPlayer();

  late PageController _pageController;
  int _displayPage = 1;
  bool _loading = true;
  double _downloadProgress = 0;
  String? _error;

  int? _selectedAyahId;
  List<QaloonReciter> _reciters = QaloonMushafService.defaultReciters;
  int _selectedReciterIndex = 0;
  int? _playingSurahNumber;
  bool _showAudioBar = false;
  bool _audioBarForceOpaque = false;

  QaloonAyah? _activeAyah;
  bool _showAyahPlayer = false;
  _QaloonAyahPlayMode _ayahPlayMode = _QaloonAyahPlayMode.singleStop;
  bool _ayahFinishedPrompt = false;
  bool _isLoadingAyah = false;
  bool _ayahForceOpaque = false;
  int _playRequestId = 0;
  int? _loadedSurahForAyah;
  int? _loadedReciterForAyah;
  List<QaloonAyahTiming> _activeTimings = const [];
  QaloonAyahTiming? _activeTiming;
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _posSub;

  static const _kTextScaleKey = 'qaloon_text_scale';
  static const double _minTextScale = 0.8;
  static const double _maxTextScale = 2.2;
  static const double _textScaleStep = 0.15;
  double _textScale = 1.0;
  double _pinchBaseScale = 1.0;
  bool _pinching = false;

  Future<void> _loadTextScale() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_kTextScaleKey);
    if (saved != null && mounted) {
      setState(() =>
          _textScale = saved.clamp(_minTextScale, _maxTextScale).toDouble());
    }
  }

  Future<void> _saveTextScale() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kTextScaleKey, _textScale);
  }

  void _setTextScale(double value, {bool save = true}) {
    final v = value.clamp(_minTextScale, _maxTextScale).toDouble();
    if (v == _textScale) return;
    setState(() => _textScale = v);
    if (save) _saveTextScale();
  }

  @override
  void initState() {
    super.initState();
    _displayPage = (widget.initialPage ?? 1).clamp(1, 604);
    _pageController = PageController(initialPage: _displayPage - 1);
    _initData();
    _loadTextScale();

    _playerSub = _ayahPlayer.playerStateStream.listen((ps) {
      if (!mounted ||
          !_showAyahPlayer ||
          _activeAyah == null ||
          _isLoadingAyah) {
        return;
      }
      if (ps.processingState == ProcessingState.completed) {
        if (_ayahPlayMode == _QaloonAyahPlayMode.singleStop) {
          _ayahPlayer.pause();
          if (_activeTiming != null) {
            _ayahPlayer.seek(Duration(milliseconds: _activeTiming!.startMs));
          }
          setState(() {
            _ayahFinishedPrompt = true;
            _ayahForceOpaque = true;
          });
        } else if (_ayahPlayMode == _QaloonAyahPlayMode.repeatAyah) {
          if (_activeTiming != null) {
            _ayahPlayer.seek(Duration(milliseconds: _activeTiming!.startMs));
            _ayahPlayer.play();
          }
        } else if (_ayahPlayMode == _QaloonAyahPlayMode.autoNext) {
          final nextSurah = _activeAyah!.surah + 1;
          if (nextSurah <= 114) {
            final nextFirst = _service.allAyahs.cast<QaloonAyah?>().firstWhere(
                  (a) => a?.surah == nextSurah && a?.ayah == 1,
                  orElse: () => null,
                );
            if (nextFirst != null) {
              _startAutoPlaylistFrom(nextFirst);
              return;
            }
          }
          setState(() {
            _ayahPlayMode = _QaloonAyahPlayMode.singleStop;
            _ayahFinishedPrompt = false;
            _ayahForceOpaque = true;
          });
        }
      }
    });

    _posSub = _ayahPlayer.positionStream.listen((pos) {
      if (!mounted ||
          !_showAyahPlayer ||
          _isLoadingAyah ||
          _activeAyah == null ||
          _activeTimings.isEmpty ||
          _ayahFinishedPrompt) {
        return;
      }
      final ms = pos.inMilliseconds;
      final currentTiming = _activeTiming;

      if (_ayahPlayMode == _QaloonAyahPlayMode.singleStop) {
        if (currentTiming != null && ms >= currentTiming.endMs) {
          _ayahPlayer.pause();
          _ayahPlayer.seek(Duration(milliseconds: currentTiming.startMs));
          setState(() {
            _ayahFinishedPrompt = true;
            _ayahForceOpaque = true;
          });
        }
      } else if (_ayahPlayMode == _QaloonAyahPlayMode.repeatAyah) {
        if (currentTiming != null && ms >= currentTiming.endMs) {
          _ayahPlayer.seek(Duration(milliseconds: currentTiming.startMs));
        }
      } else if (_ayahPlayMode == _QaloonAyahPlayMode.autoNext) {
        QaloonAyahTiming? matching;
        for (final t in _activeTimings) {
          if (ms >= t.startMs && ms < t.endMs) {
            matching = t;
            break;
          }
        }
        if (matching != null && matching.ayah > _activeAyah!.ayah) {
          final nextAyah = _service.allAyahs.cast<QaloonAyah?>().firstWhere(
                (a) =>
                    a?.surah == _activeAyah!.surah && a?.ayah == matching!.ayah,
                orElse: () => null,
              );
          if (nextAyah != null) {
            _activeTiming = matching;
            _syncUiToAyah(nextAyah);
          }
        }
      }
    });
  }

  Future<void> _initData() async {
    setState(() {
      _loading = true;
      _error = null;
      _downloadProgress = 0;
    });
    try {
      await _service.ensureLoaded(
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      if (widget.initialPage == null) {
        final last = await _service.getLastPage();
        if (mounted) {
          _displayPage = last;
          _pageController.dispose();
          _pageController = PageController(initialPage: _displayPage - 1);
        }
      } else {
        await _service.saveLastPage(_displayPage);
      }
      _loadReciters();
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذر تحميل مصحف قالون. تأكد من اتصالك بالإنترنت ثم أعد المحاولة.';
        });
      }
    }
  }

  Future<void> _loadReciters() async {
    final list = await _service.fetchQaloonReciters();
    if (mounted && list.isNotEmpty) {
      setState(() => _reciters = list);
    }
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
    _posSub?.cancel();
    _pageController.dispose();
    _surahPlayer.dispose();
    _ayahPlayer.dispose();
    super.dispose();
  }

  void _syncUiToAyah(QaloonAyah ayah) {
    final targetPage = ayah.page.clamp(1, 604);
    if (targetPage != _displayPage) {
      _jumpToPage(targetPage);
    }
    setState(() {
      _selectedAyahId = ayah.id;
      _activeAyah = ayah;
      _showAyahPlayer = true;
      _ayahFinishedPrompt = false;
      _ayahForceOpaque = false;
      _showAudioBar = false;
    });
  }

  Future<({QaloonReciter reciter, List<QaloonAyahTiming> timings})?>
      _resolveQaloonTimings(int surah) async {
    if (_reciters.every((r) => r.moshafId == null)) {
      await _loadReciters();
    }
    final preferred = _reciters[_selectedReciterIndex];
    if (preferred.moshafId != null) {
      final t = await _service.fetchSurahTimings(surah, preferred.moshafId!);
      if (t.isNotEmpty) return (reciter: preferred, timings: t);
    }
    for (var i = 0; i < _reciters.length; i++) {
      final r = _reciters[i];
      if (r.moshafId == null) continue;
      final t = await _service.fetchSurahTimings(surah, r.moshafId!);
      if (t.isNotEmpty) {
        if (mounted) setState(() => _selectedReciterIndex = i);
        return (reciter: r, timings: t);
      }
    }
    return null;
  }

  Future<void> _startAutoPlaylistFrom(QaloonAyah startAyah) async {
    await _playAyahInternal(startAyah);
  }

  Future<void> _playAyah(QaloonAyah ayah) async {
    await _playAyahInternal(ayah);
  }

  Future<void> _playAyahInternal(QaloonAyah ayah) async {
    final reqId = ++_playRequestId;
    _isLoadingAyah = true;
    _syncUiToAyah(ayah);

    final resolved = await _resolveQaloonTimings(ayah.surah);
    if (!mounted || reqId != _playRequestId) return;

    final timing = resolved?.timings.cast<QaloonAyahTiming?>().firstWhere(
          (t) => t?.ayah == ayah.ayah,
          orElse: () => null,
        );

    if (resolved == null || timing == null) {
      _isLoadingAyah = false;
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'توقيت الآية غير متوفر لهذه السورة، جاري تشغيل السورة برواية قالون',
                textDirection: TextDirection.rtl,
              ),
            ),
          );
      }
      await _playSurah(ayah.surah);
      return;
    }

    _activeTimings = resolved.timings;
    _activeTiming = timing;

    try {
      await _surahPlayer.stop();
      await _ayahPlayer.setLoopMode(LoopMode.off);

      final needsLoad = _loadedSurahForAyah != ayah.surah ||
          _loadedReciterForAyah != _selectedReciterIndex ||
          _ayahPlayer.audioSource == null;

      if (needsLoad) {
        final padded = ayah.surah.toString().padLeft(3, '0');
        final surahUrl = '${resolved.reciter.surahServerUrl}$padded.mp3';
        await _ayahPlayer.stop();
        if (!mounted || reqId != _playRequestId) return;
        await _ayahPlayer.setAudioSource(
          AudioSource.uri(
            Uri.parse(surahUrl),
            tag: MediaItem(
              id: 'qaloon_surah_${ayah.surah}',
              title: '${_surahName(ayah.surah)} (قالون)',
              artist: resolved.reciter.name,
            ),
          ),
        );
        _loadedSurahForAyah = ayah.surah;
        _loadedReciterForAyah = _selectedReciterIndex;
      }

      if (!mounted || reqId != _playRequestId) return;
      await _ayahPlayer.seek(Duration(milliseconds: timing.startMs));
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      await _ayahPlayer.play();
    } catch (_) {
      if (!mounted || reqId != _playRequestId) return;
      _isLoadingAyah = false;
      _loadedSurahForAyah = null;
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
    final all = _service.allAyahs;
    final idx = all.indexWhere((a) => a.id == current.id);
    if (idx < 0 || idx + 1 >= all.length) return;
    await _playAyah(all[idx + 1]);
  }

  Future<void> _playPreviousAyah() async {
    final current = _activeAyah;
    if (current == null) return;
    final all = _service.allAyahs;
    final idx = all.indexWhere((a) => a.id == current.id);
    if (idx <= 0) return;
    await _playAyah(all[idx - 1]);
  }

  Future<void> _closeAyahPlayer() async {
    _activeTimings = const [];
    _activeTiming = null;
    _loadedSurahForAyah = null;
    await _ayahPlayer.setLoopMode(LoopMode.off);
    await _ayahPlayer.stop();
    if (mounted) {
      setState(() {
        _showAyahPlayer = false;
        _activeAyah = null;
        _ayahFinishedPrompt = false;
        _ayahPlayMode = _QaloonAyahPlayMode.singleStop;
      });
    }
  }

  void _jumpToPage(int page) {
    final p = page.clamp(1, 604);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(p - 1);
    }
    _service.saveLastPage(p);
    if (mounted) setState(() => _displayPage = p);
  }

  String _surahName(int surahNum) {
    final idx = (surahNum - 1).clamp(0, _quranCtrl.surahs.length - 1);
    if (_quranCtrl.surahs.isNotEmpty) {
      return _quranCtrl.surahs[idx].arabicName;
    }
    return 'سورة $surahNum';
  }

  String _surahNameForPage(int page) {
    final ayahs = _service.ayahsForPage(page);
    if (ayahs.isNotEmpty) {
      return _surahName(ayahs.first.surah);
    }
    if (_quranCtrl.surahs.isEmpty || _quranCtrl.surahsStart.isEmpty) {
      return 'القرآن الكريم';
    }
    var matchIndex = 0;
    for (var i = 0; i < _quranCtrl.surahsStart.length; i++) {
      if (_quranCtrl.surahsStart[i] + 1 <= page) {
        matchIndex = i;
      } else {
        break;
      }
    }
    if (matchIndex < _quranCtrl.surahs.length) {
      return _quranCtrl.surahs[matchIndex].arabicName;
    }
    return 'القرآن الكريم';
  }

  AyahModel? _findMatchingHafsAyah(int surahNum, int ayahNum) {
    final all = _quranCtrl.state.allAyahs;
    for (final a in all) {
      final s = a.surahNumber ??
          _quranCtrl.getSurahDataByAyahUQ(a.ayahUQNumber).surahNumber;
      if (s == surahNum && a.ayahNumber == ayahNum) {
        return a;
      }
    }
    return null;
  }

  Future<void> _playSurah(int surahNum) async {
    final s = surahNum.clamp(1, 114);
    final reciter = _reciters[_selectedReciterIndex];
    final padded = s.toString().padLeft(3, '0');
    final url = '${reciter.surahServerUrl}$padded.mp3';

    setState(() {
      _showAyahPlayer = false;
      _activeAyah = null;
      _ayahFinishedPrompt = false;
      _playingSurahNumber = s;
      _showAudioBar = true;
      _audioBarForceOpaque = false;
    });

    try {
      await _ayahPlayer.stop();
      await _surahPlayer.stop();
      await _surahPlayer.setAudioSource(
        AudioSource.uri(
          Uri.parse(url),
          tag: MediaItem(
            id: 'qaloon_surah_$s',
            title: '${_surahName(s)} (قالون)',
            artist: reciter.name,
          ),
        ),
      );
      await _surahPlayer.play();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل السورة، يرجى التحقق من اتصال الإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
    }
  }

  Future<void> _openFahres() async {
    final selectedPage = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => QuranFahresSheet(currentPage: _displayPage),
    );
    if (selectedPage != null && mounted) {
      _jumpToPage(selectedPage);
    }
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
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var query = '';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final trimmed = query.trim();
            final results = trimmed.length < 2
                ? const <QaloonAyah>[]
                : _service.allAyahs
                    .where((a) =>
                        a.textClean.contains(trimmed) ||
                        a.text.contains(trimmed))
                    .take(40)
                    .toList();

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.82,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      autofocus: true,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(color: textPrimary),
                      decoration: InputDecoration(
                        hintText: 'ابحث في مصحف قالون...',
                        hintStyle: TextStyle(color: textSecondary),
                        prefixIcon: Icon(Icons.search_rounded, color: accent),
                        filled: true,
                        fillColor: surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) => setSheetState(() => query = val),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: results.isEmpty
                          ? Center(
                              child: Text(
                                trimmed.length < 2
                                    ? 'اكتب كلمتين على الأقل للبحث في الآيات'
                                    : 'لا توجد نتائج مطابقة',
                                style: TextStyle(color: textSecondary),
                              ),
                            )
                          : ListView.separated(
                              itemCount: results.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final item = results[i];
                                return ListTile(
                                  tileColor: surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  title: Text(
                                    item.text,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 15,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${_surahName(item.surah)} • آية ${item.ayah} • صفحة ${item.page}',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onTap: () {
                                    Navigator.of(ctx).pop();
                                    setState(() => _selectedAyahId = item.id);
                                    _jumpToPage(item.page);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showReciterPicker({bool forAyah = false}) async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text(
                'قرّاء رواية قالون عن نافع',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _reciters.length,
                  itemBuilder: (_, idx) {
                    final r = _reciters[idx];
                    final selected = idx == _selectedReciterIndex;
                    return ListTile(
                      leading: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.record_voice_over_rounded,
                        color: selected ? accent : null,
                      ),
                      title: Text(r.name),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        setState(() => _selectedReciterIndex = idx);
                        if (forAyah && _activeAyah != null) {
                          _playAyah(_activeAyah!);
                        } else {
                          final surah = _playingSurahNumber ??
                              (_service.ayahsForPage(_displayPage).isNotEmpty
                                  ? _service
                                      .ayahsForPage(_displayPage)
                                      .first
                                      .surah
                                  : 1);
                          _playSurah(surah);
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAyahActionsSheet(QaloonAyah ayah, bool isDark) {
    setState(() => _selectedAyahId = ayah.id);
    final surahName = _surahName(ayah.surah);
    final selectedUiFont = ref.read(quranUiFontProvider);
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;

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
                      '$surahName • آية ${ayah.ayah} • صفحة ${ayah.page}',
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
                    child: _QaloonActionTile(
                      icon: Icons.menu_book_rounded,
                      label: 'التفسير',
                      color: primary,
                      accent: accent,
                      surface: surface,
                      textColor: textPrimary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        final hafsMatch =
                            _findMatchingHafsAyah(ayah.surah, ayah.ayah);
                        if (hafsMatch != null) {
                          QuranTafsirSheet.show(
                            context,
                            ayah: hafsMatch,
                            isDark: isDark,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QaloonActionTile(
                      icon: Icons.play_circle_filled_rounded,
                      label: 'استماع للآية',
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
                    child: _QaloonActionTile(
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
                                '﴿ ${ayah.text} ﴾\n[$surahName: ${ayah.ayah}]',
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
    final pinnedPage = ref.watch(qaloonPinnedPageProvider);
    final isCurrentPagePinned = pinnedPage == _displayPage;

    final bgColor =
        isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surfaceColor =
        isDark ? AppColors.modernSurface : AppColors.classicBackground;
    final textColor =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    const appBarFg = Colors.white;

    final surahTitle = _surahNameForPage(_displayPage);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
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
                      onTap: () => _jumpToPage(pinnedPage),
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
            onPressed: () {
              ref
                  .read(qaloonPinnedPageProvider.notifier)
                  .togglePin(_displayPage);
            },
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
            onPressed: _showReciterPicker,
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
      ),
      body: _loading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      value: _downloadProgress > 0 ? _downloadProgress : null,
                      color: accent,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'جاري تجهيز مصحف قالون عن نافع...',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_downloadProgress > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${(_downloadProgress * 100).toInt()}%',
                        style: TextStyle(color: accent, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded,
                            color: accent, size: 42),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: textColor, fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _initData,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('إعادة المحاولة'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: const Color(0xFF0F3D3A),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  children: [
                    Padding(
                      // Keep the text inside the frame: the frame sits 4px
                      // from the edges and its corner medallions and
                      // cartouches reach about 17px further in.
                      padding: EdgeInsets.fromLTRB(
                        14,
                        22,
                        14,
                        24 + MediaQuery.of(context).padding.bottom,
                      ),
                      child: QuranPinchListener(
                        onPinchStart: () => setState(() {
                          _pinching = true;
                          _pinchBaseScale = _textScale;
                        }),
                        onPinchUpdate: (ratio) => _setTextScale(
                          _pinchBaseScale * ratio,
                          save: false,
                        ),
                        onPinchEnd: () {
                          setState(() => _pinching = false);
                          _saveTextScale();
                        },
                        child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: PageView.builder(
                          controller: _pageController,
                          physics: _pinching
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          itemCount: 604,
                          onPageChanged: (index) {
                            final next = (index + 1).clamp(1, 604);
                            _service.saveLastPage(next);
                            if (mounted && next != _displayPage) {
                              setState(() => _displayPage = next);
                            }
                          },
                          itemBuilder: (_, index) {
                            final page = index + 1;
                            final ayahs = _service.ayahsForPage(page);
                            return _QaloonPageBody(
                              page: page,
                              ayahs: ayahs,
                              selectedAyahId: _selectedAyahId,
                              selectedUiFont: selectedUiFont,
                              isDark: isDark,
                              textColor: textColor,
                              accent: accent,
                              surahNameFor: _surahName,
                              onAyahTap: (a) => _showAyahActionsSheet(a, isDark),
                              textScale: _textScale,
                              scrollPhysics: _pinching
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                            );
                          },
                        ),
                      ),
                      ),
                    ),

                    // Islamic geometric Mushaf page border (Surah banner style)
                    Positioned(
                      top: 4,
                      left: 4,
                      right: 4,
                      bottom: 4 + MediaQuery.of(context).padding.bottom,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _QaloonBorderPainter(
                            goldColor: const Color(0xFFCDAD80)
                                .withValues(alpha: isDark ? 0.68 : 0.90),
                            slateColor: isDark
                                ? accent.withValues(alpha: 0.45)
                                : const Color(0xFF404C6E)
                                    .withValues(alpha: 0.72),
                            creamColor: isDark
                                ? const Color(0xFF1A1B1F)
                                    .withValues(alpha: 0.75)
                                : const Color(0xFFFFF9F2)
                                    .withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ),

                    if (isCurrentPagePinned)
                      Positioned(
                        top: 0,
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
                                  child: _QaloonPinnedRibbon(color: accent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Zoom buttons, opened from the app bar, auto-hide
                    if (_showZoom)
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: QuranZoomControl(
                            accent: accent,
                            surfaceColor: surfaceColor,
                            canZoomIn: _textScale < _maxTextScale,
                            canZoomOut: _textScale > _minTextScale,
                            onZoomIn: () {
                              _keepZoomOpen();
                              _setTextScale(_textScale + _textScaleStep);
                            },
                            onZoomOut: () {
                              _keepZoomOpen();
                              _setTextScale(_textScale - _textScaleStep);
                            },
                          ),
                        ),
                      ),

                    if (_showAyahPlayer && _activeAyah != null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: MediaQuery.of(context).padding.bottom + 12,
                        child: _QaloonAyahPlayerBar(
                          ayah: _activeAyah!,
                          surahName: _surahName(_activeAyah!.surah),
                          readerName: _reciters[_selectedReciterIndex].name,
                          playMode: _ayahPlayMode,
                          showFinishedChoices: _ayahFinishedPrompt,
                          forceOpaque: _ayahForceOpaque,
                          audioPlayer: _ayahPlayer,
                          accent: accent,
                          surfaceColor: surfaceColor,
                          onInteract: () {
                            if (!_ayahForceOpaque) {
                              setState(() => _ayahForceOpaque = true);
                            }
                          },
                          onPickReader: () => _showReciterPicker(forAyah: true),
                          onPrevious: _playPreviousAyah,
                          onNext: _playNextAyah,
                          onChooseRepeat: () async {
                            setState(() {
                              _ayahPlayMode = _QaloonAyahPlayMode.repeatAyah;
                              _ayahFinishedPrompt = false;
                              _ayahForceOpaque = false;
                            });
                            if (_activeTiming != null) {
                              await _ayahPlayer.seek(
                                Duration(milliseconds: _activeTiming!.startMs),
                              );
                            }
                            await _ayahPlayer.play();
                          },
                          onChooseAutoNext: () {
                            final current = _activeAyah;
                            if (current == null) return;
                            final all = _service.allAyahs;
                            final idx =
                                all.indexWhere((a) => a.id == current.id);
                            if (idx < 0 || idx + 1 >= all.length) return;
                            setState(() {
                              _ayahPlayMode = _QaloonAyahPlayMode.autoNext;
                              _ayahFinishedPrompt = false;
                              _ayahForceOpaque = false;
                            });
                            _startAutoPlaylistFrom(all[idx + 1]);
                          },
                          onClearMode: () {
                            if (mounted) {
                              setState(() => _ayahPlayMode =
                                  _QaloonAyahPlayMode.singleStop);
                            }
                          },
                          onClose: _closeAyahPlayer,
                        ),
                      ),

                    if (_showAudioBar && _playingSurahNumber != null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: MediaQuery.of(context).padding.bottom + 12,
                        child: StreamBuilder<PlayerState>(
                          stream: _surahPlayer.playerStateStream,
                          builder: (_, snap) {
                            final playing = snap.data?.playing ?? false;
                            final proc = snap.data?.processingState;
                            final buffering = proc == ProcessingState.loading ||
                                proc == ProcessingState.buffering;
                            final isReading =
                                playing && proc != ProcessingState.completed;
                            final opacity =
                                (isReading && !_audioBarForceOpaque)
                                    ? 0.28
                                    : 1.0;

                            return Listener(
                              onPointerDown: (_) {
                                if (!_audioBarForceOpaque) {
                                  setState(() => _audioBarForceOpaque = true);
                                }
                              },
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 220),
                                opacity: opacity,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.65),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        textDirection: TextDirection.rtl,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${_surahName(_playingSurahNumber!)} • ${_reciters[_selectedReciterIndex].name}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            onPressed: () async {
                                              await _surahPlayer.stop();
                                              if (mounted) {
                                                setState(
                                                    () => _showAudioBar = false);
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: Colors.white70,
                                              size: 18,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          IconButton(
                                            onPressed: _playingSurahNumber! > 1
                                                ? () => _playSurah(
                                                    _playingSurahNumber! - 1)
                                                : null,
                                            icon: const Icon(
                                              Icons.skip_previous_rounded,
                                              color: Colors.white,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              if (playing) {
                                                _surahPlayer.pause();
                                              } else {
                                                _surahPlayer.play();
                                              }
                                            },
                                            child: Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: accent,
                                                shape: BoxShape.circle,
                                              ),
                                              child: buffering
                                                  ? const Padding(
                                                      padding:
                                                          EdgeInsets.all(10),
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.2,
                                                        color:
                                                            Color(0xFF0F3D3A),
                                                      ),
                                                    )
                                                  : Icon(
                                                      playing
                                                          ? Icons.pause_rounded
                                                          : Icons
                                                              .play_arrow_rounded,
                                                      color: const Color(
                                                          0xFF0F3D3A),
                                                      size: 26,
                                                    ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed:
                                                _playingSurahNumber! < 114
                                                    ? () => _playSurah(
                                                        _playingSurahNumber! +
                                                            1)
                                                    : null,
                                            icon: const Icon(
                                              Icons.skip_next_rounded,
                                              color: Colors.white,
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: _showReciterPicker,
                                            icon: Icon(
                                              Icons.person_search_rounded,
                                              color: accent,
                                            ),
                                          ),
                                        ],
                                      ),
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
    );
  }
}

class _QaloonPageBody extends StatelessWidget {
  const _QaloonPageBody({
    required this.page,
    required this.ayahs,
    required this.selectedAyahId,
    required this.selectedUiFont,
    required this.isDark,
    required this.textColor,
    required this.accent,
    required this.surahNameFor,
    required this.onAyahTap,
    this.textScale = 1.0,
    this.scrollPhysics,
  });

  final double textScale;
  final ScrollPhysics? scrollPhysics;
  final int page;
  final List<QaloonAyah> ayahs;
  final int? selectedAyahId;
  final String selectedUiFont;
  final bool isDark;
  final Color textColor;
  final Color accent;
  final String Function(int surahNum) surahNameFor;
  final void Function(QaloonAyah ayah) onAyahTap;

  static const double _ayahFontSize = 22;
  static const double _numberFontSize = 15;
  static const double _basmalaFontSize = 20;
  static const double _lineHeight = 2.0;

  TextStyle _ayahStyle(double scale, {Color? background}) => TextStyle(
        fontFamily: selectedUiFont,
        color: textColor,
        fontSize: _ayahFontSize * scale,
        height: _lineHeight,
        backgroundColor: background,
      );

  TextStyle _numberStyle(double scale) => TextStyle(
        color: accent,
        fontSize: _numberFontSize * scale,
        fontWeight: FontWeight.bold,
        height: _lineHeight,
      );

  /// Height the page content needs at [scale] for a text block [width] wide.
  double _measure(
    List<List<QaloonAyah>> segments,
    double width,
    double scale,
    TextScaler textScaler,
  ) {
    var h = 8.0 + 20 + 10 + 8 + 20 + 24; // paddings, header row, page number
    for (final seg in segments) {
      if (seg.first.ayah == 1) {
        h += 58; // surah banner with margins
        if (seg.first.surah != 1 && seg.first.surah != 9) {
          h += 6 + _basmalaFontSize * scale * 1.5;
        }
        h += 10;
      }
      final tp = TextPainter(
        text: TextSpan(children: [
          for (final ayah in seg) ...[
            TextSpan(text: '${ayah.text} ', style: _ayahStyle(scale)),
            TextSpan(text: '(${ayah.ayah}) ', style: _numberStyle(scale)),
          ],
        ]),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        textScaler: textScaler,
      )..layout(maxWidth: width);
      h += tp.height + 12;
      tp.dispose();
    }
    return h;
  }

  /// Largest text scale (up to 1) at which the whole page fits on screen,
  /// like a printed mushaf page.
  double _fitScale(
    List<List<QaloonAyah>> segments,
    double width,
    double height,
    TextScaler textScaler,
  ) {
    if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
      return 1.0;
    }
    if (_measure(segments, width, 1.0, textScaler) <= height) return 1.0;
    var lo = 0.45;
    var hi = 1.0;
    for (var i = 0; i < 8; i++) {
      final mid = (lo + hi) / 2;
      if (_measure(segments, width, mid, textScaler) <= height) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  @override
  Widget build(BuildContext context) {
    if (ayahs.isEmpty) {
      return Center(
        child: Text(
          'صفحة $page',
          style: TextStyle(color: textColor.withValues(alpha: 0.6)),
        ),
      );
    }

    // Group contiguous ayahs by Surah on this page so each new Surah gets its header banner
    final segments = <List<QaloonAyah>>[];
    for (final a in ayahs) {
      if (segments.isEmpty || segments.last.first.surah != a.surah) {
        segments.add([a]);
      } else {
        segments.last.add(a);
      }
    }

    final juz = ayahs.first.juz;

    return LayoutBuilder(
      builder: (context, constraints) {
        // At 100% the whole page fits on screen; zooming in past that
        // makes the page scroll.
        final fit = _fitScale(
          segments,
          constraints.maxWidth - 20,
          constraints.maxHeight,
          MediaQuery.textScalerOf(context),
        );
        final scale = fit * textScale;
        final overflows = textScale > 1.0;

        return SingleChildScrollView(
          physics: scrollPhysics,
          padding: EdgeInsets.fromLTRB(10, 8, 10, overflows ? 96 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الجزء $juz',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    surahNameFor(ayahs.first.surah),
                    style: TextStyle(
                      fontFamily: selectedUiFont,
                      color: accent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final seg in segments) ...[
                if (seg.first.ayah == 1) ...[
                  _QaloonSurahBanner(
                    surahName: surahNameFor(seg.first.surah),
                    fontFamily: selectedUiFont,
                    isDark: isDark,
                    textScale: textScale,
                  ),
                  if (seg.first.surah != 1 && seg.first.surah != 9) ...[
                    const SizedBox(height: 6),
                    Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: selectedUiFont,
                        color: isDark ? accent : AppColors.classicPrimary,
                        fontSize: _basmalaFontSize * scale,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                ],
                Text.rich(
                  TextSpan(
                    children: [
                      for (final ayah in seg) ...[
                        TextSpan(
                          text: '${ayah.text} ',
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => onAyahTap(ayah),
                          style: _ayahStyle(
                            scale,
                            background: selectedAyahId == ayah.id
                                ? accent.withValues(
                                    alpha: isDark ? 0.30 : 0.24)
                                : null,
                          ),
                        ),
                        TextSpan(
                          text: '(${ayah.ayah}) ',
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => onAyahTap(ayah),
                          style: _numberStyle(scale),
                        ),
                      ],
                    ],
                  ),
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              Center(
                child: Text(
                  '$page',
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QaloonSurahBanner extends StatelessWidget {
  const _QaloonSurahBanner({
    required this.surahName,
    required this.fontFamily,
    required this.isDark,
    this.textScale = 1.0,
  });

  final double textScale;
  final String surahName;
  final String fontFamily;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final fill = isDark ? const Color(0xFF1A1B1F) : const Color(0xFFFFF9F2);
    const gold = Color(0xFFCDAD80);
    final slate = isDark ? gold : const Color(0xFF404C6E);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: slate.withValues(alpha: 0.14),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 15, color: gold),
          const SizedBox(width: 10),
          Text(
            surahName,
            style: TextStyle(
              fontFamily: fontFamily,
              color: slate,
              fontSize: 18 * textScale.clamp(1.0, 1.6).toDouble(),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 10),
          Icon(Icons.auto_awesome_rounded, size: 15, color: gold),
        ],
      ),
    );
  }
}

class _QaloonActionTile extends StatelessWidget {
  const _QaloonActionTile({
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

class _QaloonPinnedRibbon extends StatelessWidget {
  const _QaloonPinnedRibbon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(6)),
      ),
      child: const Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: 6),
          child: Icon(Icons.star_rounded, size: 14, color: Color(0xFF0F3D3A)),
        ),
      ),
    );
  }
}

class _QaloonBorderPainter extends CustomPainter {
  const _QaloonBorderPainter({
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
    final creamFill = Paint()
      ..color = creamColor
      ..style = PaintingStyle.fill;

    Path beveledRect(Rect rect, double bevel) => Path()
      ..moveTo(rect.left + bevel, rect.top)
      ..lineTo(rect.right - bevel, rect.top)
      ..lineTo(rect.right, rect.top + bevel)
      ..lineTo(rect.right, rect.bottom - bevel)
      ..lineTo(rect.right - bevel, rect.bottom)
      ..lineTo(rect.left + bevel, rect.bottom)
      ..lineTo(rect.left, rect.bottom - bevel)
      ..lineTo(rect.left, rect.top + bevel)
      ..close();

    canvas.drawPath(
      beveledRect(Rect.fromLTWH(2, 2, size.width - 4, size.height - 4), 14),
      slateStroke,
    );
    canvas.drawPath(
      beveledRect(Rect.fromLTWH(5.5, 5.5, size.width - 11, size.height - 11), 11.5),
      goldStroke,
    );

    // Corner medallions
    final corners = [
      const Offset(11, 11),
      Offset(size.width - 11, 11),
      Offset(size.width - 11, size.height - 11),
      Offset(11, size.height - 11),
    ];
    for (final c in corners) {
      canvas.drawCircle(c, 5.5, creamFill);
      canvas.drawCircle(c, 5.5, slateStroke);
    }

    // Top & bottom center cartouches
    for (final y in [5.5, size.height - 5.5]) {
      final center = Offset(size.width / 2, y);
      final cartouche = Path()
        ..moveTo(center.dx - 46, center.dy)
        ..lineTo(center.dx - 40, center.dy - 5)
        ..lineTo(center.dx + 40, center.dy - 5)
        ..lineTo(center.dx + 46, center.dy)
        ..lineTo(center.dx + 40, center.dy + 5)
        ..lineTo(center.dx - 40, center.dy + 5)
        ..close();
      canvas.drawPath(cartouche, creamFill);
      canvas.drawPath(cartouche, goldStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _QaloonBorderPainter oldDelegate) =>
      oldDelegate.goldColor != goldColor ||
      oldDelegate.slateColor != slateColor ||
      oldDelegate.creamColor != creamColor;
}


class _QaloonAyahPlayerBar extends StatelessWidget {
  const _QaloonAyahPlayerBar({
    required this.ayah,
    required this.surahName,
    required this.readerName,
    required this.playMode,
    required this.showFinishedChoices,
    required this.forceOpaque,
    required this.audioPlayer,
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

  final QaloonAyah ayah;
  final String surahName;
  final String readerName;
  final _QaloonAyahPlayMode playMode;
  final bool showFinishedChoices;
  final bool forceOpaque;
  final AudioPlayer audioPlayer;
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: accent.withValues(alpha: 0.65), width: 1.2),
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
                        Flexible(
                          child: InkWell(
                            onTap: onPickReader,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: accent.withValues(alpha: 0.45)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                textDirection: TextDirection.rtl,
                                children: [
                                  Icon(Icons.record_voice_over_rounded,
                                      size: 14, color: accent),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      readerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(Icons.keyboard_arrow_down_rounded,
                                      size: 16, color: accent),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$surahName • آية ${ayah.ayah}',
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
                                side: BorderSide(
                                    color: accent.withValues(alpha: 0.6)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onChooseAutoNext,
                              icon: const Icon(Icons.playlist_play_rounded,
                                  size: 19),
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
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (playMode != _QaloonAyahPlayMode.singleStop) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: onClearMode,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: accent.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            textDirection: TextDirection.rtl,
                            children: [
                              Icon(
                                playMode == _QaloonAyahPlayMode.repeatAyah
                                    ? Icons.repeat_one_rounded
                                    : Icons.playlist_play_rounded,
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                playMode == _QaloonAyahPlayMode.repeatAyah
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
