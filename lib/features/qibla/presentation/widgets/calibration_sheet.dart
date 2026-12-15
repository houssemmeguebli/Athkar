import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';

/// Bottom sheet that shows how to calibrate the compass with a figure-8 motion.
Future<void> showCompassCalibrationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const Directionality(
      textDirection: TextDirection.rtl,
      child: _CalibrationSheet(),
    ),
  );
}

class _CalibrationSheet extends StatelessWidget {
  const _CalibrationSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppStrings.qiblaCalibrateTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              width: 220,
              child: FigureEightAnimation(color: accent),
            ),
            const SizedBox(height: 16),
            for (final step in AppStrings.qiblaCalibrateSteps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Icon(Icons.circle, size: 7, color: accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(step, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor:
                      isDark ? AppColors.modernOnPrimary : Colors.white,
                ),
                child: const Text(AppStrings.qiblaCalibrateDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A phone icon travelling along a figure-8 path.
class FigureEightAnimation extends StatefulWidget {
  const FigureEightAnimation({super.key, required this.color});

  final Color color;

  @override
  State<FigureEightAnimation> createState() => _FigureEightAnimationState();
}

class _FigureEightAnimationState extends State<FigureEightAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        Offset at(double t) {
          final a = t * 2 * math.pi;
          // Lemniscate of Gerono, scaled to the box.
          return Offset(
            w / 2 + math.cos(a) * (w / 2 - 18),
            h / 2 + math.sin(2 * a) / 2 * (h - 36),
          );
        }

        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final p = at(_c.value);
            final ahead = at(_c.value + 0.01);
            final angle = math.atan2(ahead.dy - p.dy, ahead.dx - p.dx);
            return Stack(
              children: [
                CustomPaint(
                  size: Size(w, h),
                  painter: _PathPainter(at: at, color: widget.color),
                ),
                Positioned(
                  left: p.dx - 14,
                  top: p.dy - 14,
                  child: Transform.rotate(
                    angle: angle + math.pi / 2,
                    child: Icon(
                      Icons.smartphone_rounded,
                      size: 28,
                      color: widget.color,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.at, required this.color});

  final Offset Function(double t) at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= 120; i++) {
      final p = at(i / 120);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.3),
    );
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.color != color;
}
