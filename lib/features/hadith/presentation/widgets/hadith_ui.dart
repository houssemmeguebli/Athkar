import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Colors for the hadith screens, for the classic (light) and modern (dark)
/// themes.
class HadithPalette {
  HadithPalette._(this.isDark)
    : bg = isDark ? AppColors.modernBackground : AppColors.classicSurface,
      surface = isDark ? AppColors.modernSurface : Colors.white,
      primary = isDark ? AppColors.modernPrimary : AppColors.classicPrimary,
      accent = isDark ? AppColors.modernAccent : AppColors.classicAccent,
      text = isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface,
      subtle = isDark ? AppColors.modernSubtle : AppColors.classicSubtle,
      border = isDark
          ? AppColors.modernCardBorder
          : AppColors.classicAccent.withValues(alpha: 0.28),
      hero = isDark ? AppColors.modernSurface : AppColors.classicBackground,
      onPrimary = isDark
          ? AppColors.modernOnPrimary
          : AppColors.classicOnPrimary,
      uiFont = isDark
          ? AppTypography.uiFontModern
          : AppTypography.uiFontClassic;

  factory HadithPalette.of(BuildContext context) =>
      HadithPalette._(Theme.of(context).brightness == Brightness.dark);

  final bool isDark;
  final Color bg,
      surface,
      primary,
      accent,
      text,
      subtle,
      border,
      hero,
      onPrimary;
  final String uiFont;

  static const sahih = Color(0xFF1B8A5A);
  static const hasan = Color(0xFF2B7A9B);
  static const daif = Color(0xFFC2410C);
  static const mixed = Color(0xFFD97706);

  /// Color for a grade text such as "صحيح" or "حسن لغيره".
  static Color gradeColor(String grade) {
    if (grade.contains('ضعيف')) return daif;
    if (grade.contains('حسن')) return hasan;
    if (grade.contains('صحيح') || grade.contains('متفق')) return sahih;
    return mixed;
  }

  BoxDecoration card({double radius = 18, Color? color}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

/// Small rounded label, used for grade, source and counts.
class HadithPill extends StatelessWidget {
  const HadithPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: filled ? Colors.white : color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: filled ? Colors.white : color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HadithSectionTitle extends StatelessWidget {
  const HadithSectionTitle(this.title, {super.key, this.trailing, this.icon});

  final String title;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: p.accent),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: p.text,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// The hadith text itself, in Amiri.
class HadithMatn extends StatelessWidget {
  const HadithMatn(this.text, {super.key, this.fontSize = 21, this.color});

  final String text;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return SelectableText(
      text,
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontFamily: AppTypography.arabicFont,
        color: color ?? p.text,
        fontSize: fontSize,
        height: 1.9,
      ),
    );
  }
}

/// Loading, error and retry states shared by the hadith screens.
class HadithStateView extends StatelessWidget {
  const HadithStateView.loading({super.key, this.label = 'جاري التحميل...'})
    : error = null,
      onRetry = null;

  const HadithStateView.error({
    super.key,
    required String this.error,
    required this.onRetry,
  }) : label = '';

  final String label;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error == null) ...[
              CircularProgressIndicator(color: p.accent),
              const SizedBox(height: 14),
              Text(label, style: TextStyle(color: p.subtle)),
            ] else ...[
              Icon(Icons.cloud_off_rounded, color: p.accent, size: 42),
              const SizedBox(height: 12),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.text, fontSize: 14.5),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> copyHadith(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الحديث'),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Icon for a HadeethEnc topic, picked from its Arabic title.
IconData topicIcon(String title) {
  if (title.contains('القرآن')) return Icons.auto_stories_rounded;
  if (title.contains('الحديث')) return Icons.format_quote_rounded;
  if (title.contains('العقيدة')) return Icons.brightness_5_rounded;
  if (title.contains('الفقه')) return Icons.balance_rounded;
  if (title.contains('الفضائل') || title.contains('الآداب')) {
    return Icons.volunteer_activism_rounded;
  }
  if (title.contains('الدعوة')) return Icons.campaign_rounded;
  if (title.contains('السيرة') || title.contains('التاريخ')) {
    return Icons.history_edu_rounded;
  }
  return Icons.menu_book_rounded;
}
