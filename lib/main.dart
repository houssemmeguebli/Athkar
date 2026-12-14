import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_library/quran_library.dart';
import 'app.dart';
import 'core/database/hive_setup.dart';
import 'core/database/seed/dhikr_seeder.dart';
import 'core/notifications/notification_service.dart';
import 'features/quran/data/quran_fonts_service.dart';
import 'features/quran/data/quran_pin_service.dart';

void main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  await initHive();
  await DhikrSeeder().seedIfNeeded();
  await QuranFontsService.init();
  await QuranPinService.init();
  await QuranLibrary.init();
  final notif = NotificationService();
  await notif.init();
  final granted = await notif.isPermissionGranted();
  if (!granted) await notif.requestPermissions();
  await notif.scheduleNext();
  FlutterNativeSplash.remove();
  runApp(const ProviderScope(child: AthkarApp()));
}
