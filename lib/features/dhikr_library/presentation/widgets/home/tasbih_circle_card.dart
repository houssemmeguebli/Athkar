import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme_extension.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../tasbih/presentation/providers/tasbih_providers.dart';
import 'geometric_pattern_painter.dart';

class _TasbihDhikr {
  const _TasbihDhikr(this.text, this.target);

  final String text;
  final int target;
}

/// حلقة التسبيح: a compact tap counter for three core azkar, with a circular
/// progress ring, animated count and haptic feedback. Each tap also counts
/// toward today's total and stats on the Tasbih page.
class TasbihCircleCard extends ConsumerStatefulWidget {
  const TasbihCircleCard({super.key});

  @override
  ConsumerState<TasbihCircleCard> createState() => _TasbihCircleCardState();
}

class _TasbihCircleCardState extends ConsumerState<TasbihCircleCard>
    with SingleTickerProviderStateMixin {
  static const _azkar = [
    _TasbihDhikr('سُبْحَانَ اللَّه', 33),
    _TasbihDhikr('الْحَمْدُ لِلَّه', 33),
    _TasbihDhikr('أَسْتَغْفِرُ اللَّه', 100),
  ];

  final _counts = List<int>.filled(_azkar.length, 0);
  int _selected = 0;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  _TasbihDhikr get _current => _azkar[_selected];
  int get _count => _counts[_selected];

  void _increment() {
    final target = _current.target;
    setState(() {
      // Start a fresh round after a completed one.
      _counts[_selected] = _count >= target ? 1 : _count + 1;
    });
    if (_count == target) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _pulse.forward(from: 0);
    ref.read(tasbihProvider.notifier).recordExternalTap();
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() => _counts[_selected] = 0);
  }

  void _select(int index) {
    if (index == _selected) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;

    final green = isDark ? const Color(0xFF2F8F86) : AppColors.classicPrimary;
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final done = _count >= _current.target;
    final progress = (_count / _current.target).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? ext.cardBorderColor : gold.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : green).withValues(
              alpha: isDark ? 0.35 : 0.10,
            ),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -36,
              child: CustomPaint(
                size: const Size(140, 140),
                painter: GeometricPatternPainter(
                  color: gold.withValues(alpha: isDark ? 0.08 : 0.14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(theme, green, gold),
                  const SizedBox(height: AppSpacing.md),
                  _buildSelector(theme, green, gold, isDark),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: _buildCounter(
                      theme,
                      green,
                      gold,
                      isDark,
                      progress,
                      done,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    done
                        ? 'تقبّل الله ذكرك · اضغط لبدء جولة جديدة'
                        : 'اضغط على الحلقة للتسبيح',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: done
                          ? gold
                          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      fontWeight: done ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, Color green, Color gold) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: green.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.blur_circular_rounded, color: green, size: 22),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'حَلْقَة التَّسْبِيح',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'الهدف ${_current.target} مرة',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: _count == 0 ? null : _reset,
          style: TextButton.styleFrom(
            foregroundColor: green,
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('تصفير'),
        ),
      ],
    );
  }

  Widget _buildSelector(ThemeData theme, Color green, Color gold, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: green.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _azkar.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _select(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == _selected
                        ? (isDark ? theme.colorScheme.surface : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: i == _selected
                          ? gold.withValues(alpha: 0.6)
                          : Colors.transparent,
                    ),
                    boxShadow: i == _selected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    _azkar[i].text,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicFont,
                      fontSize: 15,
                      height: 1.5,
                      fontWeight: i == _selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: i == _selected
                          ? green
                          : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCounter(
    ThemeData theme,
    Color green,
    Color gold,
    bool isDark,
    double progress,
    bool done,
  ) {
    const size = 210.0;
    final ringColor = done ? gold : green;

    return Semantics(
      button: true,
      label: '${_current.text}، $_count من ${_current.target}',
      child: GestureDetector(
        onTap: _increment,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            // Quick press-in then release.
            final t = _pulse.value;
            final scale = 1 - 0.04 * math.sin(t * math.pi);
            return Transform.scale(scale: scale, child: child);
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Smoothly animated progress ring.
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, __) => CustomPaint(
                    size: const Size(size, size),
                    painter: _RingPainter(
                      progress: value,
                      color: ringColor,
                      trackColor: green.withValues(alpha: 0.10),
                      glowColor: gold,
                    ),
                  ),
                ),
                // Inner tappable disc.
                Container(
                  width: size - 44,
                  height: size - 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: isDark
                          ? const [Color(0xFF1C1D21), AppColors.modernSurface]
                          : const [
                              AppColors.classicPrimary,
                              AppColors.classicBackground,
                            ],
                    ),
                    border: Border.all(
                      color: gold.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.black : green).withValues(
                          alpha: 0.28,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.35),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '$_count',
                          key: ValueKey('$_selected-$_count'),
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            height: 1.1,
                            color: isDark
                                ? AppColors.modernOnSurface
                                : AppColors.classicOnPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        '/ ${_current.target}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: gold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          _current.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicFont,
                            fontSize: 15,
                            color:
                                (isDark
                                        ? AppColors.modernOnSurface
                                        : AppColors.classicOnPrimary)
                                    .withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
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

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.glowColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );

    // Bead at the tip of the progress arc.
    final angle = -math.pi / 2 + sweep;
    final tip = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(
      tip,
      stroke * 0.9,
      Paint()
        ..color = glowColor.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(tip, stroke * 0.55, Paint()..color = glowColor);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.glowColor != glowColor;
}
