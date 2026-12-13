import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  static const _keyFrequencyMinutes = 'frequencyMinutes';
  static const _keyNotificationsEnabled = 'notificationsEnabled';
  static const _keyThemeVariant = 'themeVariant'; // 'classic' | 'modern'

  static const List<int> frequencyOptions = [1, 5, 15, 20, 30, 40, 60, 90, 120];

  Future<int> getFrequencyMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyFrequencyMinutes) ?? 40;
  }

  Future<void> setFrequencyMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFrequencyMinutes, minutes);
  }

  Future<bool> getNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyNotificationsEnabled) ?? true;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotificationsEnabled, enabled);
  }

  Future<String> getThemeVariant() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyThemeVariant) ?? 'classic';
  }

  Future<void> setThemeVariant(String variant) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeVariant, variant);
  }
}
