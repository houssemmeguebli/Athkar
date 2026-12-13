import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_spacing.dart';

enum PeriodTheme { morning, evening }

/// Featured hero card for Morning (sunlight rays) and Evening (moon & stars).
class FeaturedPeriodCard extends StatelessWidget {
  const FeaturedPeriodCard({
    super.key,
    required this.period,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  final PeriodTheme period;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMorning = period == PeriodTheme.morning;

    final colors = isMorning
        ? (isDark
            ? const [Color(0xFF92400E), Color(0xFF451A03)]
            : const [Color(0xFFF59E0B), Color(0xFFD97706)])
        : (isDark
            ? const [Color(0xFF1E1B4B), Color(0xFF090D1A)]
            : const [Color(0xFF312E81), Color(0xFF1E1B4B)]);

    final borderColor = isMorning
        ? const Color(0xFFFCD34D).withValues(alpha: isDark ? 0.45 : 0.65)
        : const Color(0xFFA5B4FC).withValues(alpha: 0.35);

    final badgeColor = isMorning
        ? const Color(0xFFFEF3C7).withValues(alpha: 0.22)
        : const Color(0xFFE0E7FF).withValues(alpha: 0.16);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          height: 158,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: colors,
            ),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // Atmospheric sunlight / night sky background artwork
                Positioned.fill(
                  child: CustomPaint(
                    painter: isMorning
                        ? SunlightPainter(isDark: isDark)
                        : const NightSkyPainter(),
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        textDirection: TextDirection.rtl,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Icon(
                              isMorning
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nights_stay_rounded,
                              color: isMorning
                                  ? const Color(0xFFFEF3C7)
                                  : const Color(0xFFE0E7FF),
                              size: 22,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$count ذكر',
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        title,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        textDirection: TextDirection.rtl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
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

class SunlightPainter extends CustomPainter {
  const SunlightPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.18, size.height * 0.24);

    // Soft outer sun glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFEF08A).withValues(alpha: isDark ? 0.38 : 0.55),
          const Color(0xFFFDE047).withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.72));
    canvas.drawCircle(center, size.width * 0.72, glowPaint);

    // Subtle radiating sunbeams
    final rayPaint = Paint()
      ..color = const Color(0xFFFEF9C3).withValues(alpha: isDark ? 0.10 : 0.16)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 9; i++) {
      final angle = (i * math.pi / 10) - 0.15;
      final start = Offset(
        center.dx + math.cos(angle) * 26,
        center.dy + math.sin(angle) * 26,
      );
      final end = Offset(
        center.dx + math.cos(angle) * (size.width * 0.68),
        center.dy + math.sin(angle) * (size.width * 0.68),
      );
      canvas.drawLine(start, end, rayPaint);
    }

    // Inner bright sun disc
    final sunPaint = Paint()
      ..color = const Color(0xFFFEF3C7).withValues(alpha: isDark ? 0.25 : 0.36);
    canvas.drawCircle(center, 22, sunPaint);
  }

  @override
  bool shouldRepaint(covariant SunlightPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class NightSkyPainter extends CustomPainter {
  const NightSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final moonCenter = Offset(size.width * 0.20, size.height * 0.28);

    // Moonlight halo
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFC7D2FE).withValues(alpha: 0.28),
          const Color(0xFF818CF8).withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: moonCenter, radius: size.width * 0.58));
    canvas.drawCircle(moonCenter, size.width * 0.58, haloPaint);

    // Crescent moon via path difference
    final outerMoon = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: 18));
    final innerCut = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(moonCenter.dx + 7, moonCenter.dy - 4),
          radius: 15,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outerMoon, innerCut);
    final moonPaint = Paint()
      ..color = const Color(0xFFFEF3C7).withValues(alpha: 0.35);
    canvas.drawPath(crescent, moonPaint);

    // Twinkling stars
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.65);
    final faintStarPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);

    final brightStars = [
      Offset(size.width * 0.42, size.height * 0.18),
      Offset(size.width * 0.58, size.height * 0.34),
      Offset(size.width * 0.14, size.height * 0.62),
      Offset(size.width * 0.35, size.height * 0.46),
    ];
    for (final pt in brightStars) {
      _drawSparkle(canvas, pt, 4.5, starPaint);
    }

    final dots = [
      Offset(size.width * 0.50, size.height * 0.14),
      Offset(size.width * 0.68, size.height * 0.20),
      Offset(size.width * 0.26, size.height * 0.52),
      Offset(size.width * 0.46, size.height * 0.66),
      Offset(size.width * 0.76, size.height * 0.44),
    ];
    for (final dot in dots) {
      canvas.drawCircle(dot, 1.4, faintStarPaint);
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
