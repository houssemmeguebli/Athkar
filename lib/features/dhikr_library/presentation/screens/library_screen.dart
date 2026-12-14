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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final rawCategories = ref.watch(categoriesProvider);
    final allItems = ref.watch(allDhikrItemsProvider);
    final repo = ref.read(dhikrRepositoryProvider);

    final sortedCategories = DhikrCategoryMeta.sortCategories(rawCategories);
    final gridCategories = sortedCategories
        .where((c) => c != 'morning' && c != 'evening')
        .toList();

    final morningCount = ref.watch(categoryItemsProvider('morning')).length;
    final eveningCount = ref.watch(categoryItemsProvider('evening')).length;

    final isSearching = _query.trim().isNotEmpty;
    final searchResults =
        isSearching ? DhikrFilter.search(allItems, _query) : const [];

    final hour = DateTime.now().hour;
    final isDaytime = hour >= 5 && hour < 17;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Pro Greeting Header ─────────────────────────────────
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: (isDaytime
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFF818CF8))
                                .withValues(alpha: isDark ? 0.18 : 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            textDirection: TextDirection.rtl,
                            children: [
                              Icon(
                                isDaytime
                                    ? Icons.wb_sunny_rounded
                                    : Icons.nights_stay_rounded,
                                size: 15,
                                color: isDaytime
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFF6366F1),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isDaytime ? 'أذكار النهار' : 'أذكار المساء',
                                textDirection: TextDirection.rtl,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDaytime
                                      ? (isDark
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFFB45309))
                                      : (isDark
                                          ? const Color(0xFFC7D2FE)
                                          : const Color(0xFF4338CA)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => context.push('/salat'),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: isDark ? 0.18 : 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              textDirection: TextDirection.rtl,
                              children: [
                                Icon(
                                  Icons.mosque_rounded,
                                  size: 15,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'مواقيت الصلاة',
                                  textDirection: TextDirection.rtl,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.libraryTitle,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.librarySubtitle,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Search Bar ────────────────────────────────────
                    TextField(
                      controller: _searchCtrl,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      onChanged: (val) => setState(() => _query = val),
                      decoration: InputDecoration(
                        hintText: AppStrings.librarySearchHint,
                        hintTextDirection: TextDirection.rtl,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: isSearching
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outline
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outline
                                .withValues(alpha: 0.2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (isSearching) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    '${AppStrings.librarySearchResultsTitle} (${searchResults.length})',
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (searchResults.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      AppStrings.libraryNoSearchResults,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.55),
                      ),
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
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) => DhikrItemCard(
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
              // ── Featured Morning & Evening Hero Cards ───────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.libraryFeaturedTitle,
                        textDirection: TextDirection.rtl,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        textDirection: TextDirection.rtl,
                        children: [
                          Expanded(
                            child: FeaturedPeriodCard(
                              period: PeriodTheme.morning,
                              title: DhikrCategoryMeta.of('morning').label,
                              subtitle:
                                  DhikrCategoryMeta.of('morning').subtitle,
                              count: morningCount,
                              onTap: () => _openCategory(
                                'morning',
                                DhikrCategoryMeta.of('morning').label,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: FeaturedPeriodCard(
                              period: PeriodTheme.evening,
                              title: DhikrCategoryMeta.of('evening').label,
                              subtitle:
                                  DhikrCategoryMeta.of('evening').subtitle,
                              count: eveningCount,
                              onTap: () => _openCategory(
                                'evening',
                                DhikrCategoryMeta.of('evening').label,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Other Sections Grid ─────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    AppStrings.librarySectionsTitle,
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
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
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                    childAspectRatio: 1.12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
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
                        gradientColors: isDark
                            ? meta.gradientDark
                            : meta.gradientLight,
                        onTap: () => _openCategory(cat, meta.label),
                      );
                    },
                    childCount: gridCategories.length,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
