import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_extension.dart';

/// Colours shared by the Tasbih page; matches the home "حلقة التسبيح" card.
class TasbihPalette {
  const TasbihPalette._({
    required this.isDark,
    required this.green,
    required this.gold,
    required this.card,
    required this.border,
    required this.onSurface,
    required this.muted,
  });

  factory TasbihPalette.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>();
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    return TasbihPalette._(
      isDark: isDark,
      green: isDark ? const Color(0xFF2F8F86) : AppColors.classicPrimary,
      gold: gold,
      card: isDark ? theme.colorScheme.surface : Colors.white,
      border: isDark
          ? (ext?.cardBorderColor ?? AppColors.modernCardBorder)
          : gold.withValues(alpha: 0.30),
      onSurface: theme.colorScheme.onSurface,
      muted: theme.colorScheme.onSurface.withValues(alpha: 0.58),
    );
  }

  final bool isDark;
  final Color green;
  final Color gold;
  final Color card;
  final Color border;
  final Color onSurface;
  final Color muted;

  /// Main accent: teal in the classic theme, gold in the modern one.
  Color get accent => isDark ? gold : green;

  /// Foreground used on the hero gradient.
  Color get onHero =>
      isDark ? AppColors.modernOnSurface : AppColors.classicOnPrimary;

  List<Color> get heroGradient => isDark
      ? const [Color(0xFF1E1F24), AppColors.modernSurface]
      : const [AppColors.classicPrimary, AppColors.classicBackground];
}

/// Rounded card used by every section of the page.
class TasbihCard extends StatelessWidget {
  const TasbihCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
        boxShadow: [
          BoxShadow(
            color: (p.isDark ? Colors.black : p.green).withValues(
              alpha: p.isDark ? 0.28 : 0.07,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class TasbihSectionTitle extends StatelessWidget {
  const TasbihSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: p.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Small pill showing a hadith reference.
class SourceChip extends StatelessWidget {
  const SourceChip({super.key, required this.source, this.color});

  final String source;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    final c = color ?? p.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_rounded, size: 12, color: c),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              source,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats [n] with thousands separators, in Western digits.
String formatCount(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Arabic plural for "day" with a Western-digit number.
String daysLabel(int n) {
  if (n == 1) return 'يوم واحد';
  if (n == 2) return 'يومان';
  if (n >= 3 && n <= 10) return '$n أيام';
  return '$n يوماً';
}
