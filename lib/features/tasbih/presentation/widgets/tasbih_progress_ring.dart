import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tasbih_style.dart';

/// Large tappable counter ring drawn on the hero gradient: gold progress arc
/// with a bead at its tip, tick marks, and an animated count.
class TasbihCounterRing extends StatefulWidget {
  const TasbihCounterRing({
    super.key,
    required this.count,
    required this.target,
    required this.onTap,
    this.caption,
    this.size = 232,
    this.countKey,
  });

  final int count;

  /// 0 means an open count (ring loops every 100).
  final int target;
  final VoidCallback onTap;
  final String? caption;
  final double size;

  /// Changes the switcher key so the count animates per dhikr.
  final Object? countKey;

  @override
  State<TasbihCounterRing> createState() => _TasbihCounterRingState();
}

class _TasbihCounterRingState extends State<TasbihCounterRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _tap() {
    _pulse.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final p = TasbihPalette.of(context);
    final hasTarget = widget.target > 0;
    final done = hasTarget && widget.count >= widget.target;
    final progress = hasTarget
        ? (widget.count / widget.target).clamp(0.0, 1.0)
        : (widget.count % 100) / 100.0;
    final size = widget.size;
    final onHero = p.onHero;
    const success = Color(0xFF34D399);

    return Semantics(
      button: true,
      label: hasTarget
          ? '${widget.count} من ${widget.target}'
          : '${widget.count}',
      child: GestureDetector(
        onTap: _tap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final scale = 1 - 0.045 * math.sin(_pulse.value * math.pi);
            return Transform.scale(scale: scale, child: child);
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft glow behind the disc.
                Container(
                  width: size * 0.92,
                  height: size * 0.92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        p.gold.withValues(alpha: 0.18),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, __) => CustomPaint(
                    size: Size(size, size),
                    painter: _RingPainter(
                      progress: value,
                      arcColor: done ? success : p.gold,
                      trackColor: onHero.withValues(alpha: 0.12),
                      tickColor: onHero.withValues(alpha: 0.22),
                    ),
                  ),
                ),
                Container(
                  width: size - 62,
                  height: size - 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        onHero.withValues(alpha: 0.13),
                        onHero.withValues(alpha: 0.04),
                      ],
                    ),
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.3),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '${widget.count}',
                          key: ValueKey('${widget.countKey}-${widget.count}'),
                          style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.bold,
                            height: 1.05,
                            color: onHero,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasTarget ? 'من ${widget.target}' : '∞',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.gold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (done ? success : p.gold).withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          done
                              ? 'ما شاء الله · اكتمل'
                              : (widget.caption ?? 'اضغط للتسبيح'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: done ? success : p.gold,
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
    required this.arcColor,
    required this.trackColor,
    required this.tickColor,
  });

  final double progress;
  final Color arcColor;
  final Color trackColor;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // 33 beads around the ring, like a misbaha.
    final tick = Paint()..color = tickColor;
    const beads = 33;
    for (var i = 0; i < beads; i++) {
      final a = 2 * math.pi * i / beads - math.pi / 2;
      final r = radius + 13;
      canvas.drawCircle(
        Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a)),
        i % 11 == 0 ? 2.4 : 1.5,
        tick,
      );
    }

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
        ..shader = SweepGradient(
          colors: [arcColor.withValues(alpha: 0.55), arcColor],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );

    final angle = -math.pi / 2 + sweep;
    final tip = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(
      tip,
      stroke,
      Paint()
        ..color = arcColor.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(tip, stroke * 0.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.arcColor != arcColor ||
      old.trackColor != trackColor ||
      old.tickColor != tickColor;
}
