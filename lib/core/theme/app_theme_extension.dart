import 'package:flutter/material.dart';

enum ProgressIndicatorStyle { dot, ring }

class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    required this.fullscreenBackground,
    required this.arabicTextColor,
    required this.transliterationColor,
    required this.progressIndicatorStyle,
    required this.cardBorderColor,
  });

  final Color fullscreenBackground;
  final Color arabicTextColor;
  final Color transliterationColor;
  final ProgressIndicatorStyle progressIndicatorStyle;
  final Color cardBorderColor;

  @override
  AppThemeExtension copyWith({
    Color? fullscreenBackground,
    Color? arabicTextColor,
    Color? transliterationColor,
    ProgressIndicatorStyle? progressIndicatorStyle,
    Color? cardBorderColor,
  }) =>
      AppThemeExtension(
        fullscreenBackground: fullscreenBackground ?? this.fullscreenBackground,
        arabicTextColor: arabicTextColor ?? this.arabicTextColor,
        transliterationColor: transliterationColor ?? this.transliterationColor,
        progressIndicatorStyle: progressIndicatorStyle ?? this.progressIndicatorStyle,
        cardBorderColor: cardBorderColor ?? this.cardBorderColor,
      );

  @override
  AppThemeExtension lerp(AppThemeExtension? other, double t) {
    if (other == null) return this;
    return AppThemeExtension(
      fullscreenBackground: Color.lerp(fullscreenBackground, other.fullscreenBackground, t)!,
      arabicTextColor: Color.lerp(arabicTextColor, other.arabicTextColor, t)!,
      transliterationColor: Color.lerp(transliterationColor, other.transliterationColor, t)!,
      progressIndicatorStyle: t < 0.5 ? progressIndicatorStyle : other.progressIndicatorStyle,
      cardBorderColor: Color.lerp(cardBorderColor, other.cardBorderColor, t)!,
    );
  }
}
