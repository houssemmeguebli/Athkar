import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final quranPinnedPageProvider = StateProvider<int?>((ref) {
  return QuranPinService.pinnedPage;
});

class QuranPinService {
  QuranPinService._();

  static const _keyPinnedPage = 'quran_pinned_page_v1';
  static int? pinnedPage;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getInt(_keyPinnedPage);
    pinnedPage = (val != null && val >= 1 && val <= 604) ? val : null;
  }

  /// Pins [page] or unpins it if [page] is already the pinned page.
  /// Returns `true` if [page] is now pinned, `false` if unpinned.
  static Future<bool> togglePin(WidgetRef ref, int page) async {
    final prefs = await SharedPreferences.getInstance();
    if (pinnedPage == page) {
      pinnedPage = null;
      await prefs.remove(_keyPinnedPage);
      ref.read(quranPinnedPageProvider.notifier).state = null;
      return false;
    } else {
      pinnedPage = page;
      await prefs.setInt(_keyPinnedPage, page);
      ref.read(quranPinnedPageProvider.notifier).state = page;
      return true;
    }
  }
}
