import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/category_card.dart';
import '../../domain/dhikr_filter.dart';
import '../providers/dhikr_providers.dart';
import '../utils/dhikr_category_meta.dart';
import '../widgets/dhikr_item_card.dart';
import '../widgets/featured_period_card.dart';
import '../widgets/home/daily_dhikr_card.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/next_prayer_card.dart';
import '../widgets/home/quick_access_row.dart';
import '../widgets/home/tasbih_circle_card.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCategory(String categoryId, String title) {
    context.push('/library/$categoryId', extra: title);
  }

  void _clearSearch() {
    _searchCtrl.clear();
    FocusScope.of(context).unfocus();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final rawCategories = ref.watch(categoriesProvider);
    final allItems = ref.watch(allDhikrItemsProvider);
    final repo = ref.read(dhikrRepositoryProvider);

    final sortedCategories = DhikrCategoryMeta.sortCategories(rawCategories);
    final gridCategories =
        sortedCategories
            .where((c) => c != 'morning' && c != 'evening')
            .toList();

    final morningCount = ref.watch(categoryItemsProvider('morning')).length;
    final eveningCount = ref.watch(categoryItemsProvider('evening')).length;

    final isSearching = _query.trim().isNotEmpty;
    final searchResults =
        isSearching ? DhikrFilter.search(allItems, _query) : const [];

    final now = DateTime.now();
    final isDaytime = now.hour >= 5 && now.hour < 17;
    final dailyDhikr = DailyDhikrCard.pickFor(allItems, now);

    Widget featuredCard(PeriodTheme period) {
      final id = period == PeriodTheme.morning ? 'morning' : 'evening';
      final meta = DhikrCategoryMeta.of(id);
      return FeaturedPeriodCard(
        period: period,
        title: meta.label,
        subtitle: meta.subtitle,
        count: period == PeriodTheme.morning ? morningCount : eveningCount,
        isActive: (period == PeriodTheme.morning) == isDaytime,
        onTap: () => _openCategory(id, meta.label),
      );
    }

    // The period that matches the time of day comes first.
    final featuredOrder =
        isDaytime
            ? const [PeriodTheme.morning, PeriodTheme.evening]
            : const [PeriodTheme.evening, PeriodTheme.morning];

    const hPad = EdgeInsets.symmetric(horizontal: AppSpacing.md);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // ── Greeting header ───────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: HomeHeader(isDaytime: isDaytime),
                ),
              ),

              // ── Search bar ────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: hPad,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (val) => setState(() => _query = val),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: AppStrings.librarySearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon:
                          isSearching
                              ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: _clearSearch,
                              )
                              : null,
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (isSearching) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: HomeSectionTitle(
                      title: AppStrings.librarySearchResultsTitle,
                      trailing: '${searchResults.length}',
                    ),
                  ),
                ),
                if (searchResults.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 48,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            AppStrings.libraryNoSearchResults,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.55,
                              ),
                            ),
                          ),
                        ],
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
                    sliver: SliverList.separated(
                      itemCount: searchResults.length,
                      separatorBuilder:
                          (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder:
                          (_, i) => DhikrItemCard(
                            item: searchResults[i],
                            repo: repo,
                            index: i + 1,
                          ),
                    ),
                  ),
              ] else if (sortedCategories.isEmpty) ...[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      AppStrings.libraryEmpty,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ] else ...[
                // ── Next prayer ─────────────────────────────────────
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      0,
                    ),
                    child: NextPrayerCard(),
                  ),
                ),

                // ── Quick access ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: const [
                        HomeSectionTitle(
                          title: AppStrings.homeQuickAccessTitle,
                        ),
                        SizedBox(height: AppSpacing.sm + 4),
                        QuickAccessRow(),
                      ],
                    ),
                  ),
                ),

                // ── Tasbih circle ───────────────────────────────────
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      0,
                    ),
                    child: TasbihCircleCard(),
                  ),
                ),

                // ── Featured morning & evening ──────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const HomeSectionTitle(
                          title: AppStrings.libraryFeaturedTitle,
                        ),
                        const SizedBox(height: AppSpacing.sm + 4),
                        Row(
                          children: [
                            Expanded(child: featuredCard(featuredOrder[0])),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: featuredCard(featuredOrder[1])),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Dhikr of the day ────────────────────────────────
                if (dailyDhikr != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.md,
                        0,
                      ),
                      child: DailyDhikrCard(item: dailyDhikr),
                    ),
                  ),

                // ── Library sections grid ───────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.sm + 4,
                    ),
                    child: HomeSectionTitle(
                      title: AppStrings.librarySectionsTitle,
                      trailing:
                          '${gridCategories.length} ${AppStrings.homeSectionsCount}',
                    ),
                  ),
                ),
                SliverPadding(
                  padding: hPad,
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisSpacing: AppSpacing.md,
                          childAspectRatio: 1.12,
                        ),
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final cat = gridCategories[i];
                      final meta = DhikrCategoryMeta.of(cat);
                      final count =
                          ref.watch(categoryItemsProvider(cat)).length;
                      return CategoryCard(
                        title: meta.label,
                        subtitle: meta.subtitle,
                        count: count,
                        icon: meta.icon,
                        accentColor: meta.accent,
                        gradientColors:
                            isDark ? meta.gradientDark : meta.gradientLight,
                        onTap: () => _openCategory(cat, meta.label),
                      );
                    }, childCount: gridCategories.length),
                  ),
                ),

                // ── Closing verse ───────────────────────────────────
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    child: HomeVerseCard(),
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
