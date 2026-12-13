import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/tasbih_providers.dart';
import '../widgets/tasbih_progress_ring.dart';
import '../widgets/tasbih_widget_card.dart';

class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key});

  Future<void> _onIncrement(
    BuildContext context,
    WidgetRef ref, [
    String? presetId,
  ]) async {
    final notifier = ref.read(tasbihProvider.notifier);
    final reached = await notifier.increment(presetId);
    if (reached) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final phraseCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '100');
    final formKey = GlobalKey<FormState>();

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          AppStrings.tasbihAddTitle,
          textDirection: TextDirection.rtl,
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: phraseCtrl,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: AppStrings.tasbihPhraseLabel,
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.customValidationArabicRequired
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: AppStrings.tasbihTargetLabel,
                  hintText: '100',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 0 || n > 10000) {
                    return 'أدخل عدداً صحيحاً (0 للتسبيح المفتوح)';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(AppStrings.customCancelButton),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, true);
            },
            child: const Text(AppStrings.customSaveButton),
          ),
        ],
      ),
    );

    if (added == true) {
      final target = int.tryParse(targetCtrl.text.trim()) ?? 100;
      await ref.read(tasbihProvider.notifier).addCustomPreset(
            phrase: phraseCtrl.text,
            target: target,
          );
    }
    phraseCtrl.dispose();
    targetCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasbihAsync = ref.watch(tasbihProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: tasbihAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text(AppStrings.errorGeneric)),
          data: (data) {
            final selected = data.selected;
            const quickTargets = [33, 99, 100, 0];

            return CustomScrollView(
              slivers: [
                // ── Top Header ──────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                AppStrings.tasbihTitle,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${AppStrings.tasbihTodayTotal}: ${data.todayCount}',
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _showAddDialog(context, ref),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(AppStrings.tasbihAddShort),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Active Hero Tasbih Section ──────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: theme.colorScheme.primary
                              .withValues(alpha: isDark ? 0.25 : 0.16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withValues(alpha: 0.3)
                                : theme.colorScheme.primary
                                    .withValues(alpha: 0.07),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            selected.phrase,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontFamily: AppTypography.arabicFont,
                              fontSize: 30,
                              height: 1.5,
                            ),
                          ),
                          if (selected.subtitle != null &&
                              selected.subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              selected.subtitle!,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),

                          // Interactive Progress Ring
                          TasbihProgressRing(
                            preset: selected,
                            onTap: () => _onIncrement(context, ref),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Target chips + reset
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              ...quickTargets.map((target) {
                                final isCurrent = selected.target == target;
                                return ChoiceChip(
                                  label: Text(
                                    target == 0 ? '∞' : '$target×',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isCurrent
                                          ? theme.colorScheme.onPrimary
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  selected: isCurrent,
                                  selectedColor: theme.colorScheme.primary,
                                  onSelected: (_) => ref
                                      .read(tasbihProvider.notifier)
                                      .setTarget(selected.id, target),
                                );
                              }),
                              ActionChip(
                                avatar: const Icon(Icons.refresh_rounded,
                                    size: 16),
                                label: const Text(AppStrings.tasbihReset),
                                onPressed: selected.count > 0
                                    ? () => ref
                                        .read(tasbihProvider.notifier)
                                        .resetCount(selected.id)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Tasbih Widgets List Header ──────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      textDirection: TextDirection.rtl,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.tasbihWidgetsTitle,
                          textDirection: TextDirection.rtl,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${data.presets.length} أذكار',
                          textDirection: TextDirection.rtl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Tasbih Widget Cards ─────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.xl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: data.presets.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm + 2),
                    itemBuilder: (_, i) {
                      final preset = data.presets[i];
                      return TasbihWidgetCard(
                        preset: preset,
                        isSelected: preset.id == selected.id,
                        onSelect: () => ref
                            .read(tasbihProvider.notifier)
                            .selectPreset(preset.id),
                        onIncrement: () =>
                            _onIncrement(context, ref, preset.id),
                        onReset: () => ref
                            .read(tasbihProvider.notifier)
                            .resetCount(preset.id),
                        onDelete: preset.isCustom
                            ? () => ref
                                .read(tasbihProvider.notifier)
                                .deleteCustomPreset(preset.id)
                            : null,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
