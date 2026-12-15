import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/repositories/tasbih_repository.dart';
import '../../data/tasbih_catalog.dart';
import '../providers/tasbih_providers.dart';
import '../widgets/tasbih_hero_card.dart';
import '../widgets/tasbih_sections.dart';
import '../widgets/tasbih_sheets.dart';
import '../widgets/tasbih_style.dart';
import '../widgets/tasbih_widget_card.dart';

class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key});

  static String _normalize(String s) =>
      s.replaceAll(RegExp('[ً-ْٰـ،,\\s]'), '');

  Future<void> _addDhikr(BuildContext context, WidgetRef ref) async {
    final draft = await showDhikrEditorSheet(context);
    if (draft == null) return;
    await ref
        .read(tasbihProvider.notifier)
        .addCustomPreset(
          phrase: draft.phrase,
          target: draft.target,
          subtitle: draft.note,
        );
  }

  Future<void> _editDhikr(
    BuildContext context,
    WidgetRef ref,
    String id,
    DhikrDraft initial,
  ) async {
    final draft = await showDhikrEditorSheet(context, initial: initial);
    if (draft == null) return;
    await ref
        .read(tasbihProvider.notifier)
        .updateCustomPreset(
          id,
          phrase: draft.phrase,
          target: draft.target,
          subtitle: draft.note,
        );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الذكر؟'),
          content: const Text('سيُحذف هذا الذكر من قائمتك.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(AppStrings.customCancelButton),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref.read(tasbihProvider.notifier).deleteCustomPreset(id);
    }
  }

  void _scrollToTop(BuildContext context) {
    PrimaryScrollController.maybeOf(context)?.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasbihAsync = ref.watch(tasbihProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: tasbihAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) =>
                const Center(child: Text(AppStrings.errorGeneric)),
            data: (data) => _buildContent(context, ref, data),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    TasbihStateData data,
  ) {
    final notifier = ref.read(tasbihProvider.notifier);
    final myPhrases = data.presets.map((p) => _normalize(p.phrase)).toSet();
    const hPad = EdgeInsets.symmetric(horizontal: AppSpacing.md);

    return CustomScrollView(
      primary: true,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: _Header(data: data, onAdd: () => _addDhikr(context, ref)),
          ),
        ),

        // ── Counter ──────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: hPad,
            child: TasbihHeroCard(data: data),
          ),
        ),

        // ── Daily goal & streak ──────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm + 4,
            ),
            child: const TasbihSectionTitle(
              title: 'إنجازك',
              subtitle: 'هدفك اليومي وسلسلة المداومة',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: hPad,
            child: TasbihGoalCard(
              data: data,
              onEditGoal: () async {
                final goal = await showDailyGoalSheet(
                  context,
                  current: data.dailyGoal,
                );
                if (goal != null) await notifier.setDailyGoal(goal);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm + 4,
              AppSpacing.md,
              0,
            ),
            child: TasbihWeekCard(data: data),
          ),
        ),

        // ── Guided sets ──────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm + 4,
            ),
            child: const TasbihSectionTitle(
              title: 'مجموعات التسبيح',
              subtitle: 'تنتقل تلقائياً من ذكر إلى الذي يليه',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: TasbihSetsRow(
            activeSetId: data.session?.setId,
            onStart: (set) async {
              await notifier.startSet(set.id);
              if (context.mounted) _scrollToTop(context);
            },
          ),
        ),

        // ── My adhkar ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm + 4,
            ),
            child: TasbihSectionTitle(
              title: 'أذكاري',
              subtitle: '${data.presets.length} أذكار · اضغط لاختيار الذكر',
              trailing: TextButton.icon(
                onPressed: () => _addDhikr(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(AppStrings.tasbihAddShort),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: hPad,
          sliver: SliverList.separated(
            itemCount: data.presets.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final preset = data.presets[i];
              return TasbihWidgetCard(
                preset: preset,
                isSelected:
                    data.session == null && preset.id == data.selectedId,
                onSelect: () {
                  HapticFeedback.selectionClick();
                  notifier.selectPreset(preset.id);
                  _scrollToTop(context);
                },
                onIncrement: () => notifier.increment(preset.id),
                onReset: () => notifier.resetCount(preset.id),
                onEdit: preset.isCustom
                    ? () => _editDhikr(
                        context,
                        ref,
                        preset.id,
                        DhikrDraft(
                          phrase: preset.phrase,
                          target: preset.target,
                          note: preset.subtitle,
                        ),
                      )
                    : null,
                onDelete: preset.isCustom
                    ? () => _confirmDelete(context, ref, preset.id)
                    : null,
              );
            },
          ),
        ),

        // ── Suggested adhkar ─────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm + 4,
            ),
            child: const TasbihSectionTitle(
              title: 'أذكار مقترحة',
              subtitle: 'بفضلها الثابت في الصحيحين',
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.xxl,
          ),
          sliver: SliverList.separated(
            itemCount: TasbihCatalog.suggested.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final dhikr = TasbihCatalog.suggested[i];
              return SuggestedDhikrCard(
                dhikr: dhikr,
                added: myPhrases.contains(_normalize(dhikr.phrase)),
                onAdd: () async {
                  HapticFeedback.lightImpact();
                  await notifier.addSuggested(dhikr);
                  if (context.mounted) _scrollToTop(context);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data, required this.onAdd});

  final TasbihStateData data;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final streak = data.currentStreak;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.tasbihTitle,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${AppStrings.tasbihTodayTotal}: ${formatCount(data.todayTotal)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'أيام متتالية بلغت فيها هدفك',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF97316)
                  .withValues(alpha: streak > 0 ? 0.13 : 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: streak > 0 ? const Color(0xFFF97316) : p.muted,
                ),
                const SizedBox(width: 4),
                Text(
                  '$streak',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: streak > 0 ? const Color(0xFFF97316) : p.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: AppStrings.tasbihAddTitle,
          onPressed: onAdd,
          style: IconButton.styleFrom(
            backgroundColor: p.accent,
            foregroundColor: p.isDark ? Colors.black : Colors.white,
          ),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
