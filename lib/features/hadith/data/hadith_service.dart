import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

enum HadithAuthenticity {
  sahihAll(
    label: 'صحيح',
    shortNote: 'جميع أحاديثه المسندة صحيحة',
  ),
  mostlySahihHasan(
    label: 'صحيح وحسن',
    shortNote: 'معظم أحاديثه صحيحة وحسنة',
  ),
  mixed(
    label: 'صحيح وحسن وضعيف',
    shortNote: 'يشتمل على الصحيح والحسن والضعيف',
  );

  const HadithAuthenticity({
    required this.label,
    required this.shortNote,
  });

  final String label;
  final String shortNote;
}

enum HadithCategory {
  all('الكل'),
  sahihain('الصحيحين'),
  sunan('السنن والمسانيد'),
  selected('الأربعون والآداب');

  const HadithCategory(this.label);
  final String label;
}

class HadithBookMeta {
  const HadithBookMeta({
    required this.id,
    required this.folder,
    required this.fileName,
    required this.arabicTitle,
    required this.authorArabic,
    required this.authenticity,
    required this.category,
    required this.clarification,
  });

  final String id;
  final String folder;
  final String fileName;
  final String arabicTitle;
  final String authorArabic;
  final HadithAuthenticity authenticity;
  final HadithCategory category;
  final String clarification;
}

class HadithChapter {
  const HadithChapter({
    required this.id,
    required this.arabic,
    required this.english,
  });

  final int id;
  final String arabic;
  final String english;

  factory HadithChapter.fromJson(Map<String, dynamic> json) {
    return HadithChapter(
      id: (json['id'] as num?)?.toInt() ?? 0,
      arabic: (json['arabic'] ?? '').toString().trim(),
      english: (json['english'] ?? '').toString().trim(),
    );
  }
}

class HadithItem {
  const HadithItem({
    required this.id,
    required this.idInBook,
    required this.chapterId,
    required this.arabic,
    required this.englishNarrator,
    required this.englishText,
  });

  final int id;
  final int idInBook;
  final int chapterId;
  final String arabic;
  final String englishNarrator;
  final String englishText;

  factory HadithItem.fromJson(Map<String, dynamic> json) {
    final eng = json['english'];
    String narrator = '';
    String text = '';
    if (eng is Map) {
      narrator = (eng['narrator'] ?? '').toString().trim();
      text = (eng['text'] ?? '').toString().trim();
    }
    return HadithItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      idInBook: (json['idInBook'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      chapterId: (json['chapterId'] as num?)?.toInt() ?? 0,
      arabic: (json['arabic'] ?? '').toString().trim(),
      englishNarrator: narrator,
      englishText: text,
    );
  }

  /// The grade when the book's own text states it explicitly (for example
  /// Tirmidhi's "حديث حسن صحيح" or "متفق عليه" in Bulugh al-Maram), otherwise
  /// null and the caller falls back to the book-level note. Only explicit
  /// Arabic phrases count: English words such as "good" or the name
  /// "al-Hasan" would give false grades.
  String? get detectedInlineGrade {
    final plain = arabic.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    if (plain.contains('متفق عليه')) return 'متفق عليه (صحيح)';
    if (plain.contains('حديث ضعيف') ||
        plain.contains('إسناده ضعيف') ||
        plain.contains('ضعيف جدا')) {
      return 'ضعيف';
    }
    if (plain.contains('حديث صحيح') ||
        plain.contains('حسن صحيح') ||
        plain.contains('إسناده صحيح')) {
      return 'صحيح';
    }
    if (plain.contains('حديث حسن') || plain.contains('إسناده حسن')) {
      return 'حسن';
    }
    return null;
  }
}

class HadithBookData {
  const HadithBookData({
    required this.meta,
    required this.chapters,
    required this.hadiths,
  });

  final HadithBookMeta meta;
  final List<HadithChapter> chapters;
  final List<HadithItem> hadiths;
}

class HadithService {
  HadithService._();
  static final HadithService instance = HadithService._();

  static const List<HadithBookMeta> books = [
    HadithBookMeta(
      id: 'bukhari',
      folder: 'the_9_books',
      fileName: 'bukhari.json',
      arabicTitle: 'صحيح البخاري',
      authorArabic: 'الإمام محمد بن إسماعيل البخاري',
      authenticity: HadithAuthenticity.sahihAll,
      category: HadithCategory.sahihain,
      clarification:
          'أصح الكتب بعد كتاب الله تعالى؛ أجمع العلماء على صحة جميع أحاديثه المسندة.',
    ),
    HadithBookMeta(
      id: 'muslim',
      folder: 'the_9_books',
      fileName: 'muslim.json',
      arabicTitle: 'صحيح مسلم',
      authorArabic: 'الإمام مسلم بن الحجاج النيسابوري',
      authenticity: HadithAuthenticity.sahihAll,
      category: HadithCategory.sahihain,
      clarification:
          'ثاني أصح الكتب بعد صحيح البخاري؛ جميع أحاديثه المسندة صحيحة.',
    ),
    HadithBookMeta(
      id: 'abudawud',
      folder: 'the_9_books',
      fileName: 'abudawud.json',
      arabicTitle: 'سنن أبي داود',
      authorArabic: 'الإمام أبو داود السجستاني',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'من كتب السنن الأربعة؛ يجمع الصحيح والحسن وقد يشتمل على الضعيف مع تنبيه المصنف غالباً.',
    ),
    HadithBookMeta(
      id: 'tirmidhi',
      folder: 'the_9_books',
      fileName: 'tirmidhi.json',
      arabicTitle: 'جامع الترمذي',
      authorArabic: 'الإمام أبو عيسى الترمذي',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'يشتمل على الصحيح والحسن والضعيف، ويُعنى الإمام الترمذي ببيان درجة الحديث غالباً.',
    ),
    HadithBookMeta(
      id: 'nasai',
      folder: 'the_9_books',
      fileName: 'nasai.json',
      arabicTitle: 'سنن النسائي',
      authorArabic: 'الإمام أحمد بن شعيب النسائي',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'من أدق كتب السنن الأربعة؛ يغلب عليه الصحيح والحسن ويحتوي على قليل من الضعيف.',
    ),
    HadithBookMeta(
      id: 'ibnmajah',
      folder: 'the_9_books',
      fileName: 'ibnmajah.json',
      arabicTitle: 'سنن ابن ماجه',
      authorArabic: 'الإمام محمد بن يزيد بن ماجه',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'سادس الكتب الستة؛ يشتمل على الصحيح والحسن وبعض الأحاديث الضعيفة.',
    ),
    HadithBookMeta(
      id: 'malik',
      folder: 'the_9_books',
      fileName: 'malik.json',
      arabicTitle: 'موطأ مالك',
      authorArabic: 'الإمام مالك بن أنس',
      authenticity: HadithAuthenticity.mostlySahihHasan,
      category: HadithCategory.sunan,
      clarification:
          'من أقدم المصنفات وأصحها؛ يجمع المسند الصحيح وآثار الصحابة والتابعين.',
    ),
    HadithBookMeta(
      id: 'ahmed',
      folder: 'the_9_books',
      fileName: 'ahmed.json',
      arabicTitle: 'مسند أحمد',
      authorArabic: 'الإمام أحمد بن حنبل',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'أكبر دواوين السنة؛ يشتمل على الصحيح والحسن والضعيف.',
    ),
    HadithBookMeta(
      id: 'darimi',
      folder: 'the_9_books',
      fileName: 'darimi.json',
      arabicTitle: 'سنن الدارمي',
      authorArabic: 'الإمام عبد الله بن عبد الرحمن الدارمي',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.sunan,
      clarification:
          'من الكتب التسعة المعتمدة؛ يشتمل على الصحيح والحسن والضعيف.',
    ),
    HadithBookMeta(
      id: 'nawawi40',
      folder: 'forties',
      fileName: 'nawawi40.json',
      arabicTitle: 'الأربعون النووية',
      authorArabic: 'الإمام يحيى بن شرف النووي',
      authenticity: HadithAuthenticity.mostlySahihHasan,
      category: HadithCategory.selected,
      clarification:
          'مختارات جامعة في أصول الدين، معظم أحاديثها في الصحيحين أو حسنة.',
    ),
    HadithBookMeta(
      id: 'qudsi40',
      folder: 'forties',
      fileName: 'qudsi40.json',
      arabicTitle: 'الأربعون القدسية',
      authorArabic: 'أحاديث قدسية مختارة',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.selected,
      clarification:
          'أحاديث قدسية مختارة تتنوع درجتها بين الصحيح والحسن والضعيف.',
    ),
    HadithBookMeta(
      id: 'riyad_assalihin',
      folder: 'other_books',
      fileName: 'riyad_assalihin.json',
      arabicTitle: 'رياض الصالحين',
      authorArabic: 'الإمام يحيى بن شرف النووي',
      authenticity: HadithAuthenticity.mostlySahihHasan,
      category: HadithCategory.selected,
      clarification:
          'كتاب في الرقائق والآداب والأخلاق، التزم مؤلفه إيراد الصحيح والحسن غالباً.',
    ),
    HadithBookMeta(
      id: 'bulugh_almaram',
      folder: 'other_books',
      fileName: 'bulugh_almaram.json',
      arabicTitle: 'بلوغ المرام',
      authorArabic: 'الحافظ ابن حجر العسقلاني',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.selected,
      clarification:
          'جامع لأحاديث الأحكام الفقهية مع بيان من أخرجها ودرجتها غالباً.',
    ),
    HadithBookMeta(
      id: 'aladab_almufrad',
      folder: 'other_books',
      fileName: 'aladab_almufrad.json',
      arabicTitle: 'الأدب المفرد',
      authorArabic: 'الإمام محمد بن إسماعيل البخاري',
      authenticity: HadithAuthenticity.mixed,
      category: HadithCategory.selected,
      clarification:
          'كتاب للإمام البخاري في الآداب والأخلاق، ويشتمل على الصحيح والحسن والضعيف (وليس بشرط الصحيح).',
    ),
  ];

  final Map<String, HadithBookData> _memoryCache = {};

  Future<Directory> _cacheDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/hadith_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Set<String>> cachedBookIds() async {
    final dir = await _cacheDir();
    final out = <String>{};
    for (final b in books) {
      if (_memoryCache.containsKey(b.id) ||
          await File('${dir.path}/${b.id}.json').exists()) {
        out.add(b.id);
      }
    }
    return out;
  }

  Future<HadithBookData> loadBook(
    HadithBookMeta meta, {
    void Function(double progress)? onProgress,
  }) async {
    final mem = _memoryCache[meta.id];
    if (mem != null) return mem;

    final dir = await _cacheDir();
    final file = File('${dir.path}/${meta.id}.json');

    if (await file.exists()) {
      try {
        final raw = await file.readAsString();
        final parsed = await compute(_parseBookJson, _ParseArgs(raw, meta));
        if (parsed.hadiths.isNotEmpty) {
          _memoryCache[meta.id] = parsed;
          return parsed;
        }
      } catch (_) {
        // Re-download if cache is corrupt
      }
    }

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        responseType: ResponseType.plain,
      ),
    );

    final urls = [
      'https://cdn.jsdelivr.net/gh/AhmedBaset/hadith-json@main/db/by_book/${meta.folder}/${meta.fileName}',
      'https://raw.githubusercontent.com/AhmedBaset/hadith-json/main/db/by_book/${meta.folder}/${meta.fileName}',
    ];

    String? rawJson;
    for (final url in urls) {
      try {
        final res = await dio.get<String>(
          url,
          onReceiveProgress: (received, total) {
            if (total > 0 && onProgress != null) {
              onProgress((received / total).clamp(0.0, 1.0));
            }
          },
        );
        if (res.statusCode == 200 &&
            res.data != null &&
            res.data!.trim().isNotEmpty) {
          rawJson = res.data!;
          break;
        }
      } catch (_) {
        // Try fallback mirror
      }
    }

    if (rawJson == null) {
      throw Exception('تعذر تحميل ${meta.arabicTitle}. تحقق من اتصالك بالإنترنت.');
    }

    final parsed = await compute(_parseBookJson, _ParseArgs(rawJson, meta));
    if (parsed.hadiths.isEmpty) {
      throw Exception('ملف ${meta.arabicTitle} فارغ أو غير صالح.');
    }

    await file.writeAsString(rawJson);
    _memoryCache[meta.id] = parsed;
    return parsed;
  }
}

class _ParseArgs {
  const _ParseArgs(this.rawJson, this.meta);
  final String rawJson;
  final HadithBookMeta meta;
}

HadithBookData _parseBookJson(_ParseArgs args) {
  final decoded = jsonDecode(args.rawJson);
  final chapters = <HadithChapter>[];
  final hadiths = <HadithItem>[];

  if (decoded is Map<String, dynamic>) {
    final rawChapters = decoded['chapters'];
    if (rawChapters is List) {
      for (final c in rawChapters) {
        if (c is Map) {
          chapters.add(HadithChapter.fromJson(Map<String, dynamic>.from(c)));
        }
      }
    }
    final rawHadiths = decoded['hadiths'];
    if (rawHadiths is List) {
      for (final h in rawHadiths) {
        if (h is Map) {
          hadiths.add(HadithItem.fromJson(Map<String, dynamic>.from(h)));
        }
      }
    }
  } else if (decoded is List) {
    for (final h in decoded) {
      if (h is Map) {
        hadiths.add(HadithItem.fromJson(Map<String, dynamic>.from(h)));
      }
    }
  }

  return HadithBookData(
    meta: args.meta,
    chapters: chapters,
    hadiths: hadiths,
  );
}
