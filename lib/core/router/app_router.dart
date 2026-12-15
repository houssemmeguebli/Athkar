import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/dhikr_library/presentation/screens/library_screen.dart';
import '../../features/dhikr_library/presentation/screens/dhikr_list_screen.dart';
import '../../features/custom_dhikr/presentation/screens/custom_dhikr_list_screen.dart';
import '../../features/custom_dhikr/presentation/screens/custom_dhikr_form_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/tasbih/presentation/screens/tasbih_screen.dart';
import '../../features/quran/presentation/screens/quran_hub_screen.dart';
import '../../features/quran/presentation/screens/quran_reader_screen.dart';
import '../../features/hadith/presentation/screens/hadith_hub_screen.dart';
import '../../features/salat/presentation/screens/salat_screen.dart';
import '../../features/qibla/presentation/screens/qibla_screen.dart';
import '../../features/fullscreen_display/presentation/screens/fullscreen_dhikr_screen.dart';
import '../../features/fullscreen_display/presentation/screens/fullscreen_dhikr_modern_screen.dart';
import '../../features/dhikr_library/data/models/dhikr_item.dart';
import '../../features/settings/presentation/providers/settings_providers.dart';
import '../widgets/layout/main_scaffold.dart';

class AppRoutes {
  static const home = '/';
  static const quran = '/quran';
  static const quranReader = '/quran/reader';
  static const hadith = '/hadith';
  static const salat = '/salat';
  static const qibla = '/qibla';
  static const tasbih = '/tasbih';
  static const categoryList = '/library/:category';
  static const customDhikr = '/custom';
  static const customDhikrForm = '/custom/form';
  static const settings = '/settings';
  static const fullscreen = '/fullscreen';
}

/// Root navigator, above the bottom-bar shell. Full-screen pages (such as the
/// Quran readers) are pushed here so the bottom navigation bar is hidden.
final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.home,
  routes: [
    ShellRoute(
      builder: (context, state, child) => MainScaffold(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, __) => const LibraryScreen(),
        ),
        GoRoute(
          path: AppRoutes.quran,
          builder: (_, __) => const QuranHubScreen(),
        ),
        GoRoute(
          path: AppRoutes.hadith,
          builder: (_, __) => const HadithHubScreen(),
        ),
        GoRoute(
          path: AppRoutes.tasbih,
          builder: (_, __) => const TasbihScreen(),
        ),
        GoRoute(
          path: AppRoutes.customDhikr,
          builder: (_, __) => const CustomDhikrListScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (_, __) => const SettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.categoryList,
      builder: (context, state) {
        final category = state.pathParameters['category']!;
        final title = state.extra as String? ?? category;
        return DhikrListScreen(category: category, title: title);
      },
    ),
    GoRoute(
      path: AppRoutes.customDhikrForm,
      builder: (context, state) {
        final existing = state.extra as DhikrItem?;
        return CustomDhikrFormScreen(existing: existing);
      },
    ),
    GoRoute(
      path: AppRoutes.quranReader,
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, state) {
        final initialPage = state.extra as int?;
        return QuranReaderScreen(initialPage: initialPage);
      },
    ),
    GoRoute(
      path: AppRoutes.salat,
      builder: (_, __) => const SalatScreen(),
    ),
    GoRoute(
      path: AppRoutes.qibla,
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, __) => const QiblaScreen(),
    ),
    GoRoute(
      path: AppRoutes.fullscreen,
      builder: (context, state) {
        final item = state.extra as DhikrItem;
        // Read theme variant from ProviderScope — use Consumer to access ref
        return Consumer(
          builder: (context, ref, _) {
            final variant =
                ref.watch(themeVariantProvider).valueOrNull ?? 'classic';
            return variant == 'modern'
                ? FullscreenDhikrModernScreen(item: item)
                : FullscreenDhikrScreen(item: item);
          },
        );
      },
    ),
  ],
);
