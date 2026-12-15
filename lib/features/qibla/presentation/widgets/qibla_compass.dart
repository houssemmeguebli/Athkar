import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../data/qibla_math.dart';

/// Colour used for the "facing the Qibla" state in both themes.
const qiblaAlignedColor = Color(0xFF10B981);

/// Compass dial that turns with the phone, with the Kaaba marked at the
/// Qibla bearing and a fixed pointer at the top showing where the phone faces.
class QiblaCompass extends StatelessWidget {
  const QiblaCompass({
    super.key,
    required this.heading,
    required this.qiblaBearing,
    required this.aligned,
    required this.live,
    required this.size,
  });

  /// Where the top of the phone points, degrees from true north.
  final double heading;
  final double qiblaBearing;
  final bool aligned;

  /// False when there is no heading sensor: the dial is shown north-up.
  final bool live;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final primary = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final face = isDark ? AppColors.modernSurface : Colors.white;
    final ink = theme.colorScheme.onSurface;
    final subtle = isDark ? AppColors.modernSubtle : AppColors.classicSubtle;
    final font = theme.textTheme.bodyMedium?.fontFamily;
    final pointerColor = aligned ? qiblaAlignedColor : primary;
    final delta = QiblaMath.delta(heading, qiblaBearing);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft halo, green once aligned.
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: size - 8,
            height: size - 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (aligned ? qiblaAlignedColor : accent)
                      .withValues(alpha: aligned ? 0.45 : (isDark ? 0.10 : 0.18)),
                  blurRadius: aligned ? 42 : 28,
                  spreadRadius: aligned ? 4 : 0,
                ),
              ],
            ),
          ),
          Transform.rotate(
            angle: -heading * math.pi / 180,
            child: CustomPaint(
              size: Size.square(size),
              painter: _DialPainter(
                qiblaBearing: qiblaBearing,
                face: face,
                ring: aligned
                    ? qiblaAlignedColor
                    : (isDark ? ext.cardBorderColor : accent),
                ink: ink,
                subtle: subtle,
                accent: accent,
                north: const Color(0xFFD9534F),
                needle: aligned ? qiblaAlignedColor : accent,
                kaabaBand: accent,
                font: font,
                isDark: isDark,
              ),
            ),
          ),
          CustomPaint(
            size: Size.square(size),
            painter: _PointerPainter(color: pointerColor),
          ),
          // Centre hub: what is left to turn, or a check mark.
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: size * 0.25,
            height: size * 0.25,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: aligned ? qiblaAlignedColor : face,
              border: Border.all(
                color: aligned ? qiblaAlignedColor : accent.withValues(alpha: 0.7),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: aligned
                  ? Icon(
                      Icons.check_rounded,
                      key: const ValueKey('ok'),
                      color: Colors.white,
                      size: size * 0.12,
                    )
                  : Text(
                      live ? '${delta.abs().round()}°' : '${qiblaBearing.round()}°',
                      key: const ValueKey('deg'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: font,
                        fontSize: size * 0.062,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.qiblaBearing,
    required this.face,
    required this.ring,
    required this.ink,
    required this.subtle,
    required this.accent,
    required this.north,
    required this.needle,
    required this.kaabaBand,
    required this.font,
    required this.isDark,
  });

  final double qiblaBearing;
  final Color face;
  final Color ring;
  final Color ink;
  final Color subtle;
  final Color accent;
  final Color north;
  final Color needle;
  final Color kaabaBand;
  final String? font;
  final bool isDark;

  static Offset _polar(Offset c, double r, double deg) {
    final a = (deg - 90) * math.pi / 180;
    return c + Offset(math.cos(a), math.sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.width / 2 - 6;
    final s = size.width / 300; // scale relative to a 300 px dial

    // Face.
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            face,
            Color.lerp(face, accent, isDark ? 0.05 : 0.08)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: outer)),
    );
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * s
        ..color = ring,
    );
    canvas.drawCircle(
      c,
      outer * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = subtle.withValues(alpha: 0.25),
    );

    // Ticks every 5 degrees.
    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      final mid = d % 15 == 0;
      final len = (major ? 14.0 : (mid ? 9.0 : 5.0)) * s;
      final p = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (major ? 2.2 : 1.2) * s
        ..color = d == 0
            ? north
            : (major ? ink.withValues(alpha: 0.75) : subtle.withValues(alpha: 0.6));
      final r1 = outer - 8 * s;
      canvas.drawLine(_polar(c, r1, d.toDouble()), _polar(c, r1 - len, d.toDouble()), p);
    }

    // Cardinal letters and degree numbers, upright towards the rim.
    const cardinals = {0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    for (var d = 0; d < 360; d += 30) {
      final label = cardinals[d];
      final isCardinal = label != null;
      final tp = TextPainter(
        text: TextSpan(
          text: label ?? '$d',
          style: TextStyle(
            fontFamily: font,
            fontSize: (isCardinal ? 20 : 11) * s,
            fontWeight: isCardinal ? FontWeight.w700 : FontWeight.w500,
            color: d == 0
                ? north
                : (isCardinal ? ink : subtle),
            height: 1,
          ),
        ),
        textDirection: isCardinal ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      final r = outer - (isCardinal ? 40 : 34) * s;
      final pos = _polar(c, r, d.toDouble());
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(d * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Needle towards the Kaaba.
    final hub = 38 * s;
    final kaabaR = outer * 0.62;
    final tip = _polar(c, kaabaR - 16 * s, qiblaBearing);
    final base = _polar(c, hub, qiblaBearing);
    canvas.drawLine(
      base,
      tip,
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4 * s
        ..shader = LinearGradient(
          colors: [needle.withValues(alpha: 0.25), needle],
        ).createShader(Rect.fromPoints(base, tip)),
    );

    // Kaaba glyph, kept upright relative to its spoke.
    final kPos = _polar(c, kaabaR, qiblaBearing);
    final k = 26 * s;
    canvas.save();
    canvas.translate(kPos.dx, kPos.dy);
    canvas.rotate(qiblaBearing * math.pi / 180);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: k, height: k),
      Radius.circular(4 * s),
    );
    canvas.drawRRect(
      body.shift(Offset(0, 2 * s)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * s),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF1B1B1B));
    canvas.drawRect(
      Rect.fromLTWH(-k / 2, -k / 2 + k * 0.24, k, k * 0.14),
      Paint()..color = kaabaBand,
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..color = kaabaBand.withValues(alpha: 0.9),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.qiblaBearing != qiblaBearing ||
      old.ring != ring ||
      old.needle != needle ||
      old.face != face ||
      old.ink != ink;
}

/// Fixed pointer at the top of the dial: the direction the phone faces.
class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 300;
    final cx = size.width / 2;
    final path = Path()
      ..moveTo(cx - 11 * s, 0)
      ..lineTo(cx + 11 * s, 0)
      ..lineTo(cx, 18 * s)
      ..close();
    canvas.drawPath(
      path.shift(Offset(0, 1.5 * s)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 * s),
    );
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter old) => old.color != color;
}
