import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/hadith_service.dart';
import 'hadith_book_screen.dart';

class HadithHubScreen extends StatefulWidget {
  const HadithHubScreen({super.key});

  @override
  State<HadithHubScreen> createState() => _HadithHubScreenState();
}

class _HadithHubScreenState extends State<HadithHubScreen> {
  HadithCategory _selectedCategory = HadithCategory.all;
  String _query = '';
  Set<String> _cachedIds = {};

  @override
  void initState() {
    super.initState();
    _refreshCached();
  }

  Future<void> _refreshCached() async {
    final ids = await HadithService.instance.cachedBookIds();
    if (mounted) setState(() => _cachedIds = ids);
  }

  Color _authColor(HadithAuthenticity auth) {
    switch (auth) {
      case HadithAuthenticity.sahihAll:
        return const Color(0xFF1B8A5A);
      case HadithAuthenticity.mostlySahihHasan:
        return const Color(0xFF2B7A9B);
      case HadithAuthenticity.mixed:
        return const Color(0xFFD97706);
    }
  }

  void _showGradingInfo(bool isDark) {
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            18 + MediaQuery.of(ctx).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'توضيح درجات ومصادر الأحاديث',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _InfoTierTile(
                surface: surface,
                color: const Color(0xFF1B8A5A),
                title: 'صحيح (البخاري ومسلم)',
                subtitle:
                    'جميع الأحاديث المسندة في صحيح البخاري وصحيح مسلم صحيحة بإجماع أهل العلم.',
                textColor: textPrimary,
              ),
              const SizedBox(height: 8),
              _InfoTierTile(
                surface: surface,
                color: const Color(0xFF2B7A9B),
                title: 'صحيح وحسن (موطأ مالك، رياض الصالحين، الأربعون النووية)',
                subtitle:
                    'مصنفات التزم أصحابها غالباً إيراد الأحاديث الصحيحة والحسنة.',
                textColor: textPrimary,
              ),
              const SizedBox(height: 8),
              _InfoTierTile(
                surface: surface,
                color: const Color(0xFFD97706),
                title: 'صحيح وحسن وضعيف (السنن الأربعة، المسند، الدارمي...)',
                subtitle:
                    'تضم أحاديث صحيحة وحسنة وقد تحتوي على أحاديث ضعيفة؛ لذا يُرجع لأحكام المحدثين على كل حديث.',
                textColor: textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    final q = _query.trim();
    final filteredBooks = HadithService.books.where((b) {
      if (_selectedCategory != HadithCategory.all &&
          b.category != _selectedCategory) {
        return false;
      }
      if (q.isNotEmpty) {
        return b.arabicTitle.contains(q) || b.authorArabic.contains(q);
      }
      return true;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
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
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'الأحاديث النبوية',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'دواوين السنة مع توضيح المصدر والدرجة (صحيح / حسن / ضعيف)',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'توضيح درجات الحديث',
                            onPressed: () => _showGradingInfo(isDark),
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  accent.withValues(alpha: isDark ? 0.16 : 0.12),
                            ),
                            icon: Icon(Icons.info_outline_rounded, color: accent),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        style: TextStyle(color: textPrimary),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم الكتاب أو الإمام (البخاري، مسلم...)',
                          hintStyle: TextStyle(color: textSecondary),
                          prefixIcon: Icon(Icons.search_rounded, color: accent),
                          filled: true,
                          fillColor: surface,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: accent.withValues(alpha: 0.25),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: accent.withValues(alpha: 0.22),
                            ),
                          ),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: HadithCategory.values.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final cat = HadithCategory.values[idx];
                            final selected = cat == _selectedCategory;
                            return ChoiceChip(
                              label: Text(cat.label),
                              selected: selected,
                              selectedColor: primary,
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? (isDark
                                        ? AppColors.modernBackground
                                        : Colors.white)
                                    : textPrimary,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                sliver: SliverList.separated(
                  itemCount: filteredBooks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final book = filteredBooks[idx];
                    final authColor = _authColor(book.authenticity);
                    final isCached = _cachedIds.contains(book.id);

                    return Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => HadithBookScreen(book: book),
                            ),
                          );
                          _refreshCached();
                        },
                        child: Ink(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.26),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withValues(alpha: isDark ? 0.22 : 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      color: accent,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          book.arabicTitle,
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          book.authorArabic,
                                          style: TextStyle(
                                            color: textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    color: accent,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                book.clarification,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12.5,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: authColor.withValues(alpha: 0.13),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: authColor.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          book.authenticity ==
                                                  HadithAuthenticity.sahihAll
                                              ? Icons.verified_rounded
                                              : Icons.info_outline_rounded,
                                          size: 13,
                                          color: authColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'الدرجة: ${book.authenticity.label}',
                                          style: TextStyle(
                                            color: authColor,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isCached
                                            ? Icons.offline_pin_rounded
                                            : Icons.cloud_download_outlined,
                                        size: 14,
                                        color: isCached
                                            ? const Color(0xFF1B8A5A)
                                            : textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isCached ? 'جاهز أوفلاين' : 'تحميل عند الفتح',
                                        style: TextStyle(
                                          color: isCached
                                              ? const Color(0xFF1B8A5A)
                                              : textSecondary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTierTile extends StatelessWidget {
  const _InfoTierTile({
    required this.surface,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.textColor,
  });

  final Color surface;
  final Color color;
  final String title;
  final String subtitle;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
