import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/dhikr_providers.dart';
import '../utils/dhikr_category_meta.dart';
import '../widgets/dhikr_item_card.dart';
import '../widgets/featured_period_card.dart';

class DhikrListScreen extends ConsumerWidget {
  const DhikrListScreen({super.key, required this.category, required this.title});

  final String category;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(categoryItemsProvider(category));
    final repo = ref.read(dhikrRepositoryProvider);
    final meta = DhikrCategoryMeta.of(category);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark ? meta.gradientDark : meta.gradientLight;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 156,
            pinned: true,
            stretch: true,
            backgroundColor: gradientColors.last,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              titlePadding: const EdgeInsets.symmetric(
                horizontal: 52,
                vertical: 14,
              ),
              title: Text(
                title,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: gradientColors,
                  ),
                ),
                child: Stack(
                  children: [
                    if (category == 'morning')
                      Positioned.fill(
                        child: CustomPaint(
                          painter: SunlightPainter(isDark: isDark),
                        ),
                      )
                    else if (category == 'evening')
                      const Positioned.fill(
                        child: CustomPaint(
                          painter: NightSkyPainter(),
                        ),
                      )
                    else
                      Positioned(
                        left: -18,
                        top: -12,
                        child: Icon(
                          meta.icon,
                          size: 140,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          48,
                        ),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              '${items.length} ذكر',
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  AppStrings.libraryEmpty,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, i) => DhikrItemCard(
                  item: items[i],
                  repo: repo,
                  index: i + 1,
                  accentColor: meta.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
