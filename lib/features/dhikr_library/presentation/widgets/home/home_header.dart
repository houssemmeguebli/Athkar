import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme_extension.dart';
import '../../../../../core/utils/hijri_date.dart';

/// Greeting header: salam + time-of-day greeting, Hijri date and a settings
/// shortcut, followed by the page title.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.isDaytime});

  final bool isDaytime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final now = DateTime.now();
    final hijri = HijriDate.fromGregorian(now);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);

    final periodColor = isDaytime
        ? const Color(0xFFF59E0B)
        : const Color(0xFF818CF8);
    final periodFg = isDaytime
        ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309))
        : (isDark ? const Color(0xFFC7D2FE) : const Color(0xFF4338CA));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: periodColor.withValues(alpha: isDark ? 0.18 : 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isDaytime ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                color: periodFg,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppStrings.homeSalam} · '
                    '${isDaytime ? AppStrings.homeGreetingMorning : AppStrings.homeGreetingEvening}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: periodFg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${HijriDate.weekdayOf(now)} · ${hijri.formatted}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            _CircleAction(
              icon: Icons.settings_rounded,
              tooltip: AppStrings.navSettings,
              borderColor: isDark
                  ? ext.cardBorderColor
                  : AppColors.classicAccent.withValues(alpha: 0.4),
              onTap: () => context.go(AppRoutes.settings),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md + 4),
        Text(
          AppStrings.libraryTitle,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.librarySubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.tooltip,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.surface,
        shape: CircleBorder(side: BorderSide(color: borderColor)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 20,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ),
      ),
    );
  }
}

/// Section heading used across the home page, with optional trailing text.
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

/// Closing card with a Quranic verse about remembrance.
class HomeVerseCard extends StatelessWidget {
  const HomeVerseCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? ext.cardBorderColor : gold.withValues(alpha: 0.35),
        ),
        color: gold.withValues(alpha: isDark ? 0.05 : 0.08),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Divider(color: gold.withValues(alpha: 0.35))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Icon(Icons.star_rounded, size: 16, color: gold),
              ),
              Expanded(child: Divider(color: gold.withValues(alpha: 0.35))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '﴿ ${AppStrings.homeVerse} ﴾',
            textAlign: TextAlign.center,
            style: theme.textTheme.displayMedium?.copyWith(
              fontSize: 24,
              height: 1.8,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.homeVerseRef,
            style: theme.textTheme.bodySmall?.copyWith(
              color: gold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
