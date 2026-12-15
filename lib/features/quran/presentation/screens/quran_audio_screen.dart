import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:quran_library/quran_library.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../data/quran_fonts_service.dart';
import '../../data/quran_global_audio.dart';
import '../../data/quran_riwaya_service.dart';

class QuranAudioScreen extends ConsumerStatefulWidget {
  const QuranAudioScreen({super.key, this.initialSurahNumber});

  final int? initialSurahNumber;

  @override
  ConsumerState<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends ConsumerState<QuranAudioScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _downloadedOnly = false;

  late QuranRiwaya _riwaya;
  List<QaloonReciter> _qaloonReciters = QaloonMushafService.defaultReciters;
  int _qaloonReciterIndex = 0;
  int _qaloonSurahIndex = 0;

  AudioCtrl get _audioCtrl => AudioCtrl.instance;
  QuranCtrl get _quranCtrl => QuranLibrary.quranCtrl;
  AudioPlayer get _qaloonPlayer => QuranGlobalAudio.instance.qaloonPlayer;
  AudioPlayer get _activePlayer =>
      _riwaya == QuranRiwaya.qaloon ? _qaloonPlayer : _audioCtrl.state.audioPlayer;

  @override
  void initState() {
    super.initState();
    _riwaya = ref.read(quranRiwayaProvider);
    _audioCtrl.initializeSurahDownloadStatus();
    _loadQaloonReciters();
    if (widget.initialSurahNumber != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _playSurahByIndex(widget.initialSurahNumber! - 1);
      });
    }
  }

  Future<void> _loadQaloonReciters() async {
    final list = await QaloonMushafService.instance.fetchQaloonReciters();
    if (mounted && list.isNotEmpty) {
      setState(() => _qaloonReciters = list);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _switchRiwaya(QuranRiwaya next) async {
    if (_riwaya == next) return;
    await QuranGlobalAudio.instance.stop();
    setState(() {
      _riwaya = next;
      if (next == QuranRiwaya.qaloon) {
        _downloadedOnly = false;
      }
    });
    ref.read(quranRiwayaProvider.notifier).setRiwaya(next);
  }

  Future<void> _playSurahByIndex(int index) async {
    if (index < 0 || index >= _quranCtrl.surahs.length) return;
    if (_riwaya == QuranRiwaya.qaloon) {
      setState(() => _qaloonSurahIndex = index);
      final reciter = _qaloonReciters[_qaloonReciterIndex];
      final surahNum = index + 1;
      try {
        await QuranGlobalAudio.instance.playQaloonSurah(
          surahNum: surahNum,
          surahName: _quranCtrl.surahs[index].arabicName,
          reciter: reciter,
        );
      } catch (e, st) {
        debugPrint('[QuranAudio] Qaloon play failed: $e\n$st');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'تعذر تشغيل السورة، يرجى التحقق من اتصال الإنترنت',
                textDirection: TextDirection.rtl,
              ),
            ),
          );
        }
      }
      return;
    }

    _audioCtrl.state.selectedSurahIndex.value = index;
    _audioCtrl.saveLastSurahListen();
    _audioCtrl.state.isPlaying.value = true;
    try {
      await _qaloonPlayer.stop();
      await _audioCtrl.updateMediaItemAndPlay();
      await _audioCtrl.state.audioPlayer.play();
      final rIdx = _audioCtrl.state.surahReaderIndex.value.clamp(
        0,
        ReadersConstants.surahReaderInfo.length - 1,
      );
      QuranGlobalAudio.instance.notifyHafsSurahStarted(
        surahNum: index + 1,
        surahName: _quranCtrl.surahs[index].arabicName,
        reciterName: '${ReadersConstants.surahReaderInfo[rIdx]['name']}',
      );
    } catch (e, st) {
      debugPrint('[QuranAudio] Hafs play failed: $e\n$st');
      _audioCtrl.state.isPlaying.value = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل السورة، يرجى التحقق من اتصال الإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    }
  }

  Future<void> _togglePlayPause() async {
    final player = _activePlayer;
    if (player.playing) {
      if (_riwaya == QuranRiwaya.hafs) {
        _audioCtrl.state.isPlaying.value = false;
      }
      await player.pause();
    } else {
      if (player.audioSource == null) {
        final idx = _riwaya == QuranRiwaya.qaloon
            ? _qaloonSurahIndex
            : _audioCtrl.state.selectedSurahIndex.value;
        await _playSurahByIndex(idx);
      } else {
        if (_riwaya == QuranRiwaya.hafs) {
          _audioCtrl.state.isPlaying.value = true;
        }
        await player.play();
      }
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final player = _activePlayer;
    final duration = player.duration ?? Duration.zero;
    final next = player.position + delta;
    final clamped = next < Duration.zero
        ? Duration.zero
        : (duration > Duration.zero && next > duration ? duration : next);
    await player.seek(clamped);
  }

  Future<void> _selectReader(int index) async {
    final wasPlaying = _audioCtrl.state.audioPlayer.playing;
    await _audioCtrl.state.audioPlayer.stop();
    _audioCtrl.state.isPlaying.value = false;
    _audioCtrl.state.box.write(StorageConstants.surahReaderIndex, index);
    _audioCtrl.state.surahReaderIndex.value = index;
    await _audioCtrl.initializeSurahDownloadStatus();
    if (wasPlaying) {
      await _playSurahByIndex(_audioCtrl.state.selectedSurahIndex.value);
    } else {
      _audioCtrl.changeAudioSource();
    }
  }

  Future<void> _showReaderPicker() async {
    if (_riwaya == QuranRiwaya.qaloon) {
      await _showQaloonReaderPicker();
      return;
    }
    await _showHafsReaderPicker();
  }

  Future<void> _showQaloonReaderPicker() async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final searchCtrl = TextEditingController();
    var filter = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final matching = <int>[];
          for (var i = 0; i < _qaloonReciters.length; i++) {
            final name = _qaloonReciters[i].name;
            if (filter.isEmpty || name.contains(filter)) {
              matching.add(i);
            }
          }
          return DraggableScrollableSheet(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        textDirection: TextDirection.rtl,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'قرّاء رواية قالون عن نافع',
                            textDirection: TextDirection.rtl,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_qaloonReciters.length} قارئاً',
                            textDirection: TextDirection.rtl,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: searchCtrl,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        onChanged: (v) =>
                            setSheetState(() => filter = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم القارئ...',
                          hintTextDirection: TextDirection.rtl,
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: theme.scaffoldBackgroundColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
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
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.lg,
                    ),
                    itemCount: matching.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs + 2),
                    itemBuilder: (_, idx) {
                      final rIdx = matching[idx];
                      final reciter = _qaloonReciters[rIdx];
                      final selected = rIdx == _qaloonReciterIndex;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? accent
                                : theme.colorScheme.outline
                                    .withValues(alpha: 0.14),
                          ),
                        ),
                        tileColor: selected
                            ? accent.withValues(alpha: isDark ? 0.18 : 0.10)
                            : theme.scaffoldBackgroundColor,
                        leading: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.record_voice_over_rounded,
                          color: selected ? accent : null,
                        ),
                        title: Text(
                          reciter.name,
                          textDirection: TextDirection.rtl,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() => _qaloonReciterIndex = rIdx);
                          _playSurahByIndex(_qaloonSurahIndex);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    searchCtrl.dispose();
  }

  Future<void> _showHafsReaderPicker() async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final searchCtrl = TextEditingController();
    var filter = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final readers = ReadersConstants.surahReaderInfo;
            final matching = <int>[];
            for (var i = 0; i < readers.length; i++) {
              final name = '${readers[i]['name']}';
              if (filter.isEmpty || name.contains(filter)) {
                matching.add(i);
              }
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          textDirection: TextDirection.rtl,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'اختيار القارئ',
                              textDirection: TextDirection.rtl,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${readers.length} قارئاً',
                              textDirection: TextDirection.rtl,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: searchCtrl,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          onChanged: (v) =>
                              setSheetState(() => filter = v.trim()),
                          decoration: InputDecoration(
                            hintText: 'ابحث باسم القارئ...',
                            hintTextDirection: TextDirection.rtl,
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: theme.scaffoldBackgroundColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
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
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.lg,
                      ),
                      itemCount: matching.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.xs + 2),
                      itemBuilder: (_, idx) {
                        final rIndex = matching[idx];
                        final info = readers[rIndex];
                        final name = '${info['name']}';
                        final isMujawwad = name.contains('مجود');
                        final selected =
                            _audioCtrl.state.surahReaderIndex.value == rIndex;

                        return Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () async {
                              Navigator.pop(ctx);
                              await _selectReader(rIndex);
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Ink(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? accent.withValues(
                                        alpha: isDark ? 0.18 : 0.10)
                                    : theme.scaffoldBackgroundColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? accent
                                      : theme.colorScheme.outline
                                          .withValues(alpha: 0.14),
                                  width: selected ? 1.4 : 1.0,
                                ),
                              ),
                              child: Row(
                                textDirection: TextDirection.rtl,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(
                                          alpha: selected ? 0.22 : 0.10),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.record_voice_over_rounded,
                                      size: 20,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          name.replaceAll(' - مجود', ''),
                                          textDirection: TextDirection.rtl,
                                          textAlign: TextAlign.right,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          isMujawwad ? 'تلاوة مجوّدة' : 'تلاوة مرتّلة',
                                          textDirection: TextDirection.rtl,
                                          textAlign: TextAlign.right,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: accent,
                                      size: 22,
                                    )
                                  else
                                    Icon(
                                      Icons.circle_outlined,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.25),
                                      size: 20,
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
          },
        );
      },
    );
    searchCtrl.dispose();
  }

  String _formatTime(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mins:$secs';
    return '$mins:$secs';
  }

  String _revelationLabel(int index) {
    final metaList = _quranCtrl.surahsList;
    if (index < 0 || index >= metaList.length) return '';
    final raw = metaList[index].revelationType.toLowerCase();
    if (raw.contains('meccan') || raw.contains('makki')) return 'مكية';
    if (raw.contains('medinan') || raw.contains('madani')) return 'مدنية';
    return metaList[index].revelationType;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final selectedUiFont = ref.watch(quranUiFontProvider);
    final surahs = _quranCtrl.surahs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الاستماع للقرآن الكريم'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'تغيير القارئ',
            onPressed: _showReaderPicker,
            icon: const Icon(Icons.record_voice_over_rounded),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── Modern Now Playing Sound Card ──────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                children: [
                  // Riwaya Switcher (Hafs / Qaloon)
                  Container(
                    padding: const EdgeInsets.all(4),
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        for (final r in QuranRiwaya.values)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _switchRiwaya(r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: _riwaya == r
                                      ? accent
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  r.arabicTitle,
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    color: _riwaya == r
                                        ? (isDark
                                            ? AppColors.modernBackground
                                            : Colors.white)
                                        : accent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Obx(() {
                final selectedIdx = (_riwaya == QuranRiwaya.qaloon
                        ? _qaloonSurahIndex
                        : _audioCtrl.state.selectedSurahIndex.value)
                    .clamp(0, surahs.isEmpty ? 0 : surahs.length - 1);
                final activeSurah =
                    surahs.isNotEmpty ? surahs[selectedIdx] : null;
                final surahNum = selectedIdx + 1;
                final readerIdx = _audioCtrl.state.surahReaderIndex.value.clamp(
                  0,
                  ReadersConstants.surahReaderInfo.length - 1,
                );
                final readerName = _riwaya == QuranRiwaya.qaloon
                    ? _qaloonReciters[_qaloonReciterIndex].name
                    : '${ReadersConstants.surahReaderInfo[readerIdx]['name']}';
                final isDownloaded = _riwaya == QuranRiwaya.hafs &&
                    (_audioCtrl.state.surahDownloadStatus.value[surahNum] ??
                        false);
                final isDownloading =
                    _riwaya == QuranRiwaya.hafs && _audioCtrl.state.isDownloading.value;
                final downloadProgress = _audioCtrl.state.progress.value;

                final cardGradient = isDark
                    ? const [Color(0xFF1F2421), Color(0xFF111412)]
                    : const [Color(0xFF1A5C57), Color(0xFF0F3D3A)];
                const gold = Color(0xFFD4A853);

                return Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: cardGradient,
                    ),
                    border: Border.all(
                      color: gold.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: cardGradient.first.withValues(alpha: 0.30),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Reader selector pill + Surah number pill
                      Row(
                        textDirection: TextDirection.rtl,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: InkWell(
                              onTap: _showReaderPicker,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: gold.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  textDirection: TextDirection.rtl,
                                  children: [
                                    const Icon(Icons.record_voice_over_rounded,
                                        size: 15, color: gold),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        readerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: TextDirection.rtl,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: gold),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: gold.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'سورة #$surahNum',
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: gold,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Active Surah Name
                      Text(
                        activeSurah != null
                            ? (activeSurah.arabicName.startsWith('سورة') ||
                                    activeSurah.arabicName.startsWith('سُورَة')
                                ? activeSurah.arabicName
                                : 'سورة ${activeSurah.arabicName}')
                            : 'القرآن الكريم',
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: selectedUiFont,
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                      if (activeSurah != null)
                        Text(
                          '${_revelationLabel(selectedIdx)} • ${activeSurah.ayahs.length} آية',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12.5,
                          ),
                        ),

                      const SizedBox(height: AppSpacing.md),

                      // Seek Bar + Timestamps (normal digits 1 2 3)
                      if (isDownloading)
                        Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: downloadProgress.clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.16),
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(gold),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'جاري التحميل... ${(downloadProgress * 100).round()}%',
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    color: gold,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _audioCtrl.cancelDownload,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white70,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('إلغاء'),
                                ),
                              ],
                            ),
                          ],
                        )
                      else if (_riwaya == QuranRiwaya.qaloon)
                        StreamBuilder<Duration?>(
                          stream: _qaloonPlayer.durationStream,
                          builder: (_, durSnap) {
                            final dur = durSnap.data ?? Duration.zero;
                            return StreamBuilder<Duration>(
                              stream: _qaloonPlayer.positionStream,
                              builder: (_, posSnap) {
                                final pos = posSnap.data ?? Duration.zero;
                                final maxMs = dur.inMilliseconds > 0
                                    ? dur.inMilliseconds
                                    : 1;
                                final valMs = pos.inMilliseconds
                                    .clamp(0, maxMs)
                                    .toDouble();

                                return Column(
                                  children: [
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 4,
                                        thumbShape:
                                            const RoundSliderThumbShape(
                                                enabledThumbRadius: 7),
                                        activeTrackColor: gold,
                                        inactiveTrackColor: Colors.white
                                            .withValues(alpha: 0.2),
                                        thumbColor: gold,
                                        overlayColor:
                                            gold.withValues(alpha: 0.2),
                                      ),
                                      child: Slider(
                                        value: valMs,
                                        max: maxMs.toDouble(),
                                        onChanged: (v) => _qaloonPlayer.seek(
                                            Duration(milliseconds: v.round())),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _formatTime(pos),
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            _formatTime(dur),
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        )
                      else
                        StreamBuilder<PackagePositionData>(
                          stream: _audioCtrl.positionDataStream,
                          builder: (_, snap) {
                            final pos = snap.data?.position ?? Duration.zero;
                            final dur = snap.data?.duration ?? Duration.zero;
                            final maxMs =
                                dur.inMilliseconds > 0 ? dur.inMilliseconds : 1;
                            final valMs =
                                pos.inMilliseconds.clamp(0, maxMs).toDouble();

                            return Column(
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 7),
                                    activeTrackColor: gold,
                                    inactiveTrackColor:
                                        Colors.white.withValues(alpha: 0.2),
                                    thumbColor: gold,
                                    overlayColor: gold.withValues(alpha: 0.2),
                                  ),
                                  child: Slider(
                                    value: valMs,
                                    max: maxMs.toDouble(),
                                    onChanged: (v) => _audioCtrl
                                        .state.audioPlayer
                                        .seek(Duration(milliseconds: v.round())),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _formatTime(pos),
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        _formatTime(dur),
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                      const SizedBox(height: AppSpacing.sm),

                      // Transport Controls
                      StreamBuilder<PlayerState>(
                        stream: _activePlayer.playerStateStream,
                        builder: (_, snap) {
                          final pState = snap.data;
                          final playing = pState?.playing ?? false;
                          final proc = pState?.processingState;
                          final buffering = proc == ProcessingState.loading ||
                              proc == ProcessingState.buffering;

                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                tooltip: 'السورة السابقة',
                                onPressed: surahNum > 1
                                    ? () => _playSurahByIndex(selectedIdx - 1)
                                    : null,
                                color: Colors.white,
                                disabledColor: Colors.white30,
                                icon: const Icon(Icons.skip_previous_rounded,
                                    size: 30),
                              ),
                              IconButton(
                                tooltip: 'ترجيع 10 ثوانٍ',
                                onPressed: () =>
                                    _seekBy(const Duration(seconds: -10)),
                                color: Colors.white70,
                                icon: const Icon(Icons.replay_10_rounded,
                                    size: 26),
                              ),
                              GestureDetector(
                                onTap: _togglePlayPause,
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    color: gold,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: gold.withValues(alpha: 0.45),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: buffering
                                      ? const Padding(
                                          padding: EdgeInsets.all(18),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Color(0xFF0F3D3A),
                                          ),
                                        )
                                      : Icon(
                                          playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: const Color(0xFF0F3D3A),
                                          size: 34,
                                        ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'تقديم 10 ثوانٍ',
                                onPressed: () =>
                                    _seekBy(const Duration(seconds: 10)),
                                color: Colors.white70,
                                icon: const Icon(Icons.forward_10_rounded,
                                    size: 26),
                              ),
                              IconButton(
                                tooltip: 'السورة التالية',
                                onPressed: surahNum < 114
                                    ? () => _playSurahByIndex(selectedIdx + 1)
                                    : null,
                                color: Colors.white,
                                disabledColor: Colors.white30,
                                icon: const Icon(Icons.skip_next_rounded,
                                    size: 30),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: AppSpacing.sm),

                      // Repeat + Offline Download pills
                      Row(
                        textDirection: TextDirection.rtl,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          StreamBuilder<LoopMode>(
                            stream: _activePlayer.loopModeStream,
                            builder: (_, snap) {
                              final looping = snap.data == LoopMode.one;
                              return _PlayerPillButton(
                                icon: looping
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                label: looping ? 'تكرار السورة مفعّل' : 'تكرار',
                                gold: gold,
                                isActive: looping,
                                onTap: () => _activePlayer.setLoopMode(
                                    looping ? LoopMode.off : LoopMode.one),
                              );
                            },
                          ),
                          if (_riwaya == QuranRiwaya.hafs) ...[
                            const SizedBox(width: AppSpacing.sm),
                            _PlayerPillButton(
                              icon: isDownloaded
                                  ? Icons.download_done_rounded
                                  : Icons.cloud_download_outlined,
                              label: isDownloaded
                                  ? 'محمّلة'
                                  : 'تحميل للاستماع بدون نت',
                              gold: gold,
                              iconColor: isDownloaded
                                ? const Color(0xFF34D399)
                                : gold,
                            onTap: isDownloaded || isDownloading
                                ? null
                                : () =>
                                    _audioCtrl.downloadSurah(surahNum: surahNum),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              }),
                ],
              ),
            ),
          ),

          // ── Search & Filter Bar ────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم السورة أو رقمها (1 - 114)...',
                      hintTextDirection: TextDirection.rtl,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: ext.cardBorderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color:
                              theme.colorScheme.outline.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                  ),
                  if (_riwaya == QuranRiwaya.hafs) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        ChoiceChip(
                          label: const Text('كل السور (114)'),
                          selected: !_downloadedOnly,
                          selectedColor: accent,
                          labelStyle: TextStyle(
                            color: !_downloadedOnly
                                ? (isDark
                                    ? const Color(0xFF0A0B0D)
                                    : Colors.white)
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setState(() => _downloadedOnly = false),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ChoiceChip(
                          label: const Text('المحمّلة فقط'),
                          selected: _downloadedOnly,
                          selectedColor: accent,
                          labelStyle: TextStyle(
                            color: _downloadedOnly
                                ? (isDark
                                    ? const Color(0xFF0A0B0D)
                                    : Colors.white)
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setState(() => _downloadedOnly = true),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Modern Surah Audio List ────────────────────────────────
          Obx(() {
            final selectedIdx = _riwaya == QuranRiwaya.qaloon
                ? _qaloonSurahIndex
                : _audioCtrl.state.selectedSurahIndex.value;
            final downloadMap = _audioCtrl.state.surahDownloadStatus.value;

            final visible = <int>[];
            for (var i = 0; i < surahs.length; i++) {
              final s = surahs[i];
              final num = i + 1;
              if (_downloadedOnly && !(downloadMap[num] ?? false)) continue;
              if (_query.isEmpty ||
                  s.arabicName.contains(_query) ||
                  s.englishName.toLowerCase().contains(_query.toLowerCase()) ||
                  num.toString() == _query) {
                visible.add(i);
              }
            }

            if (visible.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    _downloadedOnly
                        ? 'لا توجد سور محمّلة بعد'
                        : 'لم يتم العثور على سورة مطابقة',
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              );
            }

            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              sliver: SliverList.separated(
                itemCount: visible.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, idx) {
                  final i = visible[idx];
                  final surah = surahs[i];
                  final surahNumber = i + 1;
                  final isSelected = i == selectedIdx;
                  final isDownloaded = _riwaya == QuranRiwaya.hafs &&
                      (downloadMap[surahNumber] ?? false);

                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => _playSurahByIndex(i),
                      borderRadius: BorderRadius.circular(16),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : (isDark
                                    ? ext.cardBorderColor
                                    : accent.withValues(alpha: 0.16)),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                          gradient: isSelected
                              ? LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    theme.colorScheme.surface,
                                    accent.withValues(
                                        alpha: isDark ? 0.14 : 0.08),
                                  ],
                                )
                              : null,
                        ),
                        child: Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accent
                                    : accent.withValues(
                                        alpha: isDark ? 0.16 : 0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$surahNumber',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isSelected
                                      ? (isDark
                                          ? const Color(0xFF0A0B0D)
                                          : Colors.white)
                                      : accent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    surah.arabicName.startsWith('سورة') ||
                                            surah.arabicName.startsWith('سُورَة')
                                        ? surah.arabicName
                                        : 'سورة ${surah.arabicName}',
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.right,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontFamily: selectedUiFont,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? accent : null,
                                    ),
                                  ),
                                  Text(
                                    '${_revelationLabel(i)} • ${surah.ayahs.length} آية',
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.right,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: isDownloaded ? 'محمّلة' : 'تحميل',
                              visualDensity: VisualDensity.compact,
                              onPressed: isDownloaded
                                  ? null
                                  : () => _audioCtrl.downloadSurah(
                                      surahNum: surahNumber),
                              icon: Icon(
                                isDownloaded
                                    ? Icons.download_done_rounded
                                    : Icons.cloud_download_outlined,
                                size: 20,
                                color: isDownloaded
                                    ? const Color(0xFF10B981)
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.55),
                              ),
                            ),
                            IconButton(
                              tooltip: 'تشغيل',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _playSurahByIndex(i),
                              icon: Icon(
                                isSelected
                                    ? Icons.graphic_eq_rounded
                                    : Icons.play_circle_filled_rounded,
                                size: 26,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PlayerPillButton extends StatelessWidget {
  const _PlayerPillButton({
    required this.icon,
    required this.label,
    required this.gold,
    this.iconColor,
    this.isActive = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color gold;
  final Color? iconColor;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? const Color(0xFF0F3D3A) : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? gold : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: gold.withValues(alpha: isActive ? 0.9 : 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? fg : (iconColor ?? gold),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: fg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
