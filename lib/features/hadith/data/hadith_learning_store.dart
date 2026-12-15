import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/database/hive_setup.dart';

/// How far the user is with one hadith they are studying.
enum StudyStatus {
  fresh(0, 'لم أبدأ'),
  understood(1, 'قرأته وفهمته'),
  memorized(2, 'حفظته');

  const StudyStatus(this.value, this.label);
  final int value;
  final String label;

  static StudyStatus of(int? v) => StudyStatus.values.firstWhere(
    (s) => s.value == v,
    orElse: () => StudyStatus.fresh,
  );
}

/// A saved hadith. It keeps the text so the saved list works offline.
class SavedHadith {
  const SavedHadith({
    required this.key,
    required this.title,
    required this.text,
    required this.source,
    required this.grade,
    required this.savedAt,
    this.encId,
    this.bookId,
    this.idInBook,
  });

  /// `enc:<id>` for HadeethEnc hadiths, `book:<bookId>:<idInBook>` for books.
  final String key;
  final String title;
  final String text;
  final String source;
  final String grade;
  final DateTime savedAt;
  final String? encId;
  final String? bookId;
  final int? idInBook;

  Map<String, dynamic> toMap() => {
    'key': key,
    'title': title,
    'text': text,
    'source': source,
    'grade': grade,
    'savedAt': savedAt.millisecondsSinceEpoch,
    'encId': encId,
    'bookId': bookId,
    'idInBook': idInBook,
  };

  static SavedHadith? fromMap(dynamic m) {
    if (m is! Map) return null;
    final key = m['key'];
    if (key is! String) return null;
    return SavedHadith(
      key: key,
      title: (m['title'] ?? '').toString(),
      text: (m['text'] ?? '').toString(),
      source: (m['source'] ?? '').toString(),
      grade: (m['grade'] ?? '').toString(),
      savedAt: DateTime.fromMillisecondsSinceEpoch(
        (m['savedAt'] as num?)?.toInt() ?? 0,
      ),
      encId: m['encId'] as String?,
      bookId: m['bookId'] as String?,
      idInBook: (m['idInBook'] as num?)?.toInt(),
    );
  }
}

/// Favorites and study progress, kept in the `hadith_learn` Hive box.
class HadithLearningStore {
  HadithLearningStore._();
  static final HadithLearningStore instance = HadithLearningStore._();

  static const _favKey = 'favorites';
  static const _statusPrefix = 'status:';

  Box get _box => Hive.box(HiveBoxes.hadithLearn);

  /// Rebuilds whenever favorites or progress change.
  ValueListenable<Box> listenable() => _box.listenable();

  static String encKey(String id) => 'enc:$id';
  static String bookKey(String bookId, int idInBook) =>
      'book:$bookId:$idInBook';

  // ── Favorites ──────────────────────────────────────────────

  List<SavedHadith> favorites() {
    final raw = _box.get(_favKey);
    if (raw is! List) return [];
    final out = raw.map(SavedHadith.fromMap).whereType<SavedHadith>().toList();
    out.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return out;
  }

  bool isFavorite(String key) => favorites().any((f) => f.key == key);

  /// Returns true when the hadith is now saved.
  Future<bool> toggleFavorite(SavedHadith h) async {
    final list = favorites();
    final i = list.indexWhere((f) => f.key == h.key);
    if (i >= 0) {
      list.removeAt(i);
    } else {
      list.add(h);
    }
    await _box.put(_favKey, [for (final f in list) f.toMap()]);
    return i < 0;
  }

  // ── Study progress ─────────────────────────────────────────

  StudyStatus status(String key) =>
      StudyStatus.of(_box.get('$_statusPrefix$key') as int?);

  Future<void> setStatus(String key, StudyStatus s) async {
    if (s == StudyStatus.fresh) {
      await _box.delete('$_statusPrefix$key');
    } else {
      await _box.put('$_statusPrefix$key', s.value);
    }
  }

  /// Counts of each status among the given keys.
  ({int understood, int memorized}) progress(Iterable<String> keys) {
    var u = 0, m = 0;
    for (final k in keys) {
      switch (status(k)) {
        case StudyStatus.understood:
          u++;
        case StudyStatus.memorized:
          m++;
        case StudyStatus.fresh:
          break;
      }
    }
    return (understood: u, memorized: m);
  }

  /// Every key the user has studied, with its status.
  Map<String, StudyStatus> allStudied() {
    final out = <String, StudyStatus>{};
    for (final k in _box.keys) {
      if (k is String && k.startsWith(_statusPrefix)) {
        out[k.substring(_statusPrefix.length)] = StudyStatus.of(
          _box.get(k) as int?,
        );
      }
    }
    return out;
  }
}
