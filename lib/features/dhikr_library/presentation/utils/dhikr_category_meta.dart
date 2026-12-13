import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';

class CategoryStyle {
  const CategoryStyle({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.gradientLight,
    required this.gradientDark,
  });

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final List<Color> gradientLight;
  final List<Color> gradientDark;
}

class DhikrCategoryMeta {
  DhikrCategoryMeta._();

  static const List<String> orderedIds = [
    'morning',
    'evening',
    'prayer',
    'sleep_wake',
    'tasbih_istighfar',
    'protection',
    'home_daily',
    'travel_nature',
    'hajj_umrah',
    'general',
    'custom',
  ];

  static const Map<String, CategoryStyle> _styles = {
    'morning': CategoryStyle(
      id: 'morning',
      label: AppStrings.categoryMorning,
      subtitle: 'نور يومك وحصنك',
      icon: Icons.wb_sunny_rounded,
      accent: Color(0xFFF59E0B),
      gradientLight: [Color(0xFFF59E0B), Color(0xFFD97706)],
      gradientDark: [Color(0xFF92400E), Color(0xFF451A03)],
    ),
    'evening': CategoryStyle(
      id: 'evening',
      label: AppStrings.categoryEvening,
      subtitle: 'سكينة ليلك وحفظك',
      icon: Icons.nights_stay_rounded,
      accent: Color(0xFF818CF8),
      gradientLight: [Color(0xFF312E81), Color(0xFF1E1B4B)],
      gradientDark: [Color(0xFF1E1B4B), Color(0xFF0B0E1A)],
    ),
    'prayer': CategoryStyle(
      id: 'prayer',
      label: AppStrings.categoryPrayer,
      subtitle: 'الأذان والوضوء والصلاة',
      icon: Icons.mosque_rounded,
      accent: Color(0xFF0D9488),
      gradientLight: [Color(0xFF0F766E), Color(0xFF115E59)],
      gradientDark: [Color(0xFF134E4A), Color(0xFF0A2624)],
    ),
    'sleep_wake': CategoryStyle(
      id: 'sleep_wake',
      label: AppStrings.categorySleepWake,
      subtitle: 'أذكار المنام واليقظة',
      icon: Icons.bedtime_rounded,
      accent: Color(0xFF6366F1),
      gradientLight: [Color(0xFF4338CA), Color(0xFF312E81)],
      gradientDark: [Color(0xFF2E296B), Color(0xFF151336)],
    ),
    'tasbih_istighfar': CategoryStyle(
      id: 'tasbih_istighfar',
      label: AppStrings.categoryTasbih,
      subtitle: 'التسبيح والصلاة على النبي ﷺ',
      icon: Icons.auto_awesome_rounded,
      accent: Color(0xFFD4A853),
      gradientLight: [Color(0xFFB45309), Color(0xFF78350F)],
      gradientDark: [Color(0xFF5C3A0B), Color(0xFF291A05)],
    ),
    'protection': CategoryStyle(
      id: 'protection',
      label: AppStrings.categoryProtection,
      subtitle: 'الفرج والسكينة والتحصين',
      icon: Icons.shield_moon_rounded,
      accent: Color(0xFF8B5CF6),
      gradientLight: [Color(0xFF6D28D9), Color(0xFF4C1D95)],
      gradientDark: [Color(0xFF3B1D6E), Color(0xFF1D0E38)],
    ),
    'home_daily': CategoryStyle(
      id: 'home_daily',
      label: AppStrings.categoryHomeDaily,
      subtitle: 'المنزل والطعام واللباس',
      icon: Icons.home_rounded,
      accent: Color(0xFFEA580C),
      gradientLight: [Color(0xFFC2410C), Color(0xFF9A3412)],
      gradientDark: [Color(0xFF69270D), Color(0xFF2E1105)],
    ),
    'travel_nature': CategoryStyle(
      id: 'travel_nature',
      label: AppStrings.categoryTravelNature,
      subtitle: 'السفر والمطر والريح',
      icon: Icons.explore_rounded,
      accent: Color(0xFF0284C7),
      gradientLight: [Color(0xFF0369A1), Color(0xFF075985)],
      gradientDark: [Color(0xFF0C4A6E), Color(0xFF062538)],
    ),
    'hajj_umrah': CategoryStyle(
      id: 'hajj_umrah',
      label: AppStrings.categoryHajj,
      subtitle: 'مناسك الحج والعمرة',
      icon: Icons.stars_rounded,
      accent: Color(0xFF059669),
      gradientLight: [Color(0xFF047857), Color(0xFF065F46)],
      gradientDark: [Color(0xFF064E3B), Color(0xFF03291F)],
    ),
    'general': CategoryStyle(
      id: 'general',
      label: AppStrings.categoryGeneral,
      subtitle: 'جوامع الدعاء والمناسبات',
      icon: Icons.menu_book_rounded,
      accent: Color(0xFF1A5C57),
      gradientLight: [Color(0xFF1A5C57), Color(0xFF0F3D3A)],
      gradientDark: [Color(0xFF13423E), Color(0xFF09211F)],
    ),
    'custom': CategoryStyle(
      id: 'custom',
      label: AppStrings.categoryCustom,
      subtitle: 'أذكارك الخاصة',
      icon: Icons.edit_note_rounded,
      accent: Color(0xFFC9A227),
      gradientLight: [Color(0xFFA16207), Color(0xFF713F12)],
      gradientDark: [Color(0xFF523C0C), Color(0xFF241B05)],
    ),
  };

  static CategoryStyle of(String category) {
    return _styles[category] ??
        CategoryStyle(
          id: category,
          label: category,
          subtitle: 'أذكار متنوعة',
          icon: Icons.auto_awesome_outlined,
          accent: const Color(0xFF1A5C57),
          gradientLight: const [Color(0xFF1A5C57), Color(0xFF0F3D3A)],
          gradientDark: const [Color(0xFF13423E), Color(0xFF09211F)],
        );
  }

  static List<String> sortCategories(List<String> categories) {
    final set = categories.toSet();
    final ordered = <String>[
      for (final id in orderedIds)
        if (set.contains(id)) id,
      for (final id in categories)
        if (!orderedIds.contains(id)) id,
    ];
    return ordered;
  }
}
