import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tasbih_preset.dart';

/// Progress through a guided set (see TasbihCatalog.sets).
class TasbihSession {
  const TasbihSession({
    required this.setId,
    this.stepIndex = 0,
    this.stepCount = 0,
    this.completed = false,
  });

  final String setId;
  final int stepIndex;
  final int stepCount;
  final bool completed;

  TasbihSession copyWith({int? stepIndex, int? stepCount, bool? completed}) =>
      TasbihSession(
        setId: setId,
        stepIndex: stepIndex ?? this.stepIndex,
        stepCount: stepCount ?? this.stepCount,
        completed: completed ?? this.completed,
      );

  Map<String, dynamic> toJson() => {
    'setId': setId,
    'stepIndex': stepIndex,
    'stepCount': stepCount,
    'completed': completed,
  };

  static TasbihSession? fromJson(Map<String, dynamic> json) {
    final id = json['setId'];
    if (id is! String) return null;
    return TasbihSession(
      setId: id,
      stepIndex: json['stepIndex'] as int? ?? 0,
      stepCount: json['stepCount'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class TasbihStateData {
  const TasbihStateData({
    required this.presets,
    required this.selectedId,
    required this.todayCount,
    required this.todayDateKey,
    this.history = const {},
    this.dailyGoal = TasbihRepository.defaultDailyGoal,
    this.lifetimeTotal = 0,
    this.session,
  });

  final List<TasbihPreset> presets;
  final String selectedId;
  final int todayCount;
  final String todayDateKey;

  /// Daily totals keyed by [TasbihRepository.dateKey].
  final Map<String, int> history;
  final int dailyGoal;
  final int lifetimeTotal;

  /// The guided set in progress, if any.
  final TasbihSession? session;

  TasbihPreset get selected => presets.firstWhere(
    (p) => p.id == selectedId,
    orElse: () => presets.first,
  );

  TasbihStateData copyWith({
    List<TasbihPreset>? presets,
    String? selectedId,
    int? todayCount,
    String? todayDateKey,
    Map<String, int>? history,
    int? dailyGoal,
    int? lifetimeTotal,
    TasbihSession? session,
    bool clearSession = false,
  }) => TasbihStateData(
    presets: presets ?? this.presets,
    selectedId: selectedId ?? this.selectedId,
    todayCount: todayCount ?? this.todayCount,
    todayDateKey: todayDateKey ?? this.todayDateKey,
    history: history ?? this.history,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    lifetimeTotal: lifetimeTotal ?? this.lifetimeTotal,
    session: clearSession ? null : (session ?? this.session),
  );

  /// Today's count, safe across midnight even if state wasn't reloaded.
  int get todayTotal => countOn(DateTime.now());

  int countOn(DateTime day) => history[TasbihRepository.dateKey(day)] ?? 0;

  bool get goalMetToday => dailyGoal > 0 && todayTotal >= dailyGoal;

  /// Totals for the last [days] days, oldest first, ending today.
  List<int> lastDays(int days) {
    final today = _dateOnly(DateTime.now());
    return [
      for (var i = days - 1; i >= 0; i--)
        countOn(today.subtract(Duration(days: i))),
    ];
  }

  bool _met(DateTime day) => dailyGoal > 0 && countOn(day) >= dailyGoal;

  /// Consecutive days (ending today, or yesterday if today's goal is not
  /// met yet) on which the daily goal was reached.
  int get currentStreak {
    var day = _dateOnly(DateTime.now());
    if (!_met(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (_met(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get bestStreak {
    if (history.isEmpty) return 0;
    final days =
        history.keys
            .map(TasbihRepository.parseDateKey)
            .whereType<DateTime>()
            .toList()
          ..sort();
    if (days.isEmpty) return 0;
    var best = 0;
    var run = 0;
    var day = days.first;
    final end = _dateOnly(DateTime.now());
    while (!day.isAfter(end)) {
      if (_met(day)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return best;
  }

  /// Days with at least one count in the last 30 days.
  int get activeDaysLast30 => lastDays(30).where((c) => c > 0).length;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}

class TasbihRepository {
  static const _keyPresets = 'tasbih_presets_v1';
  static const _keySelectedId = 'tasbih_selected_id_v1';
  static const _keyTodayCount = 'tasbih_today_count_v1';
  static const _keyTodayDate = 'tasbih_today_date_v1';
  static const _keyHistory = 'tasbih_history_v1';
  static const _keyDailyGoal = 'tasbih_daily_goal_v1';
  static const _keyLifetime = 'tasbih_lifetime_total_v1';
  static const _keySession = 'tasbih_session_v1';

  static const defaultDailyGoal = 100;

  /// How many days of history are kept.
  static const historyDays = 400;

  static const List<TasbihPreset> defaultPresets = [
    TasbihPreset(
      id: 'subhanallah',
      phrase: 'سُبْحَانَ اللَّهِ',
      subtitle: 'مئة تسبيحة: يُكتب له ألف حسنة أو يُحطّ عنه ألف خطيئة',
      source: 'صحيح مسلم 2698',
      target: 100,
    ),
    TasbihPreset(
      id: 'alhamdulillah',
      phrase: 'الْحَمْدُ لِلَّهِ',
      subtitle: 'والحمد لله تملأ الميزان',
      source: 'صحيح مسلم 223',
      target: 100,
    ),
    TasbihPreset(
      id: 'allahuakbar',
      phrase: 'اللَّهُ أَكْبَرُ',
      subtitle: 'من أحبّ الكلام إلى الله',
      source: 'صحيح مسلم 2137',
      target: 100,
    ),
    TasbihPreset(
      id: 'subhanallah_wabihamdihi',
      phrase: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      subtitle: 'مئة مرة: حُطّت خطاياه وإن كانت مثل زبد البحر',
      source: 'البخاري 6405، مسلم 2691',
      target: 100,
    ),
    TasbihPreset(
      id: 'astaghfirullah',
      phrase: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ',
      subtitle:
          'كان النبي صلى الله عليه وسلم يستغفر الله في اليوم أكثر من سبعين مرة',
      source: 'صحيح البخاري 6307',
      target: 100,
    ),
    TasbihPreset(
      id: 'lailahaillallah',
      phrase: 'لَا إِلَهَ إِلَّا اللَّهُ',
      subtitle: 'أفضل الذكر لا إله إلا الله',
      source: 'الترمذي 3383، وحسّنه الألباني',
      target: 100,
    ),
    TasbihPreset(
      id: 'hawqalah',
      phrase: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      subtitle: 'كنزٌ من كنوز الجنة',
      source: 'البخاري 6384، مسلم 2704',
      target: 100,
    ),
    TasbihPreset(
      id: 'salawat',
      phrase: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
      subtitle: 'من صلّى عليّ صلاةً صلّى الله عليه بها عشراً',
      source: 'صحيح مسلم 408',
      target: 100,
    ),
  ];

  static String dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  static String currentDateKey() => dateKey(DateTime.now());

  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Refreshes the virtue/source text of built-in presets so that users
  /// who saved older presets see the corrected references.
  static List<TasbihPreset> _withLatestDefaults(List<TasbihPreset> presets) {
    final defaults = {for (final p in defaultPresets) p.id: p};
    return presets.map((p) {
      final d = defaults[p.id];
      if (p.isCustom || d == null) return p;
      return p.copyWith(subtitle: d.subtitle, source: d.source);
    }).toList();
  }

  Future<TasbihStateData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPresets);
    List<TasbihPreset> presets;
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        presets = list
            .map(
              (e) => TasbihPreset.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
        if (presets.isEmpty) presets = List.of(defaultPresets);
      } catch (_) {
        presets = List.of(defaultPresets);
      }
    } else {
      presets = List.of(defaultPresets);
    }
    presets = _withLatestDefaults(presets);

    final selectedId = prefs.getString(_keySelectedId) ?? presets.first.id;
    final today = currentDateKey();

    final history = <String, int>{};
    final rawHistory = prefs.getString(_keyHistory);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      try {
        final map = jsonDecode(rawHistory) as Map<String, dynamic>;
        map.forEach((k, v) {
          if (v is int && v > 0) history[k] = v;
        });
      } catch (_) {}
    }
    // Carry over today's count saved before history existed.
    if (prefs.getString(_keyTodayDate) == today) {
      final legacy = prefs.getInt(_keyTodayCount) ?? 0;
      if (legacy > (history[today] ?? 0)) history[today] = legacy;
    }

    final lifetime =
        prefs.getInt(_keyLifetime) ??
        history.values.fold<int>(0, (a, b) => a + b);

    TasbihSession? session;
    final rawSession = prefs.getString(_keySession);
    if (rawSession != null && rawSession.isNotEmpty) {
      try {
        session = TasbihSession.fromJson(
          Map<String, dynamic>.from(jsonDecode(rawSession) as Map),
        );
      } catch (_) {}
    }

    return TasbihStateData(
      presets: presets,
      selectedId: selectedId,
      todayCount: history[today] ?? 0,
      todayDateKey: today,
      history: history,
      dailyGoal: prefs.getInt(_keyDailyGoal) ?? defaultDailyGoal,
      lifetimeTotal: lifetime,
      session: session,
    );
  }

  Future<void> save(TasbihStateData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyPresets,
      jsonEncode(data.presets.map((p) => p.toJson()).toList()),
    );
    await prefs.setString(_keySelectedId, data.selectedId);
    await prefs.setInt(_keyTodayCount, data.todayCount);
    await prefs.setString(_keyTodayDate, data.todayDateKey);
    await prefs.setString(_keyHistory, jsonEncode(_pruned(data.history)));
    await prefs.setInt(_keyDailyGoal, data.dailyGoal);
    await prefs.setInt(_keyLifetime, data.lifetimeTotal);
    if (data.session == null) {
      await prefs.remove(_keySession);
    } else {
      await prefs.setString(_keySession, jsonEncode(data.session!.toJson()));
    }
  }

  static Map<String, int> _pruned(Map<String, int> history) {
    final cutoff = DateTime.now().subtract(const Duration(days: historyDays));
    return {
      for (final e in history.entries)
        if ((parseDateKey(e.key) ?? cutoff).isAfter(cutoff)) e.key: e.value,
    };
  }
}
