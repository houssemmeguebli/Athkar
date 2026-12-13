import '../../../core/localization/app_strings.dart';

class CustomDhikrValidator {
  static String? validateArabic(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.customValidationArabicRequired;
    }
    return null;
  }

  static String? validateRepeat(String? value) {
    final n = int.tryParse(value ?? '');
    if (n == null || n < 1 || n > 100) {
      return AppStrings.customValidationRepeatRange;
    }
    return null;
  }
}
