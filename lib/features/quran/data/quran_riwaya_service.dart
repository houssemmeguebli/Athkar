import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran_library/quran_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum QuranRiwaya {
  hafs(
    id: 'hafs',
    arabicTitle: 'حفص عن عاصم',
    subtitle: 'مصحف المدينة المنورة',
  ),
  qaloon(
    id: 'qaloon',
    arabicTitle: 'قالون عن نافع',
    subtitle: 'مصحف مجمع الملك فهد',
  );

  const QuranRiwaya({
    required this.id,
    required this.arabicTitle,
    required this.subtitle,
  });

  final String id;
  final String arabicTitle;
  final String subtitle;
}

const _kRiwayaPrefKey = 'quran_selected_riwaya';
const _kQaloonLastPageKey = 'qaloon_last_page';
const _kQaloonPinnedPageKey = 'qaloon_pinned_page';

final quranRiwayaProvider =
    StateNotifierProvider<QuranRiwayaNotifier, QuranRiwaya>(
  (ref) => QuranRiwayaNotifier(),
);

class QuranRiwayaNotifier extends StateNotifier<QuranRiwaya> {
  QuranRiwayaNotifier() : super(QuranRiwaya.hafs) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kRiwayaPrefKey);
    if (saved == QuranRiwaya.qaloon.id) {
      state = QuranRiwaya.qaloon;
    }
  }

  Future<void> setRiwaya(QuranRiwaya riwaya) async {
    if (state == riwaya) return;
    state = riwaya;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRiwayaPrefKey, riwaya.id);
  }
}

final qaloonPinnedPageProvider =
    StateNotifierProvider<QaloonPinnedPageNotifier, int?>(
  (ref) => QaloonPinnedPageNotifier(),
);

class QaloonPinnedPageNotifier extends StateNotifier<int?> {
  QaloonPinnedPageNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final p = prefs.getInt(_kQaloonPinnedPageKey);
    if (p != null && p >= 1 && p <= 604) {
      state = p;
    }
  }

  Future<void> togglePin(int page) async {
    final prefs = await SharedPreferences.getInstance();
    if (state == page) {
      state = null;
      await prefs.remove(_kQaloonPinnedPageKey);
    } else {
      state = page;
      await prefs.setInt(_kQaloonPinnedPageKey, page);
    }
  }
}

class QaloonAyah {
  const QaloonAyah({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.page,
    required this.juz,
    required this.text,
    required this.textClean,
    this.surahNameAr,
  });

  final int id;
  final int surah;
  final int ayah;
  final int page;
  final int juz;
  final String text;
  final String textClean;
  final String? surahNameAr;

  factory QaloonAyah.fromJson(Map<String, dynamic> json, int fallbackIndex) {
    int parseInt(dynamic v, [int def = 0]) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v.trim()) ?? def;
      return def;
    }

    final surah = parseInt(
      json['sura_no'] ?? json['sura'] ?? json['surah'] ?? json['chapter'],
      1,
    );
    final ayah = parseInt(
      json['aya_no'] ?? json['aya'] ?? json['ayah'] ?? json['verse'],
      1,
    );
    final page = parseInt(
      json['page'] ?? json['page_no'] ?? json['PageNum'],
      1,
    ).clamp(1, 604);
    final juz = parseInt(json['jozz'] ?? json['juz'] ?? json['juz_no'], 1);
    final id = parseInt(json['id'] ?? json['index'], fallbackIndex);
    final rawText = (json['aya_text'] ??
            json['text'] ??
            json['verse_text'] ??
            json['uthmani_text'] ??
            '')
        .toString();
    final clean = (json['aya_text_emlaey'] ??
            json['text_clean'] ??
            _stripArabicDiacritics(rawText))
        .toString();

    return QaloonAyah(
      id: id,
      surah: surah,
      ayah: ayah,
      page: page,
      juz: juz,
      text: rawText.trim(),
      textClean: clean.trim(),
      surahNameAr: (json['sura_name_ar'] ?? json['surah_name_ar'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sura_no': surah,
        'aya_no': ayah,
        'page': page,
        'jozz': juz,
        'aya_text': text,
        'aya_text_emlaey': textClean,
        if (surahNameAr != null) 'sura_name_ar': surahNameAr,
      };
}

String _stripArabicDiacritics(String input) {
  return input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll('ٱ', 'ا')
      .replaceAll(RegExp(r'\s+'), ' ');
}

class QaloonReciter {
  const QaloonReciter({
    required this.id,
    required this.name,
    required this.surahServerUrl,
    this.moshafId,
  });

  final String id;
  final String name;
  final String surahServerUrl;
  final int? moshafId;
}

class QaloonAyahTiming {
  const QaloonAyahTiming({
    required this.ayah,
    required this.startMs,
    required this.endMs,
  });

  final int ayah;
  final int startMs;
  final int endMs;
}

class QaloonMushafService {
  QaloonMushafService._();
  static final QaloonMushafService instance = QaloonMushafService._();

  static const String _cacheFileName = 'qaloon_kfgqpc_v1.json';
  static const List<String> _candidateUrls = [
    'https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranqaloon.min.json',
    'https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranqaloon.json',
    'https://cdn.jsdelivr.net/gh/thetruetruth/quran-data-kfgqpc@main/qaloon/qaloonData_v10.json',
    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/qaloonData_v10.json',
  ];

  static const List<QaloonReciter> defaultReciters = [
    QaloonReciter(
      id: 'hudhaify_qaloon',
      name: 'علي الحذيفي (قالون)',
      surahServerUrl: 'https://server6.mp3quran.net/huthfi_qalon/',
    ),
    QaloonReciter(
      id: 'dokkali_qaloon',
      name: 'الدوكالي محمد العالم (قالون)',
      surahServerUrl: 'https://server7.mp3quran.net/dokali/',
    ),
    QaloonReciter(
      id: 'daoub_qaloon',
      name: 'طارق عبد الغني دعوب (قالون)',
      surahServerUrl: 'https://server10.mp3quran.net/tareq/',
    ),
    QaloonReciter(
      id: 'husary_qaloon',
      name: 'محمود خليل الحصري (قالون)',
      surahServerUrl: 'https://server13.mp3quran.net/husr/Rewayat-Qalon-A-n-Nafi/',
    ),
  ];

  List<QaloonAyah>? _memoryAyahs;
  final Map<int, List<QaloonAyah>> _pageMap = {};
  List<QaloonReciter>? _remoteReciters;
  final Map<String, List<QaloonAyahTiming>> _timingCache = {};

  bool get isLoaded => _memoryAyahs != null && _memoryAyahs!.isNotEmpty;
  List<QaloonAyah> get allAyahs => _memoryAyahs ?? const [];

  List<QaloonAyah> ayahsForPage(int page) =>
      _pageMap[page.clamp(1, 604)] ?? const [];

  Future<int> getLastPage() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(_kQaloonLastPageKey) ?? 1).clamp(1, 604);
  }

  Future<void> saveLastPage(int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kQaloonLastPageKey, page.clamp(1, 604));
  }

  Future<void> ensureLoaded({
    void Function(double progress)? onProgress,
  }) async {
    if (isLoaded) return;

    final dir = await getApplicationDocumentsDirectory();
    final cacheFile = File('${dir.path}/$_cacheFileName');

    if (await cacheFile.exists()) {
      try {
        final raw = await cacheFile.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.isNotEmpty) {
          _indexAyahs(decoded);
          if (isLoaded) return;
        }
      } catch (_) {
        // Corrupt cache; re-download below.
      }
    }

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 40),
      ),
    );

    dynamic downloadedData;
    for (final url in _candidateUrls) {
      downloadedData = await _tryFetchJson(dio, url, onProgress);
      if (_extractList(downloadedData) != null) break;
      downloadedData = null;
    }

    // Dynamic fallback: discover exact .json file in KFGQPC repo via GitHub tree API
    if (downloadedData == null) {
      try {
        final res = await dio.get<Map<String, dynamic>>(
          'https://api.github.com/repos/thetruetruth/quran-data-kfgqpc/git/trees/main?recursive=1',
        );
        final tree = res.data?['tree'];
        if (tree is List) {
          for (final entry in tree) {
            if (entry is Map) {
              final path = entry['path']?.toString() ?? '';
              if (path.toLowerCase().contains('qaloon') &&
                  path.toLowerCase().endsWith('.json')) {
                final rawUrl =
                    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/$path';
                downloadedData = await _tryFetchJson(dio, rawUrl, onProgress);
                if (_extractList(downloadedData) != null) break;
                downloadedData = null;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Qaloon tree discovery failed: $e');
      }
    }

    final list = _extractList(downloadedData);
    if (list == null || list.isEmpty) {
      throw Exception('تعذر تحميل بيانات مصحف قالون من مجمع الملك فهد.');
    }

    _indexAyahs(list);
    await cacheFile.writeAsString(
      jsonEncode(_memoryAyahs!.map((e) => e.toJson()).toList()),
    );
  }

  List<dynamic>? _extractList(dynamic data) {
    if (data is List && data.isNotEmpty) return data;
    if (data is Map) {
      final inner = data['quran'] ?? data['data'] ?? data['verses'];
      if (inner is List && inner.isNotEmpty) return inner;
    }
    return null;
  }

  Future<dynamic> _tryFetchJson(
    Dio dio,
    String url,
    void Function(double progress)? onProgress,
  ) async {
    try {
      final res = await dio.get<dynamic>(
        url,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress((received / total).clamp(0.0, 1.0));
          }
        },
      );
      if (res.statusCode == 200 && res.data != null) {
        if (res.data is String) {
          return jsonDecode(res.data as String);
        }
        return res.data;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  void _indexAyahs(List<dynamic> rawList) {
    // Build a fallback (surah:ayah) -> (page, juz) lookup from QuranCtrl in case
    // the JSON edition omits page/juz metadata (e.g. fawazahmed0/quran-api).
    final pageLookup = <int, int>{};
    final juzLookup = <int, int>{};
    final quranCtrl = QuranLibrary.quranCtrl;
    for (final a in quranCtrl.state.allAyahs) {
      final s = a.surahNumber ??
          quranCtrl.getSurahDataByAyahUQ(a.ayahUQNumber).surahNumber;
      final key = s * 1000 + a.ayahNumber;
      pageLookup[key] = a.page;
      if (a.juz != null) juzLookup[key] = a.juz!;
    }

    final parsed = <QaloonAyah>[];
    _pageMap.clear();
    for (var i = 0; i < rawList.length; i++) {
      final item = rawList[i];
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        var ayah = QaloonAyah.fromJson(map, i + 1);
        final hasPage = map.containsKey('page') ||
            map.containsKey('page_no') ||
            map.containsKey('PageNum');
        if (!hasPage) {
          final key = ayah.surah * 1000 + ayah.ayah;
          final mappedPage = pageLookup[key];
          final mappedJuz = juzLookup[key];
          if (mappedPage != null) {
            ayah = QaloonAyah(
              id: ayah.id,
              surah: ayah.surah,
              ayah: ayah.ayah,
              page: mappedPage.clamp(1, 604),
              juz: mappedJuz ?? ayah.juz,
              text: ayah.text,
              textClean: ayah.textClean,
              surahNameAr: ayah.surahNameAr,
            );
          }
        }
        if (ayah.text.isNotEmpty) {
          parsed.add(ayah);
          _pageMap.putIfAbsent(ayah.page, () => []).add(ayah);
        }
      }
    }
    _memoryAyahs = parsed;
  }

  /// Fetches Qaloon reciters dynamically from MP3Quran API v3, falling back
  /// to curated Qaloon servers if offline.
  Future<List<QaloonReciter>> fetchQaloonReciters() async {
    if (_remoteReciters != null && _remoteReciters!.isNotEmpty) {
      return _remoteReciters!;
    }
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final res = await dio.get<Map<String, dynamic>>(
        'https://www.mp3quran.net/api/v3/reciters?language=ar',
      );
      final reciters = res.data?['reciters'];
      if (reciters is List) {
        final found = <QaloonReciter>[];
        for (final r in reciters) {
          if (r is! Map) continue;
          final name = r['name']?.toString() ?? '';
          final moshafList = r['moshaf'];
          if (moshafList is! List) continue;
          for (final m in moshafList) {
            if (m is! Map) continue;
            final mName = m['name']?.toString() ?? '';
            if (mName.contains('قالون')) {
              final server = m['server']?.toString() ?? '';
              final mIdRaw = m['id'];
              final mId = mIdRaw is int
                  ? mIdRaw
                  : int.tryParse(mIdRaw?.toString() ?? '');
              if (server.isNotEmpty) {
                found.add(
                  QaloonReciter(
                    id: 'mp3q_${r['id']}_${m['id']}',
                    name: '$name ($mName)',
                    surahServerUrl: server.endsWith('/') ? server : '$server/',
                    moshafId: mId,
                  ),
                );
              }
            }
          }
        }
        if (found.isNotEmpty) {
          _remoteReciters = found;
          return found;
        }
      }
    } catch (_) {
      // Fall back to curated Qaloon reciters
    }
    return defaultReciters;
  }

  /// Fetches verse-by-verse start/end timestamps (ms) for a Qaloon moshaf
  /// from MP3Quran `ayat_timing` API, cached in memory.
  Future<List<QaloonAyahTiming>> fetchSurahTimings(
    int surah,
    int moshafId,
  ) async {
    final key = '${moshafId}_$surah';
    final cached = _timingCache[key];
    if (cached != null) return cached;

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 12),
        ),
      );
      final res = await dio.get<dynamic>(
        'https://www.mp3quran.net/api/v3/ayat_timing',
        queryParameters: {'surah': surah, 'read': moshafId},
      );
      final raw = res.data;
      if (raw is List && raw.isNotEmpty) {
        final rawList = <QaloonAyahTiming>[];
        for (final item in raw) {
          if (item is! Map) continue;
          final ayahNum = item['ayah'] is int
              ? item['ayah'] as int
              : int.tryParse('${item['ayah']}') ?? -1;
          final startMs = item['start_time'] is int
              ? item['start_time'] as int
              : int.tryParse('${item['start_time']}') ?? 0;
          final endMs = item['end_time'] is int
              ? item['end_time'] as int
              : int.tryParse('${item['end_time']}') ?? 0;
          if (ayahNum >= 0 && endMs > startMs) {
            rawList.add(QaloonAyahTiming(
              ayah: ayahNum,
              startMs: startMs,
              endMs: endMs,
            ));
          }
        }
        if (rawList.isNotEmpty) {
          final hasZero = rawList.any((t) => t.ayah == 0);
          final list = hasZero
              ? rawList
                  .map((t) => QaloonAyahTiming(
                        ayah: t.ayah + 1,
                        startMs: t.startMs,
                        endMs: t.endMs,
                      ))
                  .toList()
              : rawList;
          debugPrint(
            'Qaloon timings surah=$surah read=$moshafId rawCount=${rawList.length} first3=${rawList.take(3).map((e) => '${e.ayah}:${e.startMs}-${e.endMs}').toList()} shifted=$hasZero',
          );
          if (list.isNotEmpty) {
            _timingCache[key] = list;
            return list;
          }
        }
      }
    } catch (_) {
      // Timing not available for this moshaf/surah
    }
    return const [];
  }
}
