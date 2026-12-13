import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/overlay/overlay_service.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/repositories/settings_repository.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _hasOverlayPermission = false;
  bool _canExactAlarm = true;
  bool _ignoringBattery = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final overlay = await OverlayService.hasPermission();
    final exactAlarm = await OverlayService.canScheduleExactAlarms();
    final battery = await OverlayService.isIgnoringBatteryOptimizations();
    if (mounted) {
      setState(() {
        _hasOverlayPermission = overlay;
        _canExactAlarm = exactAlarm;
        _ignoringBattery = battery;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final frequencyAsync = ref.watch(frequencyProvider);
    final enabledAsync = ref.watch(notificationsEnabledProvider);
    final themeAsync = ref.watch(themeVariantProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.settingsTitle),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Notifications toggle ──────────────────────────────────
          enabledAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (enabled) => SwitchListTile(
              value: enabled,
              onChanged: (val) async {
                await ref.read(notificationsEnabledProvider.notifier).set(val);
                if (val) {
                  final granted =
                      await NotificationService().isPermissionGranted();
                  if (!granted) await NotificationService().requestPermissions();
                  await NotificationService().scheduleNext();
                } else {
                  await NotificationService().cancelAll();
                  await OverlayService.cancelScheduled();
                }
              },
              title: const Text(AppStrings.settingsNotificationsEnabled,
                  textDirection: TextDirection.rtl),
              contentPadding: EdgeInsets.zero,
            ),
          ),

          if (Platform.isAndroid) ...[
            const SizedBox(height: AppSpacing.sm),
            _OverlayPermissionCard(
              granted: _hasOverlayPermission,
              onRequestPermission: () async {
                await OverlayService.requestPermission();
              },
              onTestOverlay: () async {
                final shown = await OverlayService.showTestOverlay();
                if (!shown && context.mounted) {
                  await OverlayService.requestPermission();
                }
              },
            ),
            if (!_canExactAlarm) ...[
              const SizedBox(height: AppSpacing.sm),
              _BackgroundPermissionTile(
                title: AppStrings.settingsExactAlarmTitle,
                description: AppStrings.settingsExactAlarmDesc,
                onTap: OverlayService.requestExactAlarmPermission,
              ),
            ],
            if (!_ignoringBattery) ...[
              const SizedBox(height: AppSpacing.sm),
              _BackgroundPermissionTile(
                title: AppStrings.settingsBatteryTitle,
                description: AppStrings.settingsBatteryDesc,
                onTap: OverlayService.requestIgnoreBatteryOptimizations,
              ),
            ],
          ],

          const Divider(height: AppSpacing.xl),

          // ── Frequency picker ──────────────────────────────────────
          Text(AppStrings.settingsFrequency,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.md),

          frequencyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox.shrink(),
            data: (current) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: SettingsRepository.frequencyOptions.map((minutes) {
                final isSelected = minutes == current;
                return ChoiceChip(
                  label: Text(_freqLabel(minutes),
                      textDirection: TextDirection.rtl),
                  selected: isSelected,
                  selectedColor: theme.colorScheme.primary,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) async {
                    await ref.read(frequencyProvider.notifier).set(minutes);
                    final enabled =
                        ref.read(notificationsEnabledProvider).valueOrNull ??
                            true;
                    if (enabled) await NotificationService().scheduleNext();
                  },
                );
              }).toList(),
            ),
          ),

          const Divider(height: AppSpacing.xl),

          // ── Theme variant picker ──────────────────────────────────
          Text(AppStrings.settingsTheme,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.md),

          themeAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (current) => Row(
              children: [
                _ThemeChip(
                  label: AppStrings.settingsThemeClassic,
                  value: 'classic',
                  current: current,
                  onTap: () async {
                    await ref
                        .read(themeVariantProvider.notifier)
                        .set('classic');
                    await NotificationService().scheduleNext();
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _ThemeChip(
                  label: AppStrings.settingsThemeModern,
                  value: 'modern',
                  current: current,
                  onTap: () async {
                    await ref
                        .read(themeVariantProvider.notifier)
                        .set('modern');
                    await NotificationService().scheduleNext();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _freqLabel(int minutes) {
    if (minutes < 60) return 'كل $minutes ${AppStrings.settingsFrequencyUnit}';
    final hours = minutes ~/ 60;
    return 'كل $hours ساعة';
  }
}

class _OverlayPermissionCard extends StatelessWidget {
  const _OverlayPermissionCard({
    required this.granted,
    required this.onRequestPermission,
    required this.onTestOverlay,
  });

  final bool granted;
  final VoidCallback onRequestPermission;
  final VoidCallback onTestOverlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Icon(
                  granted ? Icons.check_circle : Icons.layers_outlined,
                  color: granted
                      ? Colors.green
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    AppStrings.settingsOverlayTitle,
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              granted
                  ? AppStrings.settingsOverlayGranted
                  : AppStrings.settingsOverlayMissing,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!granted)
              FilledButton.icon(
                onPressed: onRequestPermission,
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text(AppStrings.settingsOverlayGrantBtn),
              )
            else
              OutlinedButton.icon(
                onPressed: onTestOverlay,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text(AppStrings.settingsOverlayTestBtn),
              ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundPermissionTile extends StatelessWidget {
  const _BackgroundPermissionTile({
    required this.title,
    required this.description,
    required this.onTap,
  });

  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
        title: Text(
          title,
          textDirection: TextDirection.rtl,
          style:
              theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(description, textDirection: TextDirection.rtl),
        trailing: TextButton(
          onPressed: onTap,
          child: const Text(AppStrings.settingsOverlayGrantBtn),
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  final String label;
  final String value;
  final String current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = value == current;
    return ChoiceChip(
      label: Text(label, textDirection: TextDirection.rtl),
      selected: isSelected,
      selectedColor: theme.colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
