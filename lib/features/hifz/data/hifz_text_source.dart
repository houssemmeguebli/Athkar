import 'package:quran_library/quran_library.dart';

import '../../quran/data/qaloon_ayah_numbering.dart';
import '../../quran/data/quran_riwaya_service.dart';

/// One ayah as the memorization screens see it, in either riwaya.
class HifzAyah {
  const HifzAyah({
    required this.riwaya,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.page,
    required this.juz,
    this.hafsUq,
  });

  final QuranRiwaya riwaya;
  final int surah;
  final int ayah;

  /// Ayah text without its trailing number.
  final String text;
  final int page;
  final int juz;

  /// Hafs only: the 1..6236 ayah id, used by the per-ayah audio sources.
  final int? hafsUq;

  String get key => HifzAyah.keyOf(riwaya, surah, ayah);

  static String keyOf(QuranRiwaya riwaya, int surah, int ayah) =>
      '${riwaya.id}:$surah:$ayah';

  List<String> get words =>
      text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}

/// Reads ayah text for Hafs (quran_library) and Qalun (QaloonMushafService).
class HifzTextSource {
  HifzTextSource._();
  static final HifzTextSource instance = HifzTextSource._();

  final Map<QuranRiwaya, Map<int, List<HifzAyah>>> _bySurah = {};

  static final RegExp _trailingNumber =
      RegExp(r'[\s٠-٩۰-۹۝]+$');

  static String _clean(String raw) =>
      raw.replaceAll('\n', ' ').replaceAll(_trailingNumber, '').trim();

  bool isReady(QuranRiwaya riwaya) => _bySurah[riwaya]?.isNotEmpty ?? false;

  /// Loads the text for [riwaya]. Qalun is downloaded once and then cached on
  /// the device by [QaloonMushafService].
  Future<void> ensureReady(
    QuranRiwaya riwaya, {
    void Function(double progress)? onProgress,
  }) async {
    if (isReady(riwaya)) return;
    final map = <int, List<HifzAyah>>{};
    if (riwaya == QuranRiwaya.hafs) {
      final ctrl = QuranLibrary.quranCtrl;
      for (final a in ctrl.state.allAyahs) {
        final s = (a.surahNumber != null && a.surahNumber! > 0)
            ? a.surahNumber!
            : ctrl.getSurahDataByAyahUQ(a.ayahUQNumber).surahNumber;
        map.putIfAbsent(s, () => []).add(HifzAyah(
              riwaya: riwaya,
              surah: s,
              ayah: a.ayahNumber,
              text: _clean(a.text),
              page: a.page,
              juz: a.juz,
              hafsUq: a.ayahUQNumber,
            ));
      }
    } else {
      final service = QaloonMushafService.instance;
      await service.ensureLoaded(onProgress: onProgress);
      for (final a in service.allAyahs) {
        map.putIfAbsent(a.surah, () => []).add(HifzAyah(
              riwaya: riwaya,
              surah: a.surah,
              ayah: a.ayah,
              text: _clean(a.text),
              page: a.page,
              juz: a.juz,
            ));
      }
    }
    for (final list in map.values) {
      list.sort((a, b) => a.ayah.compareTo(b.ayah));
    }
    _bySurah[riwaya] = map;
  }

  int ayahCount(QuranRiwaya riwaya, int surah) {
    final loaded = _bySurah[riwaya]?[surah]?.length;
    if (loaded != null && loaded > 0) return loaded;
    if (surah < 1 || surah > 114) return 0;
    return QaloonAyahNumbering.hafsAyahCounts[surah - 1];
  }

  List<HifzAyah> surahAyahs(QuranRiwaya riwaya, int surah) =>
      _bySurah[riwaya]?[surah] ?? const [];

  List<HifzAyah> range(QuranRiwaya riwaya, int surah, int from, int to) {
    return surahAyahs(riwaya, surah)
        .where((a) => a.ayah >= from && a.ayah <= to)
        .toList();
  }

  HifzAyah? find(QuranRiwaya riwaya, int surah, int ayah) {
    final list = surahAyahs(riwaya, surah);
    if (ayah >= 1 && ayah <= list.length && list[ayah - 1].ayah == ayah) {
      return list[ayah - 1];
    }
    for (final a in list) {
      if (a.ayah == ayah) return a;
    }
    return null;
  }

  static String surahName(int surah) {
    final surahs = QuranLibrary.quranCtrl.surahs;
    if (surah >= 1 && surah <= surahs.length) {
      return surahs[surah - 1].arabicName;
    }
    return 'سورة $surah';
  }
}
