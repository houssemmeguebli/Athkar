import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../dhikr_library/presentation/widgets/home/geometric_pattern_painter.dart';
import '../../data/repositories/tasbih_repository.dart';
import '../../data/tasbih_catalog.dart';
import '../providers/tasbih_providers.dart';
import 'tasbih_progress_ring.dart';
import 'tasbih_sheets.dart';
import 'tasbih_style.dart';

/// The main counter: either the selected dhikr, or the guided set in
/// progress.
class TasbihHeroCard extends ConsumerWidget {
  const TasbihHeroCard({super.key, required this.data});

  final TasbihStateData data;

  void _toast(BuildContext context, String text, IconData icon) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      ),
    );
  }

  void _checkGoal(BuildContext context, int before, int after) {
    final goal = data.dailyGoal;
    if (goal > 0 && before < goal && after >= goal) {
      HapticFeedback.heavyImpact();
      _toast(
        context,
        'أحسنت! أتممت هدف اليوم ($goal)',
        Icons.emoji_events_rounded,
      );
    }
  }

  Future<void> _tapPreset(BuildContext context, WidgetRef ref) async {
    final before = data.todayTotal;
    final reached = await ref.read(tasbihProvider.notifier).increment();
    if (reached) {
      HapticFeedback.heavyImpact();
      if (context.mounted) {
        _toast(
          context,
          'ما شاء الله، أتممت ${data.selected.target} مرة',
          Icons.check_circle_rounded,
        );
      }
    } else {
      HapticFeedback.selectionClick();
    }
    if (context.mounted) _checkGoal(context, before, before + 1);
  }

  Future<void> _tapSet(BuildContext context, WidgetRef ref) async {
    final before = data.todayTotal;
    final result = await ref.read(tasbihProvider.notifier).setTap();
    switch (result) {
      case SetTapResult.stepDone:
        HapticFeedback.mediumImpact();
      case SetTapResult.setDone:
        HapticFeedback.heavyImpact();
        if (context.mounted) {
          _toast(
            context,
            'تقبّل الله منك، أتممت المجموعة',
            Icons.check_circle_rounded,
          );
        }
      case SetTapResult.counted:
      case null:
        HapticFeedback.selectionClick();
    }
    if (context.mounted) _checkGoal(context, before, before + 1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = TasbihPalette.of(context);
    final session = data.session;
    final set = TasbihCatalog.setById(session?.setId);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.heroGradient,
        ),
        border: Border.all(
          color: p.gold.withValues(alpha: p.isDark ? 0.35 : 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: (p.isDark ? Colors.black : p.green).withValues(
              alpha: p.isDark ? 0.4 : 0.25,
            ),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned(
              left: -50,
              top: -50,
              child: CustomPaint(
                size: const Size(190, 190),
                painter: GeometricPatternPainter(
                  color: p.gold.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: -40,
              bottom: -40,
              child: CustomPaint(
                size: const Size(140, 140),
                painter: GeometricPatternPainter(
                  color: p.gold.withValues(alpha: 0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: set != null && session != null
                  ? _buildSet(context, ref, p, set, session)
                  : _buildPreset(context, ref, p),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreset(BuildContext context, WidgetRef ref, TasbihPalette p) {
    final preset = data.selected;
    final notifier = ref.read(tasbihProvider.notifier);
    return Column(
      children: [
        Row(
          children: [
            _HeroPill(icon: Icons.auto_awesome_rounded, text: 'الذكر الحالي'),
            const Spacer(),
            if (preset.cycles > 0)
              _HeroPill(
                icon: Icons.loop_rounded,
                text: 'الجولات ${preset.cycles}',
              ),
          ],
        ),
        const SizedBox(height: 14),
        _PhraseBlock(
          phrase: preset.phrase,
          virtue: preset.subtitle,
          source: preset.source,
        ),
        const SizedBox(height: 16),
        TasbihCounterRing(
          count: preset.count,
          target: preset.target,
          countKey: preset.id,
          onTap: () => _tapPreset(context, ref),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _HeroAction(
              icon: Icons.undo_rounded,
              label: 'تراجع',
              onTap: preset.count > 0
                  ? () {
                      HapticFeedback.lightImpact();
                      notifier.undo();
                    }
                  : null,
            ),
            const SizedBox(width: 18),
            _HeroAction(
              icon: Icons.refresh_rounded,
              label: 'تصفير',
              onTap: preset.count > 0
                  ? () {
                      HapticFeedback.lightImpact();
                      notifier.resetCount(preset.id);
                    }
                  : null,
            ),
            const SizedBox(width: 18),
            _HeroAction(
              icon: Icons.flag_rounded,
              label: preset.hasTarget ? 'الهدف ${preset.target}' : 'الهدف ∞',
              onTap: () async {
                final target = await showTargetSheet(
                  context,
                  current: preset.target,
                );
                if (target != null) {
                  await notifier.setTarget(preset.id, target);
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSet(
    BuildContext context,
    WidgetRef ref,
    TasbihPalette p,
    TasbihSet set,
    TasbihSession session,
  ) {
    final notifier = ref.read(tasbihProvider.notifier);
    final step = set.steps[session.stepIndex];
    final done = session.completed;
    return Column(
      children: [
        Row(
          children: [
            Flexible(
              child: _HeroPill(
                icon: Icons.playlist_play_rounded,
                text: set.title,
              ),
            ),
            const SizedBox(width: 8),
            const Spacer(),
            _HeroPill(
              icon: Icons.format_list_numbered_rounded,
              text: '${session.stepIndex + 1} من ${set.steps.length}',
            ),
          ],
        ),
        const SizedBox(height: 14),
        _StepsStrip(set: set, session: session),
        const SizedBox(height: 14),
        _PhraseBlock(
          phrase: step.phrase,
          virtue: set.virtue,
          source: set.source,
          compact: step.phrase.length > 40,
        ),
        const SizedBox(height: 16),
        TasbihCounterRing(
          count: session.stepCount,
          target: step.target,
          countKey: '${set.id}-${session.stepIndex}',
          caption: session.stepIndex + 1 < set.steps.length
              ? 'التالي: ${_short(set.steps[session.stepIndex + 1].phrase)}'
              : 'الخطوة الأخيرة',
          onTap: () => _tapSet(context, ref),
        ),
        if (done) ...[
          const SizedBox(height: 10),
          Text(
            'تقبّل الله · اضغط على الحلقة لتعيد المجموعة',
            style: TextStyle(
              color: p.gold,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _HeroAction(
              icon: Icons.undo_rounded,
              label: 'تراجع',
              onTap: (session.stepIndex > 0 || session.stepCount > 0)
                  ? () {
                      HapticFeedback.lightImpact();
                      notifier.setUndo();
                    }
                  : null,
            ),
            const SizedBox(width: 18),
            _HeroAction(
              icon: Icons.replay_rounded,
              label: 'من البداية',
              onTap: () {
                HapticFeedback.lightImpact();
                notifier.startSet(set.id);
              },
            ),
            const SizedBox(width: 18),
            _HeroAction(
              icon: Icons.close_rounded,
              label: 'إنهاء',
              onTap: notifier.stopSet,
            ),
          ],
        ),
      ],
    );
  }

  static String _short(String phrase) {
    final first = phrase.split('،').first.trim();
    return first.length > 22 ? '${first.substring(0, 22)}…' : first;
  }
}

class _PhraseBlock extends StatelessWidget {
  const _PhraseBlock({
    required this.phrase,
    this.virtue,
    this.source,
    this.compact = false,
  });

  final String phrase;
  final String? virtue;
  final String? source;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            phrase,
            key: ValueKey(phrase),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.arabicFont,
              fontSize: compact ? 21 : 29,
              height: 1.6,
              fontWeight: FontWeight.bold,
              color: p.onHero,
            ),
          ),
        ),
        if (virtue != null && virtue!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            virtue!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: p.onHero.withValues(alpha: 0.75),
            ),
          ),
        ],
        if (source != null && source!.isNotEmpty) ...[
          const SizedBox(height: 6),
          SourceChip(source: source!),
        ],
      ],
    );
  }
}

class _StepsStrip extends StatelessWidget {
  const _StepsStrip({required this.set, required this.session});

  final TasbihSet set;
  final TasbihSession session;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    return Row(
      children: [
        for (var i = 0; i < set.steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            flex: set.steps[i].target >= 10 ? 3 : 1,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: _stepProgress(i),
                    backgroundColor: p.onHero.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation(p.gold),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${set.steps[i].target}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == session.stepIndex
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: i == session.stepIndex
                        ? p.gold
                        : p.onHero.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  double _stepProgress(int i) {
    if (session.completed || i < session.stepIndex) return 1;
    if (i > session.stepIndex) return 0;
    return session.stepCount / set.steps[i].target;
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.onHero.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.onHero.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.gold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.onHero.withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    final enabled = onTap != null;
    final fg = p.onHero.withValues(alpha: enabled ? 0.95 : 0.35);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 78,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.onHero.withValues(alpha: enabled ? 0.12 : 0.05),
                    border: Border.all(
                      color: p.gold.withValues(alpha: enabled ? 0.35 : 0.12),
                    ),
                  ),
                  child: Icon(icon, size: 21, color: fg),
                ),
                const SizedBox(height: 6),
                ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
