import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';
import 'app_theme_extension.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get classic => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: AppColors.classicPrimary,
          onPrimary: AppColors.classicOnPrimary,
          surface: AppColors.classicSurface,
          onSurface: AppColors.classicOnSurface,
        ),
        scaffoldBackgroundColor: AppColors.classicSurface,
        textTheme: AppTypography.buildTextTheme(AppTypography.uiFontClassic),
        extensions: const [
          AppThemeExtension(
            fullscreenBackground: AppColors.classicBackground,
            arabicTextColor: AppColors.classicOnBackground,
            transliterationColor: AppColors.classicAccent,
            progressIndicatorStyle: ProgressIndicatorStyle.dot,
            cardBorderColor: AppColors.classicAccent,
          ),
        ],
      );

  static ThemeData get modern => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.modernPrimary,
          onPrimary: AppColors.modernOnPrimary,
          surface: AppColors.modernSurface,
          onSurface: AppColors.modernOnSurface,
        ),
        scaffoldBackgroundColor: AppColors.modernBackground,
        textTheme: AppTypography.buildTextTheme(AppTypography.uiFontModern),
        extensions: const [
          AppThemeExtension(
            fullscreenBackground: AppColors.modernBackground,
            arabicTextColor: AppColors.modernOnBackground,
            transliterationColor: AppColors.modernAccent,
            progressIndicatorStyle: ProgressIndicatorStyle.ring,
            cardBorderColor: AppColors.modernCardBorder,
          ),
        ],
      );
}
