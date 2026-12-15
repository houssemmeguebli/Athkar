import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme_extension.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../data/models/dhikr_item.dart';
import '../../utils/dhikr_category_meta.dart';
import 'geometric_pattern_painter.dart';

/// "Dhikr of the day": one short dhikr from the library, rotated daily.
class DailyDhikrCard extends StatelessWidget {
  const DailyDhikrCard({super.key, required this.item});

  final DhikrItem item;

  /// Picks a stable dhikr for [date] from [items], preferring short texts
  /// that read well on a card. Returns null when there is nothing to show.
  static DhikrItem? pickFor(List<DhikrItem> items, DateTime date) {
    final pool = items.where((d) => !d.isCustom).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (pool.isEmpty) return null;
    final short = pool.where((d) => d.arabic.trim().length <= 160).toList();
    final source = short.isNotEmpty ? short : pool;
    final dayIndex =
        DateTime(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime(date.year)).inDays +
        date.year * 366;
    return source[dayIndex % source.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final meta = DhikrCategoryMeta.of(item.category);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? ext.cardBorderColor : gold.withValues(alpha: 0.45),
        ),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            theme.colorScheme.surface,
            Color.lerp(theme.colorScheme.surface, gold, isDark ? 0.06 : 0.10)!,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              left: -30,
              bottom: -30,
              child: CustomPaint(
                size: const Size(130, 130),
                painter: GeometricPatternPainter(
                  color: gold.withValues(alpha: isDark ? 0.10 : 0.18),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.homeDailyDhikrTitle,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: accent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          meta.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'نسخ',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _copy(context),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.arabic.trim(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicFont,
                      fontSize: 21,
                      height: 1.9,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (item.repeat > 1)
                              _Pill(
                                icon: Icons.repeat_rounded,
                                label:
                                    '${item.repeat} ${AppStrings.repeatLabel}',
                                color: gold,
                              ),
                            if (item.source != null &&
                                item.source!.trim().isNotEmpty)
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 150,
                                ),
                                child: _Pill(
                                  icon: Icons.bookmark_rounded,
                                  label: item.source!.trim(),
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.fullscreen, extra: item),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? AppColors.modernOnPrimary
                              : AppColors.classicOnPrimary,
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text(AppStrings.homeDailyDhikrStart),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: item.arabic.trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم النسخ', textDirection: TextDirection.rtl),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
