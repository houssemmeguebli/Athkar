import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:quran_library/quran_library.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/quran_fonts_service.dart';

class QuranFontsSheet extends ConsumerStatefulWidget {
  const QuranFontsSheet({super.key});

  @override
  ConsumerState<QuranFontsSheet> createState() => _QuranFontsSheetState();
}

class _QuranFontsSheetState extends ConsumerState<QuranFontsSheet> {
  String? _downloadingId;
  double _extraProgress = 0.0;

  QuranCtrl get _ctrl => QuranLibrary.quranCtrl;

  Future<void> _selectMushafFont(int index) async {
    if (index == 1 && !_ctrl.state.isDownloadedV2Fonts.value) {
      await _ctrl.downloadAllFontsZipFile(1);
      if (!_ctrl.state.isDownloadedV2Fonts.value) return;
    }
    _ctrl.state.fontsSelected.value = index;
    await GetStorage().write('fontsSelected', index);
    if (index == 1) {
      final pageIdx =
          (_ctrl.state.currentPageNumber.value - 1).clamp(0, 603);
      await _ctrl.prepareFonts(pageIdx);
    }
    _ctrl.update(['_pageViewBuild']);
    _ctrl.update();
    Get.forceAppUpdate();
    if (mounted) setState(() {});
  }

  Future<void> _handleExtraFontTap(DownloadableFontOption option) async {
    if (QuranFontsService.isDownloaded(option)) {
      await QuranFontsService.selectUiFont(ref, option);
      if (mounted) setState(() {});
      return;
    }

    if (_downloadingId != null) return;
    setState(() {
      _downloadingId = option.id;
      _extraProgress = 0.0;
    });

    try {
      await QuranFontsService.downloadAndSave(
        option,
        onProgress: (p) {
          if (mounted) setState(() => _extraProgress = p);
        },
      );
      await QuranFontsService.selectUiFont(ref, option);
      if (mounted) {
        setState(() => _downloadingId = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _downloadingId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تحميل الخط، يرجى التحقق من اتصال الإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final selectedUiFont = ref.watch(quranUiFontProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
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
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Row(
              textDirection: TextDirection.rtl,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'خطوط القرآن الكريم',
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
          ),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                Text(
                  'خطوط صفحات المصحف',
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                Obx(() {
                  final selectedMushaf = _ctrl.state.fontsSelected.value;
                  final v2Saved = _ctrl.state.isDownloadedV2Fonts.value;
                  final v2Downloading = _ctrl.state.isDownloadingFonts.value ||
                      _ctrl.state.isPreparingDownload.value;
                  final v2Progress =
                      (_ctrl.state.fontsDownloadProgress.value / 100)
                          .clamp(0.0, 1.0);

                  return Column(
                    children: [
                      _FontOptionTile(
                        title: 'خط حفص العثماني (الأساسي)',
                        subtitle: 'مدمج ويعمل بدون إنترنت',
                        previewFontFamily: 'hafs',
                        previewPackage: 'quran_library',
                        isSelected: selectedMushaf == 0,
                        isSaved: true,
                        isDownloading: false,
                        progress: 0,
                        accent: accent,
                        onTap: () => _selectMushafFont(0),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _FontOptionTile(
                        title: 'خط مصحف المدينة المنورة (V2)',
                        subtitle: v2Saved
                            ? 'تم التحميل • محفوظ على الجهاز'
                            : 'يُحمّل مرة واحدة ويُحفظ دائماً',
                        previewFontFamily: 'hafs',
                        previewPackage: 'quran_library',
                        isSelected: selectedMushaf == 1,
                        isSaved: v2Saved,
                        isDownloading: v2Downloading,
                        progress: v2Progress,
                        accent: accent,
                        onTap: v2Downloading ? null : () => _selectMushafFont(1),
                      ),
                    ],
                  );
                }),

                const SizedBox(height: AppSpacing.lg),
                Text(
                  'خطوط العرض الإضافية (تُحفظ بعد التحميل)',
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                ...QuranFontsService.extraFonts.map((opt) {
                  final saved = QuranFontsService.isDownloaded(opt);
                  final isDownloading = _downloadingId == opt.id;
                  final isSelected = selectedUiFont == opt.fontFamily;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _FontOptionTile(
                      title: opt.title,
                      subtitle: saved
                          ? '${opt.subtitle} • محفوظ'
                          : '${opt.subtitle} • يُحمّل مرة واحدة',
                      previewFontFamily: saved ? opt.fontFamily : 'Amiri',
                      isSelected: isSelected,
                      isSaved: saved,
                      isDownloading: isDownloading,
                      progress: _extraProgress,
                      accent: accent,
                      onTap: isDownloading
                          ? null
                          : () => _handleExtraFontTap(opt),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FontOptionTile extends StatelessWidget {
  const _FontOptionTile({
    required this.title,
    required this.subtitle,
    required this.previewFontFamily,
    this.previewPackage,
    required this.isSelected,
    required this.isSaved,
    required this.isDownloading,
    required this.progress,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String previewFontFamily;
  final String? previewPackage;
  final bool isSelected;
  final bool isSaved;
  final bool isDownloading;
  final double progress;
  final Color accent;
  final VoidCallback? onTap;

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
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: isDark ? 0.16 : 0.10)
                : theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? accent
                  : theme.colorScheme.outline.withValues(alpha: 0.2),
              width: isSelected ? 1.5 : 1.0,
            ),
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
                          title,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (isDownloading)
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        value: progress > 0 ? progress : null,
                        color: accent,
                      ),
                    )
                  else if (isSelected)
                    Icon(Icons.check_circle_rounded, color: accent, size: 24)
                  else if (isSaved)
                    const Icon(Icons.download_done_rounded,
                        color: Color(0xFF10B981), size: 22)
                  else
                    Icon(Icons.cloud_download_outlined,
                        color: accent, size: 22),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: previewFontFamily,
                    package: previewPackage,
                    fontSize: 20,
                    height: 1.6,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (isDownloading) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress > 0 ? progress : null,
                    minHeight: 4,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.15),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
