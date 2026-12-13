import '../data/models/dhikr_item.dart';

class DhikrFilter {
  DhikrFilter._();

  static final _tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');

  /// Strips Arabic diacritics and normalizes alef variants for forgiving search.
  static String normalizeArabic(String input) {
    return input
        .replaceAll(_tashkeelRegex, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .toLowerCase()
        .trim();
  }

  static List<DhikrItem> search(List<DhikrItem> items, String query) {
    final normalizedQuery = normalizeArabic(query);
    if (normalizedQuery.isEmpty) return const [];

    final seen = <String>{};
    final results = <DhikrItem>[];
    for (final item in items) {
      if (normalizeArabic(item.arabic).contains(normalizedQuery)) {
        final key = item.arabic.trim();
        if (seen.add(key)) {
          results.add(item);
        }
      }
    }
    return results;
  }
}
