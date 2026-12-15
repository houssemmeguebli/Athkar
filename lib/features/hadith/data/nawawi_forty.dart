import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/database/hive_setup.dart';
import 'hadith_learning_store.dart';

/// One hadith of الأربعون النووية, split into the hadith itself and
/// Imam an-Nawawi's own note on who narrated it (التخريج).
class FortyHadith {
  const FortyHadith({
    required this.number,
    required this.body,
    required this.takhrij,
  });

  final int number;

  /// Narrator chain opening and the hadith text.
  final String body;

  /// Imam an-Nawawi's note at the end, e.g. "[رواه البخاري] ، [ومسلم]".
  final String takhrij;

  String get studyKey => HadithLearningStore.bookKey('nawawi40', number);

  /// A short heading: the first words of the Prophet's saying, skipping the
  /// narrator line ("عن فلان قال: ...") when it can be found.
  String get preview {
    final start = NawawiFortySource.sayingStart(body);
    final saying = body
        .substring(start)
        .replaceAll(RegExp('["“”«»]'), '')
        .trim();
    return saying.split(RegExp(r'\s+')).take(12).join(' ');
  }
}

/// Loads the Forty Hadith of an-Nawawi from the open fawazahmed0/hadith-api
/// dataset, which keeps an-Nawawi's own source notes. Cached in Hive after
/// the first download.
class NawawiFortySource {
  NawawiFortySource._();
  static final NawawiFortySource instance = NawawiFortySource._();

  static const _cacheKey = 'nawawi40:v1';
  static const _urls = [
    'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-nawawi.min.json',
    'https://raw.githubusercontent.com/fawazahmed0/hadith-api/1/editions/ara-nawawi.min.json',
  ];

  List<FortyHadith>? _memory;

  Box get _box => Hive.box(HiveBoxes.hadithLearn);

  /// The 42 hadiths, or null when nothing is cached yet. Fast, no network.
  List<FortyHadith>? cached() {
    if (_memory != null) return _memory;
    final raw = _box.get(_cacheKey);
    if (raw is String) {
      final list = parse(raw);
      if (list.isNotEmpty) return _memory = list;
    }
    return null;
  }

  Future<List<FortyHadith>> load() async {
    final c = cached();
    if (c != null) return c;
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.plain,
      ),
    );
    for (final url in _urls) {
      try {
        final res = await dio.get<String>(url);
        final body = res.data;
        if (res.statusCode == 200 && body != null) {
          final list = parse(body);
          if (list.isNotEmpty) {
            await _box.put(_cacheKey, body);
            return _memory = list;
          }
        }
      } catch (_) {
        // Try the next mirror.
      }
    }
    throw Exception('تعذر تحميل الأربعين النووية. تحقق من اتصال الإنترنت.');
  }

  static List<FortyHadith> parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['hadiths'] is! List) return const [];
    final out = <FortyHadith>[];
    for (final h in decoded['hadiths'] as List) {
      if (h is! Map) continue;
      final n = (h['hadithnumber'] as num?)?.toInt() ?? 0;
      final text = clean((h['text'] ?? '').toString());
      if (n <= 0 || text.isEmpty) continue;
      final cut = takhrijStart(text);
      out.add(
        FortyHadith(
          number: n,
          body: (cut < 0 ? text : text.substring(0, cut)).trim(),
          takhrij: cut < 0 ? '' : text.substring(cut).trim(),
        ),
      );
    }
    out.sort((a, b) => a.number.compareTo(b.number));
    return out;
  }

  static String clean(String t) => t
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp('[\\u200E\\u200F\\u202A-\\u202E]'), '')
      .replaceAll(RegExp(r'\s*\[رقم:\s*\]'), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .trim();

  static final _harakat = RegExp(r'[ً-ْٰـ]');
  static final _marker = RegExp(r'\[?(رواه|رويناه|حديث حسن|حديث صحيح)');

  static final _saying = RegExp(r'(قال|يقول|قالت)\s*:');

  /// Where the hadith's words start in [body], after the narrator's "قال:" in the
  /// first half of the text, or 0.
  static int sayingStart(String body) {
    final (plain, index) = _strip(body);
    // Take the first "قال:", then follow any next one that comes right
    // after it ("قال: سمعت رسول الله يقول: ...").
    var best = -1;
    for (final m in _saying.allMatches(plain)) {
      if (m.end > plain.length * 0.5) break;
      if (best < 0 || m.start - best < 60) {
        best = m.end;
      } else {
        break;
      }
    }
    return best < 0 || best >= index.length ? 0 : index[best];
  }

  static (String, List<int>) _strip(String text) {
    final plain = StringBuffer();
    final index = <int>[];
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (_harakat.hasMatch(ch)) continue;
      plain.write(ch);
      index.add(i);
    }
    return (plain.toString(), index);
  }

  /// Where an-Nawawi's source note starts in [text], or -1. Harakat are
  /// ignored while matching. The note always sits in the last part of the
  /// text, so matches in the first 30% are skipped.
  static int takhrijStart(String text) {
    final (p, index) = _strip(text);
    final minPos = (p.length * 0.3).floor();
    for (final m in _marker.allMatches(p)) {
      if (m.start >= minPos) return index[m.start];
    }
    return -1;
  }
}
