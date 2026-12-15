import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_typography.dart';
import '../../data/models/tasbih_preset.dart';
import '../../data/repositories/tasbih_repository.dart';
import '../../data/tasbih_catalog.dart';
import 'tasbih_style.dart';

// ── Daily goal & streak ───────────────────────────────────────────────

class TasbihGoalCard extends StatelessWidget {
  const TasbihGoalCard({
    super.key,
    required this.data,
    required this.onEditGoal,
  });

  final TasbihStateData data;
  final VoidCallback onEditGoal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final today = data.todayTotal;
    final goal = data.dailyGoal;
    final progress = goal > 0 ? (today / goal).clamp(0.0, 1.0) : 0.0;
    final met = data.goalMetToday;
    final streak = data.currentStreak;

    return TasbihCard(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: progress),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: v,
                          strokeWidth: 7,
                          strokeCap: StrokeCap.round,
                          backgroundColor: p.accent.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation(
                            met ? p.gold : p.accent,
                          ),
                        ),
                      ),
                    ),
                    met
                        ? Icon(
                            Icons.emoji_events_rounded,
                            color: p.gold,
                            size: 30,
                          )
                        : Text(
                            '${(progress * 100).round()}%',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'هدف اليوم',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: formatCount(today),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: p.onSurface,
                            ),
                          ),
                          TextSpan(
                            text: '  من ${formatCount(goal)}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      met
                          ? 'أحسنت، بلغت هدفك اليوم'
                          : 'بقي ${formatCount(goal - today)} لبلوغ هدفك',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: met ? p.gold : p.muted,
                        fontWeight: met ? FontWeight.w600 : null,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'تعديل الهدف',
                onPressed: onEditGoal,
                style: IconButton.styleFrom(
                  backgroundColor: p.accent.withValues(alpha: 0.12),
                  foregroundColor: p.accent,
                ),
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFF97316),
                  value: '$streak',
                  label: 'سلسلة الأيام',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.military_tech_rounded,
                  iconColor: p.gold,
                  value: '${data.bestStreak}',
                  label: 'أفضل سلسلة',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.all_inclusive_rounded,
                  iconColor: p.accent,
                  value: formatCount(data.lifetimeTotal),
                  label: 'المجموع الكلي',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: p.isDark ? 0.08 : 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }
}

// ── Last 7 days chart ─────────────────────────────────────────────────

class TasbihWeekCard extends StatelessWidget {
  const TasbihWeekCard({super.key, required this.data});

  final TasbihStateData data;

  static const _dayNames = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final values = data.lastDays(7);
    final now = DateTime.now();
    final days = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final weekTotal = values.fold<int>(0, (a, b) => a + b);
    final maxValue = [
      ...values,
      data.dailyGoal,
      1,
    ].reduce((a, b) => a > b ? a : b);

    TasbihPreset? top;
    for (final preset in data.presets) {
      if (preset.total > 0 && (top == null || preset.total > top.total)) {
        top = preset;
      }
    }

    return TasbihCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'آخر 7 أيام',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _MiniMetric(label: 'المجموع', value: formatCount(weekTotal)),
              const SizedBox(width: 16),
              _MiniMetric(
                label: 'المعدل',
                value: formatCount((weekTotal / 7).round()),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const labelSpace = 44.0;
                final barArea = constraints.maxHeight - labelSpace;
                final goalY = data.dailyGoal > 0
                    ? barArea * (data.dailyGoal / maxValue)
                    : null;
                return Stack(
                  children: [
                    if (goalY != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 24 + goalY,
                        child: _DashedLine(
                          color: p.gold.withValues(alpha: 0.7),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: _Bar(
                              value: values[i],
                              height: barArea * (values[i] / maxValue),
                              label: i == 6
                                  ? 'اليوم'
                                  : _dayNames[days[i].weekday - 1],
                              isToday: i == 6,
                              metGoal:
                                  data.dailyGoal > 0 &&
                                  values[i] >= data.dailyGoal,
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Legend(color: p.gold, label: 'هدف اليوم', dashed: true),
              Text(
                'أيام نشطة: ${data.activeDaysLast30} من 30',
                style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          ),
          if (top != null) ...[
            Divider(height: 24, color: p.border),
            Row(
              children: [
                Icon(Icons.star_rounded, color: p.gold, size: 18),
                const SizedBox(width: 6),
                Text(
                  'الأكثر ذكراً: ',
                  style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                ),
                Expanded(
                  child: Text(
                    top.phrase,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.arabicFont,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  formatCount(top.total),
                  style: theme.textTheme.labelLarge?.copyWith(color: p.accent),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: p.accent,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: p.muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.value,
    required this.height,
    required this.label,
    required this.isToday,
    required this.metGoal,
  });

  final int value;
  final double height;
  final String label;
  final bool isToday;
  final bool metGoal;

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    final color = isToday ? p.gold : p.accent;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          value == 0 ? '' : _compact(value),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isToday ? p.gold : p.muted,
          ),
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(end: height),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, h, __) => Container(
            width: 18,
            height: h < 4 ? 4 : h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: value == 0
                    ? [
                        p.onSurface.withValues(alpha: 0.08),
                        p.onSurface.withValues(alpha: 0.08),
                      ]
                    : [color.withValues(alpha: metGoal ? 0.85 : 0.45), color],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 18,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
              color: isToday ? p.gold : p.muted,
            ),
          ),
        ),
      ],
    );
  }

  static String _compact(int n) {
    if (n >= 10000) return '${(n / 1000).round()}k';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1.6,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(color)),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 5.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dash * 2) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dash).clamp(0, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.color != color;
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          child: dashed
              ? _DashedLine(color: color)
              : Container(height: 3, color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: p.muted)),
      ],
    );
  }
}

// ── Guided sets ──────────────────────────────────────────────────────

class TasbihSetsRow extends StatelessWidget {
  const TasbihSetsRow({
    super.key,
    required this.activeSetId,
    required this.onStart,
  });

  final String? activeSetId;
  final ValueChanged<TasbihSet> onStart;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: TasbihCatalog.sets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final set = TasbihCatalog.sets[i];
          return _SetCard(
            set: set,
            active: set.id == activeSetId,
            onTap: () => onStart(set),
          );
        },
      ),
    );
  }
}

class _SetCard extends StatelessWidget {
  const _SetCard({
    required this.set,
    required this.active,
    required this.onTap,
  });

  final TasbihSet set;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final steps = set.steps.map((s) => '${s.target}').join(' · ');
    return SizedBox(
      width: 228,
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: active ? p.gold : p.border,
            width: active ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        active
                            ? Icons.graphic_eq_rounded
                            : Icons.playlist_play_rounded,
                        color: p.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Spacer(),
                    Flexible(
                      flex: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (active ? p.gold : p.accent).withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          active ? 'جارية' : steps,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: active ? p.gold : p.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  set.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  set.when,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                ),
                const Spacer(),
                Text(
                  set.virtue,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.4,
                    color: p.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 6),
                SourceChip(source: set.source),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Suggested adhkar ─────────────────────────────────────────────────

class SuggestedDhikrCard extends StatelessWidget {
  const SuggestedDhikrCard({
    super.key,
    required this.dhikr,
    required this.added,
    required this.onAdd,
  });

  final SuggestedDhikr dhikr;
  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    return TasbihCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            dhikr.phrase,
            style: TextStyle(
              fontFamily: AppTypography.arabicFont,
              fontSize: 19,
              height: 1.7,
              fontWeight: FontWeight.bold,
              color: p.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.format_quote_rounded,
                  size: 16,
                  color: p.gold,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  dhikr.virtue,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.5,
                    color: p.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Flexible(flex: 6, child: SourceChip(source: dhikr.source)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '× ${dhikr.target}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Spacer(),
              added
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: p.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'في أذكاري',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: p.accent,
                          ),
                        ),
                      ],
                    )
                  : FilledButton.tonalIcon(
                      onPressed: onAdd,
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent.withValues(alpha: 0.12),
                        foregroundColor: p.accent,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('أضف'),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}
