import 'package:flutter/material.dart';

class AppTypography {
  AppTypography._();

  // Amiri: Arabic dhikr/du'a content
  static const arabicFont = 'Amiri';

  // Tajawal: Arabic UI chrome (classic theme)
  static const uiFontClassic = 'Tajawal';

  // Inter: UI chrome (modern theme)
  static const uiFontModern = 'Inter';

  static TextTheme buildTextTheme(String uiFont) => TextTheme(
        displayLarge: TextStyle(fontFamily: arabicFont, fontSize: 36, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(fontFamily: arabicFont, fontSize: 28, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(fontFamily: uiFont, fontSize: 22, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontFamily: uiFont, fontSize: 18, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontFamily: uiFont, fontSize: 16, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(fontFamily: arabicFont, fontSize: 20, height: 1.8),
        bodyMedium: TextStyle(fontFamily: uiFont, fontSize: 14, height: 1.5),
        bodySmall: TextStyle(fontFamily: uiFont, fontSize: 12, height: 1.4),
        labelLarge: TextStyle(fontFamily: uiFont, fontSize: 14, fontWeight: FontWeight.w600),
      );
}
