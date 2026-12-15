import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/database/hive_setup.dart';

/// Client for the HadeethEnc.com public API (موسوعة الأحاديث النبوية).
///
/// HadeethEnc is a reviewed encyclopedia of authentic hadiths. In Arabic each
/// hadith comes with its grade (الدرجة), source (التخريج), a simplified
/// explanation (الشرح), lessons (الفوائد), hard-word meanings (معاني الكلمات)
/// and references (المراجع). Its terms ask apps to credit HadeethEnc.com as
/// the source, which the screens do.
///
/// Every response is cached in the Hive box [HiveBoxes.hadithLearn] so pages
/// that were opened once keep working offline.
class HadeethEncApi {
  HadeethEncApi._();
  static final HadeethEncApi instance = HadeethEncApi._();

  static const _base = 'https://hadeethenc.com/api/v1';
  static const sourceName = 'موسوعة الأحاديث النبوية (HadeethEnc.com)';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      responseType: ResponseType.plain,
    ),
  );

  Box get _box => Hive.box(HiveBoxes.hadithLearn);

  Future<dynamic> _getJson(String path, Map<String, dynamic> query) async {
    final key =
        'api:$path?${query.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    try {
      final res = await _dio.get<String>(
        '$_base/$path',
        queryParameters: query,
      );
      final body = res.data;
      if (res.statusCode == 200 && body != null && body.trim().isNotEmpty) {
        final decoded = jsonDecode(body);
        await _box.put(key, body);
        return decoded;
      }
    } catch (_) {
      // Fall back to the cached copy below.
    }
    final cached = _box.get(key);
    if (cached is String) return jsonDecode(cached);
    throw const HadeethEncOffline();
  }

  Future<List<EncCategory>> roots() async {
    final json = await _getJson('categories/roots/', {'language': 'ar'});
    return _parseCategories(json);
  }

  Future<List<EncCategory>> allCategories() async {
    final json = await _getJson('categories/list/', {'language': 'ar'});
    return _parseCategories(json);
  }

  Future<EncPage> hadeeths(
    String categoryId, {
    int page = 1,
    int perPage = 20,
  }) async {
    final json = await _getJson('hadeeths/list/', {
      'language': 'ar',
      'category_id': categoryId,
      'page': page,
      'per_page': perPage,
    });
    return EncPage.fromJson(json);
  }

  Future<EncHadeeth> hadeeth(String id) async {
    final json = await _getJson('hadeeths/one/', {'language': 'ar', 'id': id});
    if (json is! Map) throw const HadeethEncOffline();
    return EncHadeeth.fromJson(Map<String, dynamic>.from(json));
  }

  /// A hadith for today, the same for the whole day. It walks the root
  /// categories, one per day, and picks an item by the day number.
  Future<EncHadeeth> hadithOfTheDay(DateTime now) async {
    final dayKey = 'daily:${now.year}-${now.month}-${now.day}';
    final cachedId = _box.get(dayKey);
    if (cachedId is String) {
      try {
        return await hadeeth(cachedId);
      } catch (_) {}
    }
    final day = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(2024)).inDays;
    final roots = await this.roots();
    if (roots.isEmpty) throw const HadeethEncOffline();
    final root = roots[day % roots.length];
    final first = await hadeeths(root.id, perPage: 1);
    final total = first.totalItems > 0 ? first.totalItems : 1;
    final pick = (day * 7919) % total + 1;
    final page = pick == 1
        ? first
        : await hadeeths(root.id, page: pick, perPage: 1);
    if (page.items.isEmpty) throw const HadeethEncOffline();
    final h = await hadeeth(page.items.first.id);
    await _box.put(dayKey, h.id);
    return h;
  }

  static List<EncCategory> _parseCategories(dynamic json) {
    if (json is! List) return const [];
    return [
      for (final c in json)
        if (c is Map) EncCategory.fromJson(Map<String, dynamic>.from(c)),
    ];
  }
}

class HadeethEncOffline implements Exception {
  const HadeethEncOffline();
  @override
  String toString() => 'تعذر الاتصال. تحقق من الإنترنت ثم أعد المحاولة.';
}

String _s(dynamic v) => (v ?? '').toString().trim();

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;

class EncCategory {
  const EncCategory({
    required this.id,
    required this.title,
    required this.count,
    required this.parentId,
  });

  final String id;
  final String title;
  final int count;
  final String? parentId;

  factory EncCategory.fromJson(Map<String, dynamic> j) {
    final p = _s(j['parent_id']);
    return EncCategory(
      id: _s(j['id']),
      title: _s(j['title']),
      count: _i(j['hadeeths_count']),
      parentId: p.isEmpty || p == 'null' ? null : p,
    );
  }
}

class EncSummary {
  const EncSummary({required this.id, required this.title});
  final String id;
  final String title;
}

class EncPage {
  const EncPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.totalItems,
  });

  final List<EncSummary> items;
  final int currentPage;
  final int lastPage;
  final int totalItems;

  factory EncPage.fromJson(dynamic json) {
    final items = <EncSummary>[];
    var meta = const <String, dynamic>{};
    if (json is Map) {
      final data = json['data'];
      if (data is List) {
        for (final d in data) {
          if (d is Map) {
            items.add(EncSummary(id: _s(d['id']), title: _s(d['title'])));
          }
        }
      }
      if (json['meta'] is Map) {
        meta = Map<String, dynamic>.from(json['meta'] as Map);
      }
    }
    return EncPage(
      items: items,
      currentPage: _i(meta['current_page']),
      lastPage: _i(meta['last_page']),
      totalItems: _i(meta['total_items']),
    );
  }
}

class EncWord {
  const EncWord(this.word, this.meaning);
  final String word;
  final String meaning;
}

class EncHadeeth {
  const EncHadeeth({
    required this.id,
    required this.title,
    required this.text,
    required this.attribution,
    required this.grade,
    required this.explanation,
    required this.hints,
    required this.words,
    required this.reference,
    required this.intro,
  });

  final String id;
  final String title;
  final String text;
  final String attribution;
  final String grade;
  final String explanation;
  final List<String> hints;
  final List<EncWord> words;
  final String reference;
  final String intro;

  factory EncHadeeth.fromJson(Map<String, dynamic> j) {
    final words = <EncWord>[];
    final rawWords = j['words_meanings'];
    if (rawWords is List) {
      for (final w in rawWords) {
        if (w is Map && _s(w['word']).isNotEmpty) {
          words.add(EncWord(_s(w['word']), _s(w['meaning'])));
        }
      }
    }
    final rawHints = j['hints'];
    return EncHadeeth(
      id: _s(j['id']),
      title: _s(j['title']),
      text: _s(j['hadeeth']),
      attribution: _s(j['attribution']),
      grade: _s(j['grade']),
      explanation: _s(j['explanation']),
      hints: rawHints is List
          ? [
              for (final h in rawHints)
                if (_s(h).isNotEmpty) _s(h),
            ]
          : const [],
      words: words,
      reference: _s(j['reference']),
      intro: _s(j['hadeeth_intro']),
    );
  }
}
