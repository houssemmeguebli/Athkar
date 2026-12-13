import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/tasbih_preset.dart';

class TasbihProgressRing extends StatefulWidget {
  const TasbihProgressRing({
    super.key,
    required this.preset,
    required this.onTap,
  });

  final TasbihPreset preset;
  final VoidCallback onTap;

  @override
  State<TasbihProgressRing> createState() => _TasbihProgressRingState();
}

class _TasbihProgressRingState extends State<TasbihProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 160),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    _pulseCtrl.forward().then((_) {
      if (mounted) _pulseCtrl.reverse();
    });
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final completed = widget.preset.isCompleted;

    final primaryAccent = completed
        ? const Color(0xFF10B981)
        : (isDark ? AppColors.modernAccent : AppColors.classicPrimary);
    final secondaryAccent = completed
        ? const Color(0xFF34D399)
        : (isDark ? const Color(0xFFFDE68A) : AppColors.classicAccent);

    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.preset.progress),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (context, animatedProgress, _) {
            return SizedBox(
              width: 236,
              height: 236,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft outer ambient glow
                  Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          primaryAccent.withValues(alpha: isDark ? 0.14 : 0.10),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  // Custom ring with ticks, gradient arc, and tip dot
                  CustomPaint(
                    size: const Size(236, 236),
                    painter: _TasbihRingPainter(
                      progress: animatedProgress,
                      trackColor: theme.colorScheme.onSurface
                          .withValues(alpha: isDark ? 0.10 : 0.08),
                      tickColor: theme.colorScheme.onSurface
                          .withValues(alpha: isDark ? 0.14 : 0.12),
                      startColor: primaryAccent,
                      endColor: secondaryAccent,
                    ),
                  ),

                  // Inner tap disc
                  Container(
                    width: 176,
                    height: 176,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.surface,
                      border: Border.all(
                        color: primaryAccent.withValues(alpha: 0.18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.35)
                              : primaryAccent.withValues(alpha: 0.12),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${widget.preset.count}',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            height: 1.05,
                            color: completed
                                ? const Color(0xFF10B981)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.preset.hasTarget
                              ? 'من ${widget.preset.target}'
                              : 'تسبيح مفتوح',
                          textDirection: TextDirection.rtl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primaryAccent.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            completed
                                ? 'ما شاء الله • اكتمل'
                                : (widget.preset.hasTarget
                                    ? '${(animatedProgress * 100).round()}%'
                                    : 'اضغط للتسبيح'),
                            textDirection: TextDirection.rtl,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: primaryAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TasbihRingPainter extends CustomPainter {
  const _TasbihRingPainter({
    required this.progress,
    required this.trackColor,
    required this.tickColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final Color trackColor;
  final Color tickColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 14;
    const strokeWidth = 11.0;

    // Subtle outer ticks
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    const tickCount = 36;
    for (var i = 0; i < tickCount; i++) {
      final angle = (2 * math.pi * i) / tickCount - math.pi / 2;
      final innerR = radius + 9;
      final outerR = radius + (i % 3 == 0 ? 13 : 11);
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * innerR,
            center.dy + math.sin(angle) * innerR),
        Offset(center.dx + math.cos(angle) * outerR,
            center.dy + math.sin(angle) * outerR),
        tickPaint,
      );
    }

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);

    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, arcPaint);

    // Glowing dot at the arc tip
    final tipAngle = -math.pi / 2 + sweepAngle;
    final tipOffset = Offset(
      center.dx + math.cos(tipAngle) * radius,
      center.dy + math.sin(tipAngle) * radius,
    );
    final tipGlow = Paint()..color = endColor.withValues(alpha: 0.45);
    final tipCore = Paint()..color = Colors.white;
    canvas.drawCircle(tipOffset, 8, tipGlow);
    canvas.drawCircle(tipOffset, 3.8, tipCore);
  }

  @override
  bool shouldRepaint(covariant _TasbihRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.startColor != startColor ||
      oldDelegate.endColor != endColor;
}
