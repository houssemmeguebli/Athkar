import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme_extension.dart';
import '../../../../tasbih/data/repositories/tasbih_repository.dart';
import '../../../../tasbih/presentation/providers/tasbih_providers.dart';

/// Row of shortcuts to the app's other main sections.
class QuickAccessRow extends ConsumerWidget {
  const QuickAccessRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasbih = ref.watch(tasbihProvider).valueOrNull;
    final todayTasbih =
        tasbih != null &&
            tasbih.todayDateKey == TasbihRepository.currentDateKey()
        ? tasbih.todayCount
        : 0;

    final items = [
      _QuickItem(
        label: AppStrings.homeQuickQuran,
        icon: Icons.auto_stories_rounded,
        color: const Color(0xFF0D9488),
        onTap: () => context.go(AppRoutes.quran),
      ),
      _QuickItem(
        label: AppStrings.homeQuickHadith,
        icon: Icons.format_quote_rounded,
        color: const Color(0xFF8B5CF6),
        onTap: () => context.go(AppRoutes.hadith),
      ),
      _QuickItem(
        label: AppStrings.homeQuickTasbih,
        icon: Icons.adjust_rounded,
        color: const Color(0xFFD4A853),
        badge: todayTasbih > 0 ? '$todayTasbih' : null,
        onTap: () => context.go(AppRoutes.tasbih),
      ),
      _QuickItem(
        label: AppStrings.homeQuickQibla,
        icon: Icons.explore_rounded,
        color: const Color(0xFF059669),
        onTap: () => context.push(AppRoutes.qibla),
      ),
      _QuickItem(
        label: AppStrings.homeQuickCustom,
        icon: Icons.edit_note_rounded,
        color: const Color(0xFFEA580C),
        onTap: () => context.go(AppRoutes.customDhikr),
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _QuickTile(item: items[i])),
        ],
      ],
    );
  }
}

class _QuickItem {
  const _QuickItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? badge;
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.item});

  final _QuickItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? ext.cardBorderColor
                  : item.color.withValues(alpha: 0.22),
            ),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          item.color.withValues(alpha: isDark ? 0.30 : 0.20),
                          item.color.withValues(alpha: isDark ? 0.12 : 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  if (item.badge != null)
                    PositionedDirectional(
                      top: -6,
                      end: -10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(minWidth: 18),
                        decoration: BoxDecoration(
                          color: item.color,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.surface,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          item.badge!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
