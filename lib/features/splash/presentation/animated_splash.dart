import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../dhikr_library/presentation/widgets/home/geometric_pattern_painter.dart';
import 'crescent_logo_painter.dart';

/// Colours for the splash, chosen to match the native launch screen exactly
/// on the first frame (native follows the system light/dark setting).
class SplashPalette {
  const SplashPalette({
    required this.base,
    required this.glowCenter,
    required this.crescent,
    required this.gold,
    required this.text,
  });

  final Color base;
  final Color glowCenter;
  final Color crescent;
  final Color gold;
  final Color text;

  static const light = SplashPalette(
    base: AppColors.classicBackground, // #0F3D3A, same as native
    glowCenter: AppColors.classicPrimary, // #1A5C57
    crescent: Color(0xFFF5EFE3),
    gold: AppColors.classicAccent,
    text: AppColors.classicOnBackground,
  );

  static const dark = SplashPalette(
    base: AppColors.modernBackground, // #0A0B0D, same as native
    glowCenter: Color(0xFF1B1C21),
    crescent: Color(0xFFF5EFE3),
    gold: AppColors.modernPrimary,
    text: AppColors.modernOnBackground,
  );
}

/// Animated splash shown right after the native launch screen.
///
/// Timeline (intro):
///  • logo starts at the native size/position, then settles upward
///  • a soft radial glow and the eight-point star ornament bloom in
///  • the gold star pulses, ripples radiate from the crescent
///  • app name and verse rise in; a slim shimmer loader appears
///
/// [intro] drives the one-shot intro (0→1), [loop] repeats while loading.
class AnimatedSplash extends StatelessWidget {
  const AnimatedSplash({
    super.key,
    required this.intro,
    required this.loop,
    required this.palette,
  });

  final Animation<double> intro;
  final Animation<double> loop;
  final SplashPalette palette;

  /// Size of the logo box on the native launch screen, in logical pixels.
  /// Android 12+ draws the splash icon in a 240dp box; iOS shows the
  /// launch image at its 1x size (128pt).
  static double get nativeLogoBox =>
      defaultTargetPlatform == TargetPlatform.android ? 240 : 128;

  static double _seg(double t, double begin, double end,
      [Curve curve = Curves.easeOutCubic]) {
    if (t <= begin) return 0;
    if (t >= end) return 1;
    return curve.transform((t - begin) / (end - begin));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([intro, loop]),
      builder: (context, _) {
        final t = intro.value;
        final l = loop.value;

        final settle = _seg(t, 0.05, 0.55, Curves.easeInOutCubic);
        final bloom = _seg(t, 0.10, 0.65);
        final pattern = _seg(t, 0.15, 0.75);
        final starPop = _seg(t, 0.25, 0.60, Curves.easeOutBack);
        final title = _seg(t, 0.45, 0.85);
        final verse = _seg(t, 0.60, 0.95);
        final loader = _seg(t, 0.75, 1.0);
        final ripples = _seg(t, 0.30, 0.60);

        final logoBox = AnimatedSplash.nativeLogoBox;
        final logoScale = lerpDouble(1, 0.82, settle);
        final lift = lerpDouble(0, -56, settle);

        // Gentle breathing once the intro is done.
        final breathe = 1 + 0.025 * math.sin(l * 2 * math.pi) * settle;
        // Star: pops in the intro, then twinkles softly.
        final twinkle = 0.5 + 0.5 * math.sin(l * 2 * math.pi * 2);
        final starScale =
            1 + 0.6 * math.sin(starPop * math.pi) + 0.15 * twinkle * settle;
        final starGlow = (starPop * (0.6 + 0.4 * twinkle)).clamp(0.0, 1.0);

        return ColoredBox(
          color: palette.base,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Radial glow
              Opacity(
                opacity: bloom,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.12),
                      radius: 0.95,
                      colors: [
                        palette.glowCenter,
                        palette.base,
                      ],
                    ),
                  ),
                ),
              ),
              // Ornament + ripples + logo, centred like the native icon
              Center(
                child: Transform.translate(
                  offset: Offset(0, lift),
                  child: SizedBox.square(
                    dimension: logoBox,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        // Rotating eight-point star ornament
                        Transform.rotate(
                          angle: (l + t) * math.pi / 4,
                          child: Transform.scale(
                            scale: lerpDouble(0.55, 1.35, pattern),
                            child: CustomPaint(
                              size: Size.square(logoBox),
                              painter: GeometricPatternPainter(
                                color: palette.gold
                                    .withValues(alpha: 0.16 * pattern),
                                layers: 3,
                              ),
                            ),
                          ),
                        ),
                        // Ripples
                        if (ripples > 0)
                          CustomPaint(
                            size: Size.square(logoBox),
                            painter: _RipplePainter(
                              progress: l,
                              color: palette.gold,
                              strength: ripples,
                              baseRadius: logoBox * 0.2 * logoScale,
                            ),
                          ),
                        // Crescent logo
                        Transform.scale(
                          scale: logoScale * breathe,
                          child: CustomPaint(
                            size: Size.square(logoBox),
                            painter: CrescentLogoPainter(
                              crescentColor: palette.crescent,
                              starColor: palette.gold,
                              starScale: starScale,
                              starGlow: starGlow,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Title + verse
              Align(
                alignment: const Alignment(0, 0.38),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: title,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - title)),
                        child: Text(
                          AppStrings.appName,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicFont,
                            fontSize: 42,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: palette.text,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Gold divider that grows from the centre
                    Container(
                      width: 56 * title,
                      height: 1.5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(1),
                        gradient: LinearGradient(colors: [
                          palette.gold.withValues(alpha: 0),
                          palette.gold,
                          palette.gold.withValues(alpha: 0),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: verse * 0.75,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - verse)),
                        child: Text(
                          'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicFont,
                            fontSize: 17,
                            height: 1.6,
                            color: palette.text,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Slim shimmer loader
              Align(
                alignment: const Alignment(0, 0.86),
                child: Opacity(
                  opacity: loader,
                  child: _ShimmerBar(progress: l, color: palette.gold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter({
    required this.progress,
    required this.color,
    required this.strength,
    required this.baseRadius,
  });

  final double progress;
  final Color color;
  final double strength;
  final double baseRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const rings = 2;
    for (var i = 0; i < rings; i++) {
      final p = (progress + i / rings) % 1.0;
      final radius = baseRadius + p * size.shortestSide * 0.55;
      final alpha = (1 - p) * 0.35 * strength;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) =>
      old.progress != progress ||
      old.strength != strength ||
      old.baseRadius != baseRadius ||
      old.color != color;
}

class _ShimmerBar extends StatelessWidget {
  const _ShimmerBar({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const width = 72.0;
    const segment = 26.0;
    final x = -segment + (width + segment) * Curves.easeInOut.transform(progress);
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: width,
        height: 3,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: color.withValues(alpha: 0.18)),
            ),
            Positioned(
              left: x,
              top: 0,
              bottom: 0,
              width: segment,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    color.withValues(alpha: 0),
                    color,
                    color.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
