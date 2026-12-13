import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tasbih_preset.dart';

class TasbihStateData {
  const TasbihStateData({
    required this.presets,
    required this.selectedId,
    required this.todayCount,
    required this.todayDateKey,
  });

  final List<TasbihPreset> presets;
  final String selectedId;
  final int todayCount;
  final String todayDateKey;

  TasbihPreset get selected => presets.firstWhere(
        (p) => p.id == selectedId,
        orElse: () => presets.first,
      );
}

class TasbihRepository {
  static const _keyPresets = 'tasbih_presets_v1';
  static const _keySelectedId = 'tasbih_selected_id_v1';
  static const _keyTodayCount = 'tasbih_today_count_v1';
  static const _keyTodayDate = 'tasbih_today_date_v1';

  static const List<TasbihPreset> defaultPresets = [
    TasbihPreset(
      id: 'subhanallah',
      phrase: 'سُبْحَانَ اللَّهِ',
      subtitle: 'تكتب له ألف حسنة أو تحط عنه ألف خطيئة',
      target: 100,
    ),
    TasbihPreset(
      id: 'alhamdulillah',
      phrase: 'الْحَمْدُ لِلَّهِ',
      subtitle: 'تملأ الميزان',
      target: 100,
    ),
    TasbihPreset(
      id: 'allahuakbar',
      phrase: 'اللَّهُ أَكْبَرُ',
      subtitle: 'تعظيم الله والثناء عليه',
      target: 100,
    ),
    TasbihPreset(
      id: 'subhanallah_wabihamdihi',
      phrase: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      subtitle: 'حُطّت خطاياه وإن كانت مثل زبد البحر',
      target: 100,
    ),
    TasbihPreset(
      id: 'astaghfirullah',
      phrase: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ',
      subtitle: 'مغفرة للذنوب وتفريج للهموم',
      target: 100,
    ),
    TasbihPreset(
      id: 'lailahaillallah',
      phrase: 'لَا إِلَهَ إِلَّا اللَّهُ',
      subtitle: 'أفضل الذكر',
      target: 100,
    ),
    TasbihPreset(
      id: 'hawqalah',
      phrase: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      subtitle: 'كنز من كنوز الجنة',
      target: 100,
    ),
    TasbihPreset(
      id: 'salawat',
      phrase: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
      subtitle: 'من صلى عليّ صلاة صلى الله عليه بها عشراً',
      target: 100,
    ),
  ];

  static String currentDateKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<TasbihStateData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPresets);
    List<TasbihPreset> presets;
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        presets = list
            .map((e) => TasbihPreset.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (presets.isEmpty) presets = List.of(defaultPresets);
      } catch (_) {
        presets = List.of(defaultPresets);
      }
    } else {
      presets = List.of(defaultPresets);
    }

    final selectedId =
        prefs.getString(_keySelectedId) ?? presets.first.id;
    final dateKey = currentDateKey();
    final savedDate = prefs.getString(_keyTodayDate);
    final todayCount =
        savedDate == dateKey ? (prefs.getInt(_keyTodayCount) ?? 0) : 0;

    return TasbihStateData(
      presets: presets,
      selectedId: selectedId,
      todayCount: todayCount,
      todayDateKey: dateKey,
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
  }
}
