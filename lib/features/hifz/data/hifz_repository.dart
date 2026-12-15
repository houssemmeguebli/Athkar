import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/database/hive_setup.dart';
import '../../quran/data/quran_riwaya_service.dart';
import '../domain/hifz_scheduler.dart';
import 'hifz_text_source.dart';

/// A passage the user is memorizing, kept so they can resume it.
class HifzRange {
  const HifzRange({
    required this.id,
    required this.riwaya,
    required this.surah,
    required this.from,
    required this.to,
    this.position = 0,
    this.updatedMs = 0,
  });

  final String id;
  final QuranRiwaya riwaya;
  final int surah;
  final int from;
  final int to;

  /// How many ayahs were revealed when the user last left the session.
  final int position;
  final int updatedMs;

  int get length => to - from + 1;

  HifzRange copyWith({int? position, int? updatedMs}) => HifzRange(
        id: id,
        riwaya: riwaya,
        surah: surah,
        from: from,
        to: to,
        position: position ?? this.position,
        updatedMs: updatedMs ?? this.updatedMs,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'rw': riwaya.id,
        's': surah,
        'f': from,
        't': to,
        'p': position,
        'u': updatedMs,
      };

  factory HifzRange.fromMap(Map<dynamic, dynamic> m) => HifzRange(
        id: m['id'] as String,
        riwaya: m['rw'] == QuranRiwaya.qaloon.id
            ? QuranRiwaya.qaloon
            : QuranRiwaya.hafs,
        surah: (m['s'] as num).toInt(),
        from: (m['f'] as num).toInt(),
        to: (m['t'] as num).toInt(),
        position: (m['p'] as num?)?.toInt() ?? 0,
        updatedMs: (m['u'] as num?)?.toInt() ?? 0,
      );
}

class HifzStats {
  const HifzStats({
    required this.memorized,
    required this.mastered,
    required this.due,
    required this.weak,
    required this.streakDays,
    required this.reviewedToday,
  });

  final int memorized;
  final int mastered;
  final int due;
  final int weak;
  final int streakDays;
  final int reviewedToday;
}

/// A tracked ayah reference with its schedule, from the progress store.
typedef HifzCardRef = ({int surah, int ayah, HifzCardState state});

/// Memorization progress, stored in the `hifz` Hive box:
/// - `c:<riwaya>:<surah>:<ayah>` → schedule of one ayah ([HifzCardState]).
/// - `ranges` → recent passages ([HifzRange]), newest first.
/// - `days` → number of ratings per day (`yyyy-mm-dd`), for the streak.
class HifzRepository {
  HifzRepository._();
  static final HifzRepository instance = HifzRepository._();

  static const _cardPrefix = 'c:';
  static const _rangesKey = 'ranges';
  static const _daysKey = 'days';
  static const _maxRanges = 12;

  Future<Box<dynamic>> _open() async {
    if (Hive.isBoxOpen(HiveBoxes.hifz)) return Hive.box(HiveBoxes.hifz);
    return Hive.openBox(HiveBoxes.hifz);
  }

  Box<dynamic> get _box => Hive.box(HiveBoxes.hifz);

  Future<void> init() => _open();

  double get fontScale =>
      (_box.get('fontScale') as num?)?.toDouble() ?? 1.0;
  Future<void> setFontScale(double v) => _box.put('fontScale', v);

  int get repeatCount => (_box.get('repeat') as num?)?.toInt() ?? 1;
  Future<void> setRepeatCount(int v) => _box.put('repeat', v);

  bool get autoPlayOnReveal => _box.get('autoPlay') == true;
  Future<void> setAutoPlayOnReveal(bool v) => _box.put('autoPlay', v);

  HifzCardState? card(QuranRiwaya riwaya, int surah, int ayah) {
    final raw = _box.get('$_cardPrefix${HifzAyah.keyOf(riwaya, surah, ayah)}');
    return raw is Map ? HifzCardState.fromMap(raw) : null;
  }

  Future<void> putCard(
    QuranRiwaya riwaya,
    int surah,
    int ayah,
    HifzCardState? state,
  ) async {
    final key = '$_cardPrefix${HifzAyah.keyOf(riwaya, surah, ayah)}';
    if (state == null) {
      await _box.delete(key);
    } else {
      await _box.put(key, state.toMap());
    }
  }

  /// Rates an ayah and returns its new schedule.
  Future<HifzCardState> rate(
    HifzAyah ayah,
    HifzRating rating, {
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    final before =
        card(ayah.riwaya, ayah.surah, ayah.ayah) ?? const HifzCardState();
    final after = scheduleReview(before, rating, t);
    await putCard(ayah.riwaya, ayah.surah, ayah.ayah, after);
    await _bumpDay(t, 1);
    return after;
  }

  /// Puts back the schedule an ayah had before a rating made in this
  /// session, when the user changes their rating.
  Future<void> undoRating(
    HifzAyah ayah,
    HifzCardState? previous, {
    DateTime? now,
  }) async {
    await putCard(ayah.riwaya, ayah.surah, ayah.ayah, previous);
    await _bumpDay(now ?? DateTime.now(), -1);
  }

  Iterable<HifzCardRef> cards(QuranRiwaya riwaya) sync* {
    final prefix = '$_cardPrefix${riwaya.id}:';
    for (final key in _box.keys) {
      if (key is! String || !key.startsWith(prefix)) continue;
      final parts = key.substring(prefix.length).split(':');
      if (parts.length != 2) continue;
      final raw = _box.get(key);
      if (raw is! Map) continue;
      yield (
        surah: int.parse(parts[0]),
        ayah: int.parse(parts[1]),
        state: HifzCardState.fromMap(raw),
      );
    }
  }

  int _mushafOrder(HifzCardRef c) => c.surah * 1000 + c.ayah;

  /// Ayahs due for review today, most overdue first, then in mushaf order.
  List<HifzCardRef> dueCards(QuranRiwaya riwaya, {DateTime? now, int? limit}) {
    final t = now ?? DateTime.now();
    final list = cards(riwaya).where((c) => c.state.isDue(t)).toList();
    final today = startOfDay(t).millisecondsSinceEpoch;
    list.sort((a, b) {
      // Group by overdue day so older reviews come first, then keep the
      // mushaf order inside a day so passages are recited in sequence.
      final da = a.state.dueMs < today ? a.state.dueMs ~/ 86400000 : 1 << 30;
      final db = b.state.dueMs < today ? b.state.dueMs ~/ 86400000 : 1 << 30;
      if (da != db) return da.compareTo(db);
      return _mushafOrder(a).compareTo(_mushafOrder(b));
    });
    final picked = limit != null && list.length > limit
        ? list.sublist(0, limit)
        : list;
    picked.sort((a, b) => _mushafOrder(a).compareTo(_mushafOrder(b)));
    return picked;
  }

  List<HifzCardRef> weakCards(QuranRiwaya riwaya) {
    final list = cards(riwaya).where((c) => c.state.isWeak).toList()
      ..sort((a, b) => _mushafOrder(a).compareTo(_mushafOrder(b)));
    return list;
  }

  HifzStats stats(QuranRiwaya riwaya, {DateTime? now}) {
    final t = now ?? DateTime.now();
    var memorized = 0, mastered = 0, due = 0, weak = 0;
    for (final c in cards(riwaya)) {
      if (c.state.isMemorized) memorized++;
      if (c.state.isMastered) mastered++;
      if (c.state.isDue(t)) due++;
      if (c.state.isWeak) weak++;
    }
    final days = _days();
    var streak = 0;
    var day = startOfDay(t);
    // Today counts once something is reviewed; an empty today does not
    // break a streak that ran until yesterday.
    if ((days[_dayKey(day)] ?? 0) <= 0) {
      day = day.subtract(const Duration(days: 1));
    }
    while ((days[_dayKey(day)] ?? 0) > 0) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return HifzStats(
      memorized: memorized,
      mastered: mastered,
      due: due,
      weak: weak,
      streakDays: streak,
      reviewedToday: days[_dayKey(t)] ?? 0,
    );
  }

  /// Memorized ayah count per surah, for the progress list.
  Map<int, int> memorizedPerSurah(QuranRiwaya riwaya) {
    final result = <int, int>{};
    for (final c in cards(riwaya)) {
      if (c.state.isMemorized) {
        result[c.surah] = (result[c.surah] ?? 0) + 1;
      }
    }
    return result;
  }

  List<HifzRange> ranges() {
    final raw = _box.get(_rangesKey);
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(HifzRange.fromMap)
        .toList()
      ..sort((a, b) => b.updatedMs.compareTo(a.updatedMs));
  }

  /// Saves [range] as the most recent passage. A passage with the same
  /// riwaya, surah and ayahs replaces the older entry.
  Future<HifzRange> saveRange(HifzRange range) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = range.copyWith(updatedMs: now);
    final list = ranges()
        .where((r) =>
            r.id != range.id &&
            !(r.riwaya == range.riwaya &&
                r.surah == range.surah &&
                r.from == range.from &&
                r.to == range.to))
        .toList();
    list.insert(0, updated);
    await _box.put(
      _rangesKey,
      list.take(_maxRanges).map((r) => r.toMap()).toList(),
    );
    return updated;
  }

  Future<void> deleteRange(String id) async {
    await _box.put(
      _rangesKey,
      ranges().where((r) => r.id != id).map((r) => r.toMap()).toList(),
    );
  }

  Map<String, int> _days() {
    final raw = _box.get(_daysKey);
    if (raw is! Map) return {};
    return raw.map((k, v) => MapEntry('$k', (v as num).toInt()));
  }

  Future<void> _bumpDay(DateTime t, int delta) async {
    final days = _days();
    final key = _dayKey(t);
    final next = (days[key] ?? 0) + delta;
    if (next <= 0) {
      days.remove(key);
    } else {
      days[key] = next;
    }
    // Keep about a year of history.
    if (days.length > 400) {
      final keys = days.keys.toList()..sort();
      for (final k in keys.take(days.length - 400)) {
        days.remove(k);
      }
    }
    await _box.put(_daysKey, days);
  }

  static String _dayKey(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}
