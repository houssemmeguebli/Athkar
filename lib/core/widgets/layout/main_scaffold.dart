import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../features/quran/presentation/widgets/global_quran_mini_player.dart';
import '../../localization/app_strings.dart';
import '../../router/app_router.dart';
import 'battery_optimization_prompt.dart';

class MainScaffold extends StatelessWidget {
  const MainScaffold({super.key, required this.child});

  final Widget child;

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith(AppRoutes.quran)) return 1;
    if (location.startsWith(AppRoutes.hadith)) return 2;
    if (location.startsWith(AppRoutes.tasbih)) return 3;
    if (location.startsWith(AppRoutes.customDhikr)) return 4;
    if (location.startsWith(AppRoutes.settings)) return 5;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _selectedIndex(context);
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: BatteryOptimizationPrompt(child: child)),
          const GlobalQuranMiniPlayer(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go(AppRoutes.home);
            case 1:
              context.go(AppRoutes.quran);
            case 2:
              context.go(AppRoutes.hadith);
            case 3:
              context.go(AppRoutes.tasbih);
            case 4:
              context.go(AppRoutes.customDhikr);
            case 5:
              context.go(AppRoutes.settings);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: AppStrings.navLibrary,
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: AppStrings.navQuran,
          ),
          NavigationDestination(
            icon: Icon(Icons.format_quote_outlined),
            selectedIcon: Icon(Icons.format_quote_rounded),
            label: 'الأحاديث',
          ),
          NavigationDestination(
            icon: Icon(Icons.adjust_outlined),
            selectedIcon: Icon(Icons.adjust_rounded),
            label: AppStrings.navTasbih,
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note),
            label: AppStrings.navCustom,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: AppStrings.navSettings,
          ),
        ],
      ),
    );
  }
}
