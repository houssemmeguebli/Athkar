import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/overlay/overlay_service.dart';
import '../../../../core/theme/app_colors.dart';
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

  Future<void> _setFrequency(int minutes) async {
    await ref.read(frequencyProvider.notifier).set(minutes);
    final enabled =
        ref.read(notificationsEnabledProvider).valueOrNull ?? true;
    if (enabled) await NotificationService().scheduleNext();
  }

  Future<void> _showCustomFrequencyWheel(int currentMinutes) async {
    final theme = Theme.of(context);
    var tempMinutes = currentMinutes.clamp(1, 180);
    final wheelCtrl = FixedExtentScrollController(initialItem: tempMinutes - 1);

    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'اختر وقت التكرار (بالدقائق)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _freqLabel(tempMinutes),
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 170,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                        ListWheelScrollView.useDelegate(
                          controller: wheelCtrl,
                          itemExtent: 44,
                          physics: const FixedExtentScrollPhysics(),
                          perspective: 0.003,
                          onSelectedItemChanged: (idx) {
                            setSheetState(() => tempMinutes = idx + 1);
                          },
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: 180,
                            builder: (_, idx) {
                              final mins = idx + 1;
                              final isSel = mins == tempMinutes;
                              return Center(
                                child: Text(
                                  '$mins دقيقة',
                                  style: TextStyle(
                                    fontSize: isSel ? 18 : 14.5,
                                    fontWeight: isSel
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSel
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurface
                                            .withValues(alpha: 0.55),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(tempMinutes),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'تأكيد الوقت',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    wheelCtrl.dispose();
    if (chosen != null) {
      await _setFrequency(chosen);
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
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                AppStrings.settingsTitle,
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Notifications Card ────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.notifications_active_rounded,
                            size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          'التنبيهات والأذونات',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    enabledAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (enabled) => SwitchListTile(
                        value: enabled,
                        onChanged: (val) async {
                          await ref
                              .read(notificationsEnabledProvider.notifier)
                              .set(val);
                          if (val) {
                            final granted = await NotificationService()
                                .isPermissionGranted();
                            if (!granted) {
                              await NotificationService().requestPermissions();
                            }
                            await NotificationService().scheduleNext();
                          } else {
                            await NotificationService().cancelAll();
                            await OverlayService.cancelScheduled();
                          }
                        },
                        title: Text(
                          AppStrings.settingsNotificationsEnabled,
                          style: TextStyle(color: textPrimary),
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    if (Platform.isAndroid) ...[
                      const SizedBox(height: AppSpacing.xs),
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
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // ── Frequency Card ────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.timer_rounded, size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          AppStrings.settingsFrequency,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    frequencyAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (current) {
                        final isCustom = !SettingsRepository.frequencyOptions
                            .contains(current);
                        return Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final minutes
                                in SettingsRepository.frequencyOptions)
                              ChoiceChip(
                                label: Text(_freqLabel(minutes)),
                                selected: minutes == current,
                                selectedColor: primary,
                                labelStyle: TextStyle(
                                  color: minutes == current
                                      ? (isDark
                                          ? AppColors.modernBackground
                                          : Colors.white)
                                      : textPrimary,
                                  fontWeight: minutes == current
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                onSelected: (_) => _setFrequency(minutes),
                              ),
                            ChoiceChip(
                              avatar: Icon(
                                Icons.tune_rounded,
                                size: 16,
                                color: isCustom
                                    ? (isDark
                                        ? AppColors.modernBackground
                                        : Colors.white)
                                    : primary,
                              ),
                              label: Text(
                                isCustom
                                    ? 'مخصص (${_freqLabel(current)})'
                                    : 'تخصيص الوقت',
                              ),
                              selected: isCustom,
                              selectedColor: primary,
                              labelStyle: TextStyle(
                                color: isCustom
                                    ? (isDark
                                        ? AppColors.modernBackground
                                        : Colors.white)
                                    : textPrimary,
                                fontWeight: isCustom
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (_) =>
                                  _showCustomFrequencyWheel(current),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // ── Theme Card ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.palette_rounded, size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          AppStrings.settingsTheme,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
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
              ),
            ],
          ),
        ),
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
