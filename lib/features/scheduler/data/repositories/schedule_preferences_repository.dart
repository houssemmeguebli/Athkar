import 'package:shared_preferences/shared_preferences.dart';

class SchedulePreferencesRepository {
  static const _keyLastShownId = 'lastShownDhikrId';

  Future<String?> getLastShownId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLastShownId);
  }

  Future<void> setLastShownId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastShownId, id);
  }
}
