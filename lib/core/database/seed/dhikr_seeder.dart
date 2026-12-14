import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import '../../../features/dhikr_library/data/models/dhikr_item.dart';
import '../hive_setup.dart';

class DhikrSeeder {
  static const int currentBundleVersion = 6;

  static const _morningOnlyIds = {93, 94, 95};
  static const _eveningOnlyIds = {97};

  static const Map<int, String> _morningOverrides = {
    77: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيرَ مَا بَعْدَهُ ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
    78: 'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا ، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ.',
    80: 'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلاَئِكَتِكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلاَّ أَنْتَ وَحْدَكَ لاَ شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ (أربعَ مَرَّاتٍ).',
    81: 'اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لاَ شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
    89: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذَا الْيَوْمِ: فَتْحَهُ، وَنَصْرَهُ، وَنورَهُ، وَبَرَكَتَهُ، وَهُدَاهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهِ وَشَرِّ مَا بَعْدَهُ.',
    90: 'أَصْبَحْنا عَلَى فِطْرَةِ الْإِسْلاَمِ، وَعَلَى كَلِمَةِ الْإِخْلاَصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صلى الله عليه وسلم، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ، حَنِيفاً مُسْلِماً وَمَا كَانَ مِنَ الْمُشرِكِينَ.',
  };

  static const Map<int, String> _eveningOverrides = {
    77: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيرَ مَا بَعْدَهَا ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
    78: 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.',
    80: 'اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلاَئِكَتِكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلاَّ أَنْتَ وَحْدَكَ لاَ شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ (أربعَ مَرَّاتٍ).',
    81: 'اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لاَ شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
    89: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذِهِ اللَّيْلَةِ: فَتْحَهَا، وَنَصْرَهَا، وَنورَهَا، وَبَرَكَتَهَا، وَهُدَاهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهَا وَشَرِّ مَا بَعْدَهَا.',
    90: 'أَمْسَيْنَا عَلَى فِطْرَةِ الْإِسْلاَمِ، وَعَلَى كَلِمَةِ الْإِخْلاَصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صلى الله عليه وسلم، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ، حَنِيفاً مُسْلِماً وَمَا كَانَ مِنَ الْمُشرِكِينَ.',
  };

  static String? _resolveMorningEveningText(
      int itemId, String category, String rawArabic) {
    if (category == 'morning') {
      if (_eveningOnlyIds.contains(itemId)) return null;
      return _morningOverrides[itemId] ?? rawArabic;
    }
    if (category == 'evening') {
      if (_morningOnlyIds.contains(itemId)) return null;
      return _eveningOverrides[itemId] ?? rawArabic;
    }
    return rawArabic;
  }

  static const _sleepWakeIds = {1, 28, 29, 30, 31};
  static const _prayerIds = {
    8, 9, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 32, 33, 42,
  };
  static const _tasbihIds = {107, 129, 130, 131};
  static const _protectionIds = {
    34, 35, 36, 37, 38, 39, 40, 41, 43, 44, 45, 46, 48, 82, 88, 92, 94, 122,
    123, 124, 125, 126, 128,
  };
  static const _homeDailyIds = {
    2, 3, 4, 5, 6, 7, 10, 11, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78,
  };
  static const _travelNatureIds = {
    61, 62, 63, 64, 65, 66, 67, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104,
    105,
  };
  static const _hajjIds = {115, 116, 117, 118, 119, 120, 121, 127};

  static String _categoryForSection(int sectionId) {
    if (_sleepWakeIds.contains(sectionId)) return 'sleep_wake';
    if (_prayerIds.contains(sectionId)) return 'prayer';
    if (_tasbihIds.contains(sectionId)) return 'tasbih_istighfar';
    if (_protectionIds.contains(sectionId)) return 'protection';
    if (_homeDailyIds.contains(sectionId)) return 'home_daily';
    if (_travelNatureIds.contains(sectionId)) return 'travel_nature';
    if (_hajjIds.contains(sectionId)) return 'hajj_umrah';
    return 'general';
  }

  Future<void> seedIfNeeded() async {
    final metaBox = Hive.box(HiveBoxes.appMeta);
    final seededVersion =
        metaBox.get(HiveMetaKeys.seededContentVersion, defaultValue: 0) as int;

    if (seededVersion >= currentBundleVersion) return;

    final dhikrBox = Hive.box<DhikrItem>(HiveBoxes.dhikr);

    // Clear previous bundled entries on version upgrade while keeping custom items.
    final bundledKeys = dhikrBox.values
        .where((item) => !item.isCustom)
        .map((item) => item.id)
        .toList();
    if (bundledKeys.isNotEmpty) {
      await dhikrBox.deleteAll(bundledKeys);
    }

    final jsonString = await rootBundle.loadString('assets/data/azkar.json');
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    final sections = data['English'] as List<dynamic>? ?? [];

    for (final section in sections) {
      final sectionId = section['ID'] as int;
      final texts = section['TEXT'] as List<dynamic>? ?? [];

      // Section 27 contains Morning & Evening Adhkar; populate both dedicated sections.
      final targetCategories = sectionId == 27
          ? const ['morning', 'evening']
          : [_categoryForSection(sectionId)];

      for (final category in targetCategories) {
        for (final text in texts) {
          final itemId = text['ID'] as int;
          final rawArabic = text['ARABIC_TEXT'] as String? ?? '';
          final arabic = sectionId == 27
              ? (_resolveMorningEveningText(itemId, category, rawArabic) ?? '')
              : rawArabic;
          final repeat = text['REPEAT'] as int? ?? 1;
          final audioUrl = text['AUDIO'] as String?;

          if (arabic.trim().isEmpty) continue;

          final prefix = sectionId == 27 ? '${category}_' : '';
          final id = '$prefix${sectionId}_$itemId';
          if (dhikrBox.containsKey(id)) continue;

          await dhikrBox.put(
            id,
            DhikrItem(
              id: id,
              arabic: arabic,
              translation: '',
              transliteration: '',
              repeat: repeat,
              category: category,
              isCustom: false,
              createdAt: DateTime.now(),
              source: null,
              audioUrl: audioUrl,
            ),
          );
        }
      }
    }

    await metaBox.put(HiveMetaKeys.seededContentVersion, currentBundleVersion);
  }
}
