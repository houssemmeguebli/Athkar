import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_library/quran_library.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../data/quran_fonts_service.dart';
import '../../data/quran_pin_service.dart';
import '../../data/quran_riwaya_service.dart';
import 'qaloon_reader_screen.dart';
import 'quran_audio_screen.dart';
import '../widgets/quran_fonts_sheet.dart';
import '../../../hifz/presentation/screens/hifz_home_screen.dart';

enum _QuranIndexTab { surahs, juzs, hizbs }

class QuranHubScreen extends ConsumerStatefulWidget {
  const QuranHubScreen({super.key});

  @override
  ConsumerState<QuranHubScreen> createState() => _QuranHubScreenState();
}

class _QuranHubScreenState extends ConsumerState<QuranHubScreen> {
  final _searchCtrl = TextEditingController();
  String _surahQuery = '';
  _QuranIndexTab _tab = _QuranIndexTab.surahs;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openReader({int? page}) async {
    final riwaya = ref.read(quranRiwayaProvider);
    if (riwaya == QuranRiwaya.qaloon) {
      // Root navigator: show the reader above the bottom navigation bar.
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => QaloonReaderScreen(initialPage: page),
        ),
      );
    } else {
      await context.push(AppRoutes.quranReader, extra: page);
    }
    if (mounted) setState(() {});
  }

  void _openQuranSearch(bool isDark) {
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

  void _openSurahAudio(bool isDark, {int? initialSurahNumber}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranAudioScreen(
          initialSurahNumber: initialSurahNumber,
        ),
      ),
    );
  }

  void _openHifz() {
    // Root navigator: show the memorization pages above the bottom bar.
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const HifzHomeScreen()),
    );
  }

  void _openFontsDialog(bool isDark) {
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

  String _currentSurahName(int pageNumber) {
    final ctrl = QuranLibrary.quranCtrl;
    if (ctrl.surahs.isEmpty || ctrl.surahsStart.isEmpty) {
      return 'الفاتحة';
    }
    var matchIndex = 0;
    for (var i = 0; i < ctrl.surahsStart.length; i++) {
      final startPage = ctrl.surahsStart[i] + 1;
      if (startPage <= pageNumber) {
        matchIndex = i;
      } else {
        break;
      }
    }
    if (matchIndex < ctrl.surahs.length) {
      return ctrl.surahs[matchIndex].arabicName;
    }
    return 'الفاتحة';
  }

  String _revelationLabel(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('meccan') || lower.contains('makki')) return 'مكية';
    if (lower.contains('medinan') || lower.contains('madani')) return 'مدنية';
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final selectedUiFont = ref.watch(quranUiFontProvider);
    final selectedRiwaya = ref.watch(quranRiwayaProvider);

    final ctrl = QuranLibrary.quranCtrl;
    final currentPage = QuranLibrary().currentPageNumber.clamp(1, 604);
    final readingProgress = (currentPage / 604).clamp(0.0, 1.0);
    final currentSurah = _currentSurahName(currentPage);

    QuranLibrary().clearCache('usedBookmarks');
    final bookmarks = QuranLibrary().usedBookmarks;
    final pinnedPage = ref.watch(quranPinnedPageProvider);

    final surahs = ctrl.surahs;
    final surahsMeta = ctrl.surahsList;
    final surahsStart = ctrl.surahsStart;

    final q = _surahQuery.trim();
    final filteredIndices = <int>[];
    for (var i = 0; i < surahs.length; i++) {
      if (q.isEmpty ||
          surahs[i].arabicName.contains(q) ||
          surahs[i].englishName.toLowerCase().contains(q.toLowerCase()) ||
          surahs[i].surahNumber.toString() == q) {
        filteredIndices.add(i);
      }
    }

    final juzs = QuranLibrary.allJoz;
    final hizbs = QuranLibrary.allHizb;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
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
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                AppStrings.quranTitle,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppStrings.quranSubtitle,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.62),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(
                                        alpha: isDark ? 0.14 : 0.08),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.30),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    textDirection: TextDirection.rtl,
                                    children: [
                                      for (final r in QuranRiwaya.values)
                                        GestureDetector(
                                          onTap: () => ref
                                              .read(
                                                  quranRiwayaProvider.notifier)
                                              .setRiwaya(r),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selectedRiwaya == r
                                                  ? accent
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            child: Text(
                                              r.arabicTitle,
                                              textDirection: TextDirection.rtl,
                                              style: TextStyle(
                                                color: selectedRiwaya == r
                                                    ? (isDark
                                                        ? AppColors
                                                            .modernBackground
                                                        : Colors.white)
                                                    : accent,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: AppStrings.quranSearchTooltip,
                          onPressed: () => _openQuranSearch(isDark),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                accent.withValues(alpha: isDark ? 0.16 : 0.10),
                          ),
                          icon: Icon(Icons.search_rounded, color: accent),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: AppStrings.quranAudioTitle,
                          onPressed: () => _openSurahAudio(isDark),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                accent.withValues(alpha: isDark ? 0.16 : 0.10),
                          ),
                          icon: Icon(Icons.headphones_rounded, color: accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Continue Reading Hero Card ────────────────────
                    _ContinueReadingCard(
                      surahName: currentSurah,
                      fontFamily: selectedUiFont,
                      pageNumber: currentPage,
                      progress: readingProgress,
                      isDark: isDark,
                      onTap: () => _openReader(page: currentPage),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Quick Actions Strip ───────────────────────────
                    Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        Expanded(
                          child: _QuickToolButton(
                            icon: Icons.menu_book_rounded,
                            label: AppStrings.quranOpenMushaf,
                            accent: accent,
                            onTap: () => _openReader(page: currentPage),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _QuickToolButton(
                            icon: Icons.record_voice_over_rounded,
                            label: AppStrings.quranAudioShort,
                            accent: const Color(0xFF0D9488),
                            onTap: () => _openSurahAudio(isDark),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _QuickToolButton(
                            icon: Icons.psychology_rounded,
                            label: AppStrings.quranHifzShort,
                            accent: AppColors.classicAccent,
                            onTap: _openHifz,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _QuickToolButton(
                            icon: Icons.text_fields_rounded,
                            label: AppStrings.quranFontsShort,
                            accent: const Color(0xFFD97706),
                            onTap: () => _openFontsDialog(isDark),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Bookmarks & Pinned Ribbon Strip (when any exist) ───────
            if (pinnedPage != null || bookmarks.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md),
                        child: Text(
                          AppStrings.quranBookmarksTitle,
                          textDirection: TextDirection.rtl,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md),
                          children: [
                            if (pinnedPage != null) ...[
                              ActionChip(
                                avatar: const Icon(
                                  Icons.bookmark_rounded,
                                  color: Color(0xFFD4A853),
                                  size: 18,
                                ),
                                label: Text(
                                  'الفاصل المثبّت • ص $pinnedPage',
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                onPressed: () => _openReader(page: pinnedPage),
                              ),
                              if (bookmarks.isNotEmpty)
                                const SizedBox(width: AppSpacing.sm),
                            ],
                            for (var i = 0; i < bookmarks.length; i++) ...[
                              ActionChip(
                                avatar: Icon(
                                  Icons.bookmark_rounded,
                                  color: Color(bookmarks[i].colorCode),
                                  size: 18,
                                ),
                                label: Text(
                                  '${bookmarks[i].name} • آية ${bookmarks[i].ayahNumber} (ص ${bookmarks[i].page})',
                                  textDirection: TextDirection.rtl,
                                ),
                                onPressed: () {
                                  QuranLibrary().jumpToBookmark(bookmarks[i]);
                                  _openReader(page: bookmarks[i].page);
                                },
                              ),
                              if (i < bookmarks.length - 1)
                                const SizedBox(width: AppSpacing.sm),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Segmented Tabs (Surahs / Juzs / Hizbs) ────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<_QuranIndexTab>(
                      segments: const [
                        ButtonSegment(
                          value: _QuranIndexTab.surahs,
                          label: Text('السور (114)'),
                        ),
                        ButtonSegment(
                          value: _QuranIndexTab.juzs,
                          label: Text('الأجزاء (30)'),
                        ),
                        ButtonSegment(
                          value: _QuranIndexTab.hizbs,
                          label: Text('الأحزاب (60)'),
                        ),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (sel) =>
                          setState(() => _tab = sel.first),
                    ),
                    if (_tab == _QuranIndexTab.surahs) ...[
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _searchCtrl,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        onChanged: (v) => setState(() => _surahQuery = v),
                        decoration: InputDecoration(
                          hintText: AppStrings.quranSearchSurahHint,
                          hintTextDirection: TextDirection.rtl,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _surahQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _surahQuery = '');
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
                            borderSide: BorderSide(
                              color: ext.cardBorderColor,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: theme.colorScheme.outline
                                  .withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Tab Body ──────────────────────────────────────────────
            if (_tab == _QuranIndexTab.surahs)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                sliver: SliverList.separated(
                  itemCount: filteredIndices.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (_, idx) {
                    final i = filteredIndices[idx];
                    final surah = surahs[i];
                    final meta =
                        i < surahsMeta.length ? surahsMeta[i] : null;
                    final startPage =
                        i < surahsStart.length ? surahsStart[i] + 1 : 1;
                    final ayahsCount =
                        meta?.ayahsNumber ?? surah.ayahs.length;
                    final revType = meta != null
                        ? _revelationLabel(meta.revelationType)
                        : '';

                    return _SurahTile(
                      surahNumber: surah.surahNumber,
                      arabicName: surah.arabicName,
                      fontFamily: selectedUiFont,
                      ayahsCount: ayahsCount,
                      revelationType: revType,
                      startPage: startPage,
                      accent: accent,
                      onTap: () {
                        QuranLibrary().jumpToSurah(surah.surahNumber);
                        _openReader(page: startPage);
                      },
                      onInfoTap: () => QuranLibrary().getSurahInfoBottomSheet(
                        surahNumber: surah.surahNumber,
                        context: context,
                        isDark: isDark,
                      ),
                      onPlayTap: () => _openSurahAudio(
                        isDark,
                        initialSurahNumber: surah.surahNumber,
                      ),
                    );
                  },
                ),
              )
            else if (_tab == _QuranIndexTab.juzs)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 2.35,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final juzNumber = i + 1;
                      return _IndexGridChip(
                        title: juzs[i],
                        subtitle: 'الجزء $juzNumber',
                        accent: accent,
                        onTap: () {
                          QuranLibrary().jumpToJoz(juzNumber);
                          _openReader();
                        },
                      );
                    },
                    childCount: juzs.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 1.8,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final hizbNumber = i + 1;
                      return _IndexGridChip(
                        title: hizbs[i],
                        subtitle: 'حزب $hizbNumber',
                        accent: accent,
                        onTap: () {
                          QuranLibrary().jumpToHizb(hizbNumber);
                          _openReader();
                        },
                      );
                    },
                    childCount: hizbs.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.surahName,
    required this.fontFamily,
    required this.pageNumber,
    required this.progress,
    required this.isDark,
    required this.onTap,
  });

  final String surahName;
  final String fontFamily;
  final int pageNumber;
  final double progress;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradient = isDark
        ? const [Color(0xFF1F2421), Color(0xFF121513)]
        : const [Color(0xFF1A5C57), Color(0xFF0F3D3A)];
    const gold = Color(0xFFD4A853);
    final hasStartedReading = pageNumber > 1;
    final ctaLabel =
        hasStartedReading ? AppStrings.quranContinueReading : 'اقرأ الآن';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: gradient,
            ),
            border: Border.all(
              color: gold.withValues(alpha: 0.45),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient.first.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: gold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'المصحف الشريف',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        color: gold,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          surahName.startsWith('سورة') ||
                                  surahName.startsWith('سُورَة')
                              ? surahName
                              : 'سورة $surahName',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: fontFamily,
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'صفحة $pageNumber من 604',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.rtl,
                      children: [
                        Text(
                          ctaLabel,
                          style: const TextStyle(
                            color: Color(0xFF0F3D3A),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_back_rounded,
                            color: Color(0xFF0F3D3A), size: 16),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: const AlwaysStoppedAnimation<Color>(gold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickToolButton extends StatelessWidget {
  const _QuickToolButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.3 : 0.2),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: accent, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({
    required this.surahNumber,
    required this.arabicName,
    required this.fontFamily,
    required this.ayahsCount,
    required this.revelationType,
    required this.startPage,
    required this.accent,
    required this.onTap,
    required this.onInfoTap,
    required this.onPlayTap,
  });

  final int surahNumber;
  final String arabicName;
  final String fontFamily;
  final int ayahsCount;
  final String revelationType;
  final int startPage;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onInfoTap;
  final VoidCallback onPlayTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? ext.cardBorderColor
                  : accent.withValues(alpha: 0.18),
            ),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                theme.colorScheme.surface,
                accent.withValues(alpha: isDark ? 0.06 : 0.04),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.22)
                    : accent.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: isDark ? 0.24 : 0.16),
                      accent.withValues(alpha: isDark ? 0.10 : 0.06),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.32),
                  ),
                ),
                child: Text(
                  '$surahNumber',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: accent,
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
                      arabicName.startsWith('سورة') ||
                              arabicName.startsWith('سُورَة')
                          ? arabicName
                          : 'سورة $arabicName',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: fontFamily,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      textDirection: TextDirection.rtl,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (revelationType.isNotEmpty)
                          _MetaPill(
                            text: revelationType,
                            color: accent,
                            isDark: isDark,
                          ),
                        _MetaPill(
                          text: '$ayahsCount آية',
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                          isDark: isDark,
                          subtle: true,
                        ),
                        _MetaPill(
                          text: 'ص $startPage',
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                          isDark: isDark,
                          subtle: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'معلومات السورة',
                visualDensity: VisualDensity.compact,
                onPressed: onInfoTap,
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              IconButton(
                tooltip: 'استماع للسورة',
                visualDensity: VisualDensity.compact,
                onPressed: onPlayTap,
                icon: Icon(
                  Icons.play_circle_filled_rounded,
                  size: 26,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.text,
    required this.color,
    required this.isDark,
    this.subtle = false,
  });

  final String text;
  final Color color;
  final bool isDark;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: subtle
            ? color.withValues(alpha: isDark ? 0.12 : 0.08)
            : color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _IndexGridChip extends StatelessWidget {
  const _IndexGridChip({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? ext.cardBorderColor
                  : accent.withValues(alpha: 0.18),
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
                subtitle,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: accent,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
