import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import '../../features/dhikr_library/data/models/dhikr_item.dart';
import '../../features/settings/data/repositories/settings_repository.dart';
import '../database/hive_setup.dart';
import '../notifications/notification_service.dart';

/// Coordinates the Android SYSTEM_ALERT_WINDOW floating dhikr popup card
/// and deep-link navigation back into the fullscreen dhikr screen.
class OverlayService {
  OverlayService._();

  static const _channel = MethodChannel('com.company.athkar/overlay');
  static bool _handlerRegistered = false;

  static void initNavigationListener() {
    if (_handlerRegistered || !Platform.isAndroid) return;
    _handlerRegistered = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openDhikr') {
        final dhikrId = call.arguments as String?;
        if (dhikrId != null && dhikrId.isNotEmpty) {
          _openDhikrById(dhikrId);
        }
      }
    });
  }

  static Future<void> checkInitialDhikr() async {
    if (!Platform.isAndroid) return;
    try {
      final dhikrId = await _channel.invokeMethod<String>('getInitialDhikrId');
      if (dhikrId != null && dhikrId.isNotEmpty) {
        _openDhikrById(dhikrId);
      }
    } catch (_) {}
  }

  static void _openDhikrById(String dhikrId) {
    final box = Hive.box<DhikrItem>(HiveBoxes.dhikr);
    final item = box.get(dhikrId);
    if (item != null) {
      NotificationNavigator.navigateTo(item);
    }
  }

  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('canScheduleExactAlarms') ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestExactAlarmPermission');
    } catch (_) {}
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel
              .invokeMethod<bool>('isIgnoringBatteryOptimizations') ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  static Future<void> syncAndSchedule() async {
    if (!Platform.isAndroid) return;
    try {
      final settings = SettingsRepository();
      final enabled = await settings.getNotificationsEnabled();
      final frequencyMinutes = await settings.getFrequencyMinutes();
      final themeVariant = await settings.getThemeVariant();

      final box = Hive.box<DhikrItem>(HiveBoxes.dhikr);
      final items = box.values
          .map((d) => {
                'id': d.id,
                'arabic': d.arabic,
                'repeat': d.repeat,
              })
          .toList();

      await _channel.invokeMethod<void>('syncAndSchedule', {
        'itemsJson': jsonEncode(items),
        'frequencyMinutes': frequencyMinutes,
        'enabled': enabled,
        'themeVariant': themeVariant,
      });
    } catch (_) {}
  }

  static Future<void> cancelScheduled() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('cancelOverlayAlarm');
    } catch (_) {}
  }

  static Future<bool> showTestOverlay() async {
    if (!Platform.isAndroid) return false;
    try {
      await syncAndSchedule();
      return await _channel.invokeMethod<bool>('showTestOverlay') ?? false;
    } catch (_) {
      return false;
    }
  }
}
