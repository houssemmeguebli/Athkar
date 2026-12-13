import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/tasbih_preset.dart';

class TasbihWidgetCard extends StatelessWidget {
  const TasbihWidgetCard({
    super.key,
    required this.preset,
    required this.isSelected,
    required this.onSelect,
    required this.onIncrement,
    required this.onReset,
    this.onDelete,
  });

  final TasbihPreset preset;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onIncrement;
  final VoidCallback onReset;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>()!;
    final isDark = theme.brightness == Brightness.dark;
    final completed = preset.isCompleted;

    final accent = completed
        ? const Color(0xFF10B981)
        : (isDark ? AppColors.modernAccent : AppColors.classicPrimary);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? accent
                  : (isDark
                      ? ext.cardBorderColor
                      : accent.withValues(alpha: 0.16)),
              width: isSelected ? 1.6 : 1.0,
            ),
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      theme.colorScheme.surface,
                      accent.withValues(alpha: isDark ? 0.12 : 0.08),
                    ],
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.24)
                    : accent.withValues(alpha: isSelected ? 0.10 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 4,
                  ),
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      // Mini circular progress indicator
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: preset.progress,
                              strokeWidth: 3.5,
                              backgroundColor: accent.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                            if (completed)
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: accent,
                              )
                            else
                              Text(
                                '${preset.count}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: accent,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),

                      // Phrase + target / cycles
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              preset.phrase,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontFamily: AppTypography.arabicFont,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              textDirection: TextDirection.rtl,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    preset.hasTarget
                                        ? '${preset.count} / ${preset.target}'
                                        : '${preset.count} × ∞',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (preset.cycles > 0) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '• ${preset.cycles} دورة',
                                    textDirection: TextDirection.rtl,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: AppSpacing.sm),

                      // Quick actions: reset / delete / +1 tap
                      if (preset.count > 0)
                        IconButton(
                          tooltip: 'إعادة',
                          visualDensity: VisualDensity.compact,
                          onPressed: onReset,
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      if (onDelete != null)
                        IconButton(
                          tooltip: 'حذف',
                          visualDensity: VisualDensity.compact,
                          onPressed: onDelete,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Colors.red.withValues(alpha: 0.75),
                          ),
                        ),
                      FilledButton(
                        onPressed: onIncrement,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? const Color(0xFF0A0B0D)
                              : Colors.white,
                          minimumSize: const Size(44, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '+1',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                // Smooth linear progress indicator
                LinearProgressIndicator(
                  value: preset.progress,
                  minHeight: 3,
                  backgroundColor: accent.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
