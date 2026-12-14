import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_library/quran_library.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/quran_fonts_service.dart';
import '../../data/quran_pin_service.dart';

enum _FahresTab { surahs, juzs, hizbs }

class QuranFahresSheet extends ConsumerStatefulWidget {
  const QuranFahresSheet({super.key, required this.currentPage});

  final int currentPage;

  @override
  ConsumerState<QuranFahresSheet> createState() => _QuranFahresSheetState();
}

class _QuranFahresSheetState extends ConsumerState<QuranFahresSheet> {
  final _searchCtrl = TextEditingController();
  final _pageCtrl = TextEditingController();
  _FahresTab _tab = _FahresTab.surahs;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _jumpToPageNumber() {
    final p = int.tryParse(_pageCtrl.text.trim());
    if (p == null || p < 1 || p > 604) return;
    Navigator.of(context).pop(p);
  }

  int _juzStartPage(int juz) {
    if (juz <= 1) return 1;
    final stops = QuranLibrary.quranCtrl.quranStops;
    final idx = (juz - 1) * 8 - 1;
    if (idx >= 0 && idx < stops.length) return stops[idx].clamp(1, 604);
    return 1;
  }

  int _hizbStartPage(int hizb) {
    if (hizb <= 1) return 1;
    final stops = QuranLibrary.quranCtrl.quranStops;
    final idx = (hizb - 1) * 4 - 1;
    if (idx >= 0 && idx < stops.length) return stops[idx].clamp(1, 604);
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    const gold = Color(0xFFD4A853);
    final pinnedPage = ref.watch(quranPinnedPageProvider);
    final selectedUiFont = ref.watch(quranUiFontProvider);

    final ctrl = QuranLibrary.quranCtrl;
    final surahs = ctrl.surahs;
    final surahsMeta = ctrl.surahsList;
    final surahsStart = ctrl.surahsStart;
    final juzs = QuranLibrary.allJoz;
    final hizbs = QuranLibrary.allHizb;

    final filteredIndices = <int>[];
    for (var i = 0; i < surahs.length; i++) {
      if (_query.isEmpty ||
          surahs[i].arabicName.contains(_query) ||
          surahs[i].englishName.toLowerCase().contains(_query.toLowerCase()) ||
          surahs[i].surahNumber.toString() == _query) {
        filteredIndices.add(i);
      }
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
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
              AppSpacing.sm,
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
                      'فهرس المصحف',
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),

                // Pinned page quick jump banner
                if (pinnedPage != null) ...[
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(pinnedPage),
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: gold.withValues(alpha: isDark ? 0.16 : 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: gold.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            const Icon(Icons.bookmark_rounded,
                                color: gold, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'الفاصل المثبّت: صفحة $pinnedPage',
                                textDirection: TextDirection.rtl,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              'انتقال',
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Quick Go-To Page bar (1..604)
                Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pageCtrl,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        onSubmitted: (_) => _jumpToPageNumber(),
                        decoration: InputDecoration(
                          hintText: 'انتقال مباشر لرقم الصفحة (1 - 604)...',
                          hintTextDirection: TextDirection.rtl,
                          filled: true,
                          fillColor: theme.scaffoldBackgroundColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: _jumpToPageNumber,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: isDark
                            ? const Color(0xFF0A0B0D)
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('انتقال'),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),

                SegmentedButton<_FahresTab>(
                  segments: const [
                    ButtonSegment(
                      value: _FahresTab.surahs,
                      label: Text('السور (114)'),
                    ),
                    ButtonSegment(
                      value: _FahresTab.juzs,
                      label: Text('الأجزاء (30)'),
                    ),
                    ButtonSegment(
                      value: _FahresTab.hizbs,
                      label: Text('الأحزاب (60)'),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (sel) =>
                      setState(() => _tab = sel.first),
                ),

                if (_tab == _FahresTab.surahs) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _searchCtrl,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم السورة أو رقمها...',
                      hintTextDirection: TextDirection.rtl,
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: theme.scaffoldBackgroundColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          Expanded(
            child: _tab == _FahresTab.surahs
                ? ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: filteredIndices.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.xs + 2),
                    itemBuilder: (_, idx) {
                      final i = filteredIndices[idx];
                      final surah = surahs[i];
                      final startPage =
                          i < surahsStart.length ? surahsStart[i] + 1 : 1;
                      final endPage = surah.endPage ?? startPage;
                      final isCurrent = widget.currentPage >= startPage &&
                          widget.currentPage <= endPage;
                      final ayahsCount = i < surahsMeta.length
                          ? surahsMeta[i].ayahsNumber
                          : surah.ayahs.length;

                      return Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(startPage),
                          borderRadius: BorderRadius.circular(14),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? accent.withValues(
                                      alpha: isDark ? 0.16 : 0.10)
                                  : theme.scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? accent
                                    : theme.colorScheme.outline
                                        .withValues(alpha: 0.14),
                              ),
                            ),
                            child: Row(
                              textDirection: TextDirection.rtl,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${surah.surahNumber}',
                                    style: TextStyle(
                                      color: accent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        surah.arabicName.startsWith('سورة') ||
                                                surah.arabicName
                                                    .startsWith('سُورَة')
                                            ? surah.arabicName
                                            : 'سورة ${surah.arabicName}',
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontFamily: selectedUiFont,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '$ayahsCount آية • ص $startPage',
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.right,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isCurrent)
                                  Icon(Icons.menu_book_rounded,
                                      color: accent, size: 18),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : GridView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _tab == _FahresTab.juzs ? 2 : 3,
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.sm,
                      childAspectRatio: _tab == _FahresTab.juzs ? 2.4 : 1.8,
                    ),
                    itemCount:
                        _tab == _FahresTab.juzs ? juzs.length : hizbs.length,
                    itemBuilder: (_, i) {
                      final num = i + 1;
                      final title =
                          _tab == _FahresTab.juzs ? juzs[i] : hizbs[i];
                      final targetPage = _tab == _FahresTab.juzs
                          ? _juzStartPage(num)
                          : _hizbStartPage(num);

                      return Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(targetPage),
                          borderRadius: BorderRadius.circular(14),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  title,
                                  textDirection: TextDirection.rtl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'ص $targetPage',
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
