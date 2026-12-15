import 'package:flutter/material.dart';

/// Vector version of the app's crescent logo, drawn on the same 512×512 grid
/// as the native splash image so the Flutter splash picks up exactly where
/// the native one leaves off.
class CrescentLogoPainter extends CustomPainter {
  const CrescentLogoPainter({
    required this.crescentColor,
    required this.starColor,
    this.starScale = 1,
    this.starGlow = 0,
  });

  final Color crescentColor;
  final Color starColor;

  /// Scale of the gold star dot (1 = original size).
  final double starScale;

  /// 0..1 strength of the soft halo around the star dot.
  final double starGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 512;
    final dx = (size.width - 512 * k) / 2;
    final dy = (size.height - 512 * k) / 2;
    Offset p(double x, double y) => Offset(dx + x * k, dy + y * k);

    final outer = Path()
      ..addOval(Rect.fromCircle(center: p(265.7, 256), radius: 94.7 * k));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: p(293.4, 256), radius: 88.5 * k));
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(crescent, Paint()..color = crescentColor);

    final starCenter = p(311, 196);
    if (starGlow > 0) {
      canvas.drawCircle(
        starCenter,
        26 * k,
        Paint()
          ..color = starColor.withValues(alpha: 0.45 * starGlow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 14 * k),
      );
    }
    canvas.drawCircle(starCenter, 8.2 * k * starScale, Paint()..color = starColor);
  }

  @override
  bool shouldRepaint(covariant CrescentLogoPainter old) =>
      old.crescentColor != crescentColor ||
      old.starColor != starColor ||
      old.starScale != starScale ||
      old.starGlow != starGlow;
}
