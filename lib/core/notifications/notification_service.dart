import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:hive/hive.dart';
import '../database/hive_setup.dart';
import '../../features/dhikr_library/data/models/dhikr_item.dart';
import '../../features/scheduler/domain/next_dhikr_picker.dart';
import '../../features/scheduler/data/repositories/schedule_preferences_repository.dart';
import '../../features/settings/data/repositories/settings_repository.dart';
import '../overlay/overlay_service.dart';

class NotificationService {
  static const _channelKey = 'athkar_channel';
  static const _notificationId = 1;

  final _picker = NextDhikrPicker();
  final _schedulePrefs = SchedulePreferencesRepository();
  final _settings = SettingsRepository();

  Future<void> init() async {
    await AwesomeNotifications().initialize(
      null,
      [
        NotificationChannel(
          channelKey: _channelKey,
          channelName: 'أذكاري',
          channelDescription: 'تذكيرات الأذكار اليومية',
          importance: NotificationImportance.Max,
          defaultPrivacy: NotificationPrivacy.Public,
          locked: false,
        ),
      ],
      debug: false,
    );

    AwesomeNotifications().setListeners(
      onActionReceivedMethod: _onAction,
      onNotificationDisplayedMethod: _onDisplayed,
    );
  }

  Future<void> requestPermissions() async {
    await AwesomeNotifications().requestPermissionToSendNotifications(
      permissions: [
        NotificationPermission.Alert,
        NotificationPermission.Sound,
        NotificationPermission.FullScreenIntent,
      ],
    );
  }

  Future<bool> isPermissionGranted() =>
      AwesomeNotifications().isNotificationAllowed();

  Future<void> scheduleNext() async {
    final enabled = await _settings.getNotificationsEnabled();
    if (!enabled) {
      await cancelAll();
      await OverlayService.cancelScheduled();
      return;
    }

    if (await OverlayService.hasPermission()) {
      await cancelAll();
      await OverlayService.syncAndSchedule();
      return;
    }

    await OverlayService.cancelScheduled();

    final dhikr = await _pickNext();
    if (dhikr == null) return;

    final frequencyMinutes = await _settings.getFrequencyMinutes();
    await _schedulePrefs.setLastShownId(dhikr.id);

    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: _notificationId,
        channelKey: _channelKey,
        title: 'أذكاري',
        body: dhikr.arabic,
        notificationLayout: NotificationLayout.BigText,
        fullScreenIntent: true,
        wakeUpScreen: true,
        autoDismissible: true,
        category: NotificationCategory.Reminder,
        payload: {'dhikrId': dhikr.id},
      ),
      schedule: NotificationInterval(
        interval: Duration(minutes: frequencyMinutes),
        timeZone: await AwesomeNotifications().getLocalTimeZoneIdentifier(),
        repeats: false,
        preciseAlarm: true,
      ),
    );
  }

  Future<void> cancelAll() => AwesomeNotifications().cancelAllSchedules();

  Future<void> checkInitialNotificationAction() async {
    final action = await AwesomeNotifications()
        .getInitialNotificationAction(removeFromActionEvents: true);
    if (action != null) {
      await _onAction(action);
    }
  }

  Future<DhikrItem?> _pickNext() async {
    final box = Hive.box<DhikrItem>(HiveBoxes.dhikr);
    final all = box.values.toList();
    if (all.isEmpty) return null;
    final lastId = await _schedulePrefs.getLastShownId();
    return _picker.pick(all, lastShownId: lastId);
  }

  static Future<void> _ensureHiveReady() async {
    if (!Hive.isBoxOpen(HiveBoxes.dhikr)) {
      await initHive();
    }
  }

  // Reschedule next dhikr after each notification is displayed.
  @pragma('vm:entry-point')
  static Future<void> _onDisplayed(
      ReceivedNotification receivedNotification) async {
    WidgetsFlutterBinding.ensureInitialized();
    await _ensureHiveReady();
    await NotificationService().scheduleNext();
  }

  // Navigate to fullscreen when user taps the notification.
  @pragma('vm:entry-point')
  static Future<void> _onAction(ReceivedAction receivedAction) async {
    WidgetsFlutterBinding.ensureInitialized();
    await _ensureHiveReady();
    final dhikrId = receivedAction.payload?['dhikrId'];
    if (dhikrId == null) return;

    final box = Hive.box<DhikrItem>(HiveBoxes.dhikr);
    final item = box.get(dhikrId);
    if (item == null) return;

    // Navigate using the global router key set in app.dart
    NotificationNavigator.navigateTo(item);
  }
}

// Holds the navigator key so notification callbacks can push routes
// without a BuildContext.
class NotificationNavigator {
  static void Function(DhikrItem)? _handler;
  static DhikrItem? _pendingItem;

  static void register(void Function(DhikrItem) handler) {
    _handler = handler;
    final pending = _pendingItem;
    if (pending != null) {
      _pendingItem = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        handler(pending);
      });
    }
  }

  static void navigateTo(DhikrItem item) {
    final handler = _handler;
    if (handler != null) {
      handler(item);
    } else {
      _pendingItem = item;
    }
  }
}
