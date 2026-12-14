import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_library/quran_library.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/quran_fonts_service.dart';

class QuranTafsirSheet extends ConsumerStatefulWidget {
  const QuranTafsirSheet({
    super.key,
    required this.initialAyah,
    required this.isDark,
  });

  final AyahModel initialAyah;
  final bool isDark;

  static Future<void> show(
    BuildContext context, {
    required AyahModel ayah,
    required bool isDark,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuranTafsirSheet(
        initialAyah: ayah,
        isDark: isDark,
      ),
    );
  }

  @override
  ConsumerState<QuranTafsirSheet> createState() => _QuranTafsirSheetState();
}

class _QuranTafsirSheetState extends ConsumerState<QuranTafsirSheet> {
  late AyahModel _currentAyah;
  bool _isLoading = true;
  bool _isDownloadingSource = false;
  double _downloadProgress = 0;
  String? _errorMessage;
  String _tafsirBody = '';
  double _fontSize = 17.0;
  String? _toastMessage;
  Timer? _toastTimer;

  TafsirCtrl get _tafsirCtrl => TafsirCtrl.instance;
  QuranCtrl get _quranCtrl => QuranLibrary.quranCtrl;

  @override
  void initState() {
    super.initState();
    _currentAyah = widget.initialAyah;
    final savedSize = _tafsirCtrl.fontSizeArabic.value;
    if (savedSize >= 13 && savedSize <= 30) {
      _fontSize = savedSize;
    }
    _initAndLoad();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_tafsirCtrl.tafsirAndTranslationsItems.isEmpty) {
        await _tafsirCtrl.initTafsir();
      }
      await _loadCurrentAyahTafsir();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل التفسير حالياً. تأكد من الاتصال بالإنترنت.';
      });
    }
  }

  Future<void> _loadCurrentAyahTafsir() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String rawText = '';

      if (_tafsirCtrl.isTafsir.value) {
        var rows = await _tafsirCtrl.fetchTafsirAyah(_currentAyah.ayahUQNumber);
        if (rows.isEmpty) {
          await _tafsirCtrl.fetchData(_currentAyah.page);
          rows = _tafsirCtrl.tafseerList
              .where((t) => t.id == _currentAyah.ayahUQNumber)
              .toList();
        }
        if (rows.isNotEmpty) {
          rawText = rows.first.tafsirText;
        }
      } else {
        if (_tafsirCtrl.translationList.isEmpty) {
          await _tafsirCtrl.fetchTranslate();
        }
        final surahNum = _currentAyah.surahNumber ??
            _quranCtrl
                .getSurahDataByAyahUQ(_currentAyah.ayahUQNumber)
                .surahNumber;
        final translation = _tafsirCtrl.getTranslationForAyah(
          surahNum,
          _currentAyah.ayahNumber,
        );
        rawText = translation?.text ?? '';
      }

      if (!mounted) return;
      setState(() {
        _tafsirBody = _cleanTafsirText(rawText);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'تعذر جلب التفسير لهذه الآية. تحقق من تحميل التفسير أو اتصالك بالإنترنت.';
      });
    }
  }

  String _cleanTafsirText(String raw) {
    if (raw.trim().isEmpty) return '';
    var text = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return text;
  }

  Future<void> _selectSource(int index) async {
    if (_isDownloadingSource) return;
    final items = _tafsirCtrl.tafsirAndTranslationsItems;
    if (index < 0 || index >= items.length) return;

    final item = items[index];
    final isDownloaded =
        _tafsirCtrl.tafsirDownloadStatus.value[index] ?? item.isTranslation;

    if (!isDownloaded && !item.isTranslation) {
      setState(() {
        _isDownloadingSource = true;
        _downloadProgress = 0;
        _errorMessage = null;
      });
      final progressSub = _tafsirCtrl.progress.listen((val) {
        if (mounted) {
          setState(() => _downloadProgress = val.clamp(0.0, 1.0));
        }
      });
      try {
        await _tafsirCtrl.tafsirDownload(index);
      } catch (_) {
        if (mounted) {
          setState(() {
            _isDownloadingSource = false;
            _errorMessage = 'فشل تحميل التفسير. تأكد من اتصالك بالإنترنت.';
          });
        }
        await progressSub.cancel();
        return;
      }
      await progressSub.cancel();
      if (mounted) {
        setState(() => _isDownloadingSource = false);
      }
    }

    await _tafsirCtrl.handleRadioValueChanged(
      index,
      pageNumber: _currentAyah.page,
    );
    await _loadCurrentAyahTafsir();
  }

  void _stepAyah(int delta) {
    final all = _quranCtrl.state.allAyahs;
    if (all.isEmpty) return;
    final idx =
        all.indexWhere((a) => a.ayahUQNumber == _currentAyah.ayahUQNumber);
    if (idx < 0) return;
    final nextIdx = idx + delta;
    if (nextIdx < 0 || nextIdx >= all.length) return;
    setState(() {
      _currentAyah = all[nextIdx];
    });
    _loadCurrentAyahTafsir();
  }

  void _changeFontSize(double delta) {
    final next = (_fontSize + delta).clamp(13.0, 28.0);
    setState(() => _fontSize = next);
    _tafsirCtrl.fontSizeArabic.value = next;
  }

  Future<void> _copyAll() async {
    final surahName = _quranCtrl
        .getSurahDataByAyahUQ(_currentAyah.ayahUQNumber)
        .arabicName;
    final content = StringBuffer()
      ..writeln('﴿ ${_currentAyah.text} ﴾')
      ..writeln('[$surahName - آية ${_currentAyah.ayahNumber}]')
      ..writeln();
    if (_tafsirBody.isNotEmpty) {
      final selectedIdx = _tafsirCtrl.radioValue.value;
      final items = _tafsirCtrl.tafsirAndTranslationsItems;
      final sourceName = (selectedIdx >= 0 && selectedIdx < items.length)
          ? items[selectedIdx].name
          : 'التفسير';
      content.writeln('$sourceName:');
      content.writeln(_tafsirBody);
    }
    await Clipboard.setData(ClipboardData(text: content.toString().trim()));
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() => _toastMessage = 'تم نسخ الآية والتفسير');
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    final selectedUiFont = ref.watch(quranUiFontProvider);
    final surahData =
        _quranCtrl.getSurahDataByAyahUQ(_currentAyah.ayahUQNumber);
    final items = _tafsirCtrl.tafsirAndTranslationsItems;
    final selectedSourceIdx = _tafsirCtrl.radioValue.value;

    final allAyahs = _quranCtrl.state.allAyahs;
    final currentIdx = allAyahs
        .indexWhere((a) => a.ayahUQNumber == _currentAyah.ayahUQNumber);
    final hasPrev = currentIdx > 0;
    final hasNext = currentIdx >= 0 && currentIdx < allAyahs.length - 1;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: BoxDecoration(
              color: bg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(
                  color: accent.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
            ),
            child: Column(
              children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surahData.arabicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: selectedUiFont,
                            color: textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'آية ${_currentAyah.ayahNumber} • صفحة ${_currentAyah.page}',
                          style: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Font size controls
                  _HeaderIconButton(
                    icon: Icons.text_decrease_rounded,
                    tooltip: 'تصغير الخط',
                    color: textPrimary,
                    surface: surface,
                    onTap: () => _changeFontSize(-1.5),
                  ),
                  const SizedBox(width: 6),
                  _HeaderIconButton(
                    icon: Icons.text_increase_rounded,
                    tooltip: 'تكبير الخط',
                    color: textPrimary,
                    surface: surface,
                    onTap: () => _changeFontSize(1.5),
                  ),
                  const SizedBox(width: 6),
                  _HeaderIconButton(
                    icon: Icons.copy_rounded,
                    tooltip: 'نسخ',
                    color: accent,
                    surface: surface,
                    onTap: _copyAll,
                  ),
                  const SizedBox(width: 6),
                  _HeaderIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'إغلاق',
                    color: textSecondary,
                    surface: surface,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Tafsir / Translation sources strip
            if (items.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, index) {
                    final item = items[index];
                    final isSelected = index == selectedSourceIdx;
                    final isDownloaded =
                        _tafsirCtrl.tafsirDownloadStatus.value[index] ??
                            item.isTranslation;

                    return GestureDetector(
                      onTap: () => _selectSource(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? primary.withValues(alpha: isDark ? 0.22 : 1.0)
                              : surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : accent.withValues(alpha: 0.25),
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isDownloaded && !item.isTranslation) ...[
                              Icon(
                                Icons.cloud_download_outlined,
                                size: 14,
                                color: isSelected
                                    ? (isDark ? accent : Colors.white)
                                    : textSecondary,
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              item.name,
                              style: TextStyle(
                                fontFamily: AppTypography.uiFontClassic,
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? (isDark ? accent : Colors.white)
                                    : textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            if (_isDownloadingSource)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: _downloadProgress > 0 ? _downloadProgress : null,
                      backgroundColor: surface,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'جاري تحميل التفسير... ${(_downloadProgress * 100).toInt()}%',
                      style: TextStyle(color: textSecondary, fontSize: 11.5),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 10),

            // Ayah + Tafsir scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Ayah Banner Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.25 : 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            '﴿ ${_currentAyah.text} ﴾',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: selectedUiFont,
                              color: textPrimary,
                              fontSize: (_fontSize + 3).clamp(18.0, 30.0),
                              height: 1.9,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${surahData.arabicName} • الآية ${_currentAyah.ayahNumber}',
                              style: TextStyle(
                                color: accent,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Tafsir Body Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      child: _buildTafsirBody(
                        primary: primary,
                        accent: accent,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Prev / Next Ayah navigation
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                10 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: surface,
                border: Border(
                  top: BorderSide(color: accent.withValues(alpha: 0.25)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasPrev ? () => _stepAyah(-1) : null,
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      label: const Text('الآية السابقة'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primary,
                        side: BorderSide(
                          color: hasPrev
                              ? accent.withValues(alpha: 0.5)
                              : textSecondary.withValues(alpha: 0.2),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${_currentAyah.ayahNumber}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: hasNext ? () => _stepAyah(1) : null,
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      label: const Text('الآية التالية'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor:
                            isDark ? AppColors.modernBackground : Colors.white,
                        disabledBackgroundColor:
                            textSecondary.withValues(alpha: 0.15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
          ),
          if (_toastMessage != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: 74 + MediaQuery.of(context).padding.bottom,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.modernSurface
                          : AppColors.classicPrimary,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.7),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: accent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _toastMessage!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTafsirBody({
    required Color primary,
    required Color accent,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    if (_isLoading || _isDownloadingSource) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: CircularProgressIndicator(color: accent),
        ),
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Icon(Icons.info_outline_rounded, color: accent, size: 34),
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _initAndLoad,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('إعادة المحاولة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_tafsirBody.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(Icons.menu_book_outlined, color: textSecondary, size: 32),
            const SizedBox(height: 8),
            Text(
              'لا يوجد نص متاح لهذه الآية في المصدر المحدد.\nجرّب اختيار تفسير آخر من الأعلى.',
              textAlign: TextAlign.center,
              style: TextStyle(color: textSecondary, fontSize: 14, height: 1.6),
            ),
          ],
        ),
      );
    }

    return SelectableText(
      _tafsirBody,
      textAlign: TextAlign.justify,
      style: TextStyle(
        fontFamily: AppTypography.uiFontClassic,
        color: textPrimary,
        fontSize: _fontSize,
        height: 1.85,
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.surface,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final Color surface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
