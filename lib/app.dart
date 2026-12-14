import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/notifications/notification_service.dart';
import 'core/overlay/overlay_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/settings_providers.dart';

class AthkarApp extends ConsumerStatefulWidget {
  const AthkarApp({super.key});

  @override
  ConsumerState<AthkarApp> createState() => _AthkarAppState();
}

class _AthkarAppState extends ConsumerState<AthkarApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Register handler so notification/overlay taps can navigate to fullscreen
    NotificationNavigator.register((item) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 180), () {
          if (!mounted) return;
          appRouter.push(AppRoutes.fullscreen, extra: item);
        });
      });
    });

    OverlayService.initNavigationListener();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 250), () {
        if (!mounted) return;
        OverlayService.checkInitialDhikr();
        NotificationService().checkInitialNotificationAction();
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-sync schedule in case overlay permission changed in Android Settings
      NotificationService().scheduleNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final variantAsync = ref.watch(themeVariantProvider);
    final isModern = variantAsync.valueOrNull == 'modern';

    return MaterialApp.router(
      title: 'أذكاري',
      locale: const Locale('ar'),
      theme: AppTheme.classic,
      darkTheme: AppTheme.modern,
      themeMode: isModern ? ThemeMode.dark : ThemeMode.light,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
