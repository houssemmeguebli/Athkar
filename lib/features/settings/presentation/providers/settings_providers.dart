import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/settings_repository.dart';

final settingsRepositoryProvider =
    Provider<SettingsRepository>((_) => SettingsRepository());

// Frequency in minutes
final frequencyProvider =
    AsyncNotifierProvider<FrequencyNotifier, int>(FrequencyNotifier.new);

class FrequencyNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() =>
      ref.read(settingsRepositoryProvider).getFrequencyMinutes();

  Future<void> set(int minutes) async {
    await ref.read(settingsRepositoryProvider).setFrequencyMinutes(minutes);
    state = AsyncData(minutes);
  }
}

// Notifications enabled toggle
final notificationsEnabledProvider =
    AsyncNotifierProvider<NotificationsEnabledNotifier, bool>(
        NotificationsEnabledNotifier.new);

class NotificationsEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() =>
      ref.read(settingsRepositoryProvider).getNotificationsEnabled();

  Future<void> set(bool enabled) async {
    await ref
        .read(settingsRepositoryProvider)
        .setNotificationsEnabled(enabled);
    state = AsyncData(enabled);
  }
}

// Theme variant: 'classic' | 'modern'
final themeVariantProvider =
    AsyncNotifierProvider<ThemeVariantNotifier, String>(ThemeVariantNotifier.new);

class ThemeVariantNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() =>
      ref.read(settingsRepositoryProvider).getThemeVariant();

  Future<void> set(String variant) async {
    await ref.read(settingsRepositoryProvider).setThemeVariant(variant);
    state = AsyncData(variant);
  }
}
