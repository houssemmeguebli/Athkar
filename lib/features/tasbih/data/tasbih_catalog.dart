/// Built-in content for the Tasbih page: suggested adhkar with their virtue
/// and guided sets (e.g. post-prayer tasbih).
///
/// Every virtue below is quoted from a hadith in Sahih al-Bukhari or
/// Sahih Muslim; the reference uses the standard (Fuad Abdul-Baqi /
/// Fath al-Bari) numbering.
library;

class SuggestedDhikr {
  const SuggestedDhikr({
    required this.id,
    required this.phrase,
    required this.virtue,
    required this.source,
    required this.target,
  });

  final String id;
  final String phrase;
  final String virtue;
  final String source;
  final int target;
}

class TasbihSetStep {
  const TasbihSetStep(this.phrase, this.target);

  final String phrase;
  final int target;
}

class TasbihSet {
  const TasbihSet({
    required this.id,
    required this.title,
    required this.when,
    required this.virtue,
    required this.source,
    required this.steps,
  });

  final String id;
  final String title;
  final String when;
  final String virtue;
  final String source;
  final List<TasbihSetStep> steps;

  int get totalCount => steps.fold(0, (sum, s) => sum + s.target);
}

class TasbihCatalog {
  TasbihCatalog._();

  static const _tahlil =
      'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

  static const sets = <TasbihSet>[
    TasbihSet(
      id: 'after_prayer',
      title: 'أذكار دبر الصلاة',
      when: 'بعد كل صلاة مكتوبة',
      virtue: 'غُفِرَتْ خطاياه وإن كانت مثل زَبَد البحر',
      source: 'صحيح مسلم 597',
      steps: [
        TasbihSetStep('سُبْحَانَ اللَّهِ', 33),
        TasbihSetStep('الْحَمْدُ لِلَّهِ', 33),
        TasbihSetStep('اللَّهُ أَكْبَرُ', 33),
        TasbihSetStep(_tahlil, 1),
      ],
    ),
    TasbihSet(
      id: 'before_sleep',
      title: 'تسبيح النوم',
      when: 'عند الأوي إلى الفراش',
      virtue: 'فهو خيرٌ لكما من خادم',
      source: 'البخاري 3705، مسلم 2727',
      steps: [
        TasbihSetStep('سُبْحَانَ اللَّهِ', 33),
        TasbihSetStep('الْحَمْدُ لِلَّهِ', 33),
        TasbihSetStep('اللَّهُ أَكْبَرُ', 34),
      ],
    ),
    TasbihSet(
      id: 'morning_evening_100',
      title: 'مئة الصباح والمساء',
      when: 'حين يصبح وحين يمسي',
      virtue: 'لم يأتِ أحدٌ يوم القيامة بأفضل مما جاء به، إلا أحدٌ قال مثل ما قال أو زاد عليه',
      source: 'صحيح مسلم 2692',
      steps: [TasbihSetStep('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100)],
    ),
    TasbihSet(
      id: 'tahlil_100',
      title: 'التهليل مئة مرة',
      when: 'في اليوم',
      virtue: 'كانت له عَدْل عشر رقاب، وكُتبت له مئة حسنة، ومُحيت عنه مئة سيئة، وكانت له حرزاً من الشيطان يومه ذلك',
      source: 'البخاري 3293، مسلم 2691',
      steps: [TasbihSetStep(_tahlil, 100)],
    ),
  ];

  static TasbihSet? setById(String? id) {
    for (final s in sets) {
      if (s.id == id) return s;
    }
    return null;
  }

  static const suggested = <SuggestedDhikr>[
    SuggestedDhikr(
      id: 's_kalimatan',
      phrase: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
      virtue:
          'كلمتان خفيفتان على اللسان، ثقيلتان في الميزان، حبيبتان إلى الرحمن',
      source: 'البخاري 6406، مسلم 2694',
      target: 100,
    ),
    SuggestedDhikr(
      id: 's_baqiyat',
      phrase: 'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
      virtue: 'أحبّ الكلام إلى الله أربع، لا يضرّك بأيّهنّ بدأت',
      source: 'صحيح مسلم 2137',
      target: 100,
    ),
    SuggestedDhikr(
      id: 's_tahlil',
      phrase: _tahlil,
      virtue: 'من قالها مئة مرة كانت له عَدْل عشر رقاب، وحرزاً من الشيطان',
      source: 'البخاري 3293، مسلم 2691',
      target: 100,
    ),
    SuggestedDhikr(
      id: 's_juwayriya',
      phrase: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ',
      virtue: 'لو وُزنت بما قلتِ منذ اليوم لوزنتهنّ (تقال ثلاثاً)',
      source: 'صحيح مسلم 2726',
      target: 3,
    ),
    SuggestedDhikr(
      id: 's_istighfar',
      phrase: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
      virtue: 'كان النبي صلى الله عليه وسلم يستغفر الله ويتوب إليه في اليوم أكثر من سبعين مرة',
      source: 'صحيح البخاري 6307',
      target: 100,
    ),
    SuggestedDhikr(
      id: 's_hawqala',
      phrase: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      virtue: 'كنزٌ من كنوز الجنة',
      source: 'البخاري 6384، مسلم 2704',
      target: 100,
    ),
    SuggestedDhikr(
      id: 's_salawat',
      phrase: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
      virtue: 'من صلّى عليّ واحدةً صلّى الله عليه بها عشراً',
      source: 'صحيح مسلم 408',
      target: 10,
    ),
  ];
}
