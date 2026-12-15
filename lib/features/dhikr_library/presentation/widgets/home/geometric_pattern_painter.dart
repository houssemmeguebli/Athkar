import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decorative Islamic eight-point star (Rub el Hizb) outline, drawn as
/// concentric layers. Used as a subtle background ornament on home cards.
class GeometricPatternPainter extends CustomPainter {
  const GeometricPatternPainter({required this.color, this.layers = 3});

  final Color color;
  final int layers;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.shortestSide / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (var i = 0; i < layers; i++) {
      final r = maxR * (1 - i * 0.28);
      if (r <= 0) break;
      canvas.drawPath(_square(center, r, 0), paint);
      canvas.drawPath(_square(center, r, math.pi / 4), paint);
    }
    canvas.drawCircle(center, maxR * 0.18, paint);
  }

  Path _square(Offset c, double r, double rotation) {
    final path = Path();
    for (var k = 0; k < 4; k++) {
      final a = rotation + k * math.pi / 2 + math.pi / 4;
      final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      if (k == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant GeometricPatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.layers != layers;
}
