import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/hive_setup.dart';
import '../../../core/theme/app_typography.dart';

class DownloadableFontOption {
  const DownloadableFontOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fontFamily,
    this.downloadUrl,
  });

  final String id;
  final String title;
  final String subtitle;
  final String fontFamily;
  final String? downloadUrl;

  bool get isBuiltIn => downloadUrl == null;
}

final quranUiFontProvider = StateProvider<String>((ref) {
  return QuranFontsService.selectedUiFont;
});

class QuranFontsService {
  QuranFontsService._();

  static const _prefSelectedUiFont = 'quran_selected_ui_font_v1';
  static String selectedUiFont = AppTypography.arabicFont;

  static const List<DownloadableFontOption> extraFonts = [
    DownloadableFontOption(
      id: 'amiri',
      title: 'خط أميري القرآني',
      subtitle: 'الخط الكلاسيكي الأصيل (مدمج)',
      fontFamily: AppTypography.arabicFont,
    ),
    DownloadableFontOption(
      id: 'scheherazade',
      title: 'خط شهرزاد القرآني',
      subtitle: 'خط نسخ واضح مخصص للقرآن الكريم',
      fontFamily: 'ScheherazadeNew',
      downloadUrl:
          'https://github.com/google/fonts/raw/main/ofl/scheherazadenew/ScheherazadeNew-Regular.ttf',
    ),
    DownloadableFontOption(
      id: 'noto_naskh',
      title: 'خط النسخ العربي',
      subtitle: 'خط نسخ عصري مريح للقراءة الطويلة',
      fontFamily: 'NotoNaskhArabic',
      downloadUrl:
          'https://github.com/google/fonts/raw/main/ofl/notonaskharabic/NotoNaskhArabic%5Bwght%5D.ttf',
    ),
    DownloadableFontOption(
      id: 'lateef',
      title: 'خط لطيف',
      subtitle: 'خط ناعم أنيق بحروف واضحة',
      fontFamily: 'Lateef',
      downloadUrl:
          'https://github.com/google/fonts/raw/main/ofl/lateef/Lateef-Regular.ttf',
    ),
  ];

  static final Set<String> _loadedFamilies = {AppTypography.arabicFont};

  static Directory _fontsDir() {
    final boxPath = Hive.box(HiveBoxes.appMeta).path;
    final baseDir = boxPath != null
        ? File(boxPath).parent
        : Directory.systemTemp;
    return Directory('${baseDir.path}/quran_custom_fonts');
  }

  static File _fontFile(DownloadableFontOption option) {
    return File('${_fontsDir().path}/${option.id}.ttf');
  }

  static bool isDownloaded(DownloadableFontOption option) {
    if (option.isBuiltIn) return true;
    final f = _fontFile(option);
    return f.existsSync() && f.lengthSync() > 0;
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefSelectedUiFont);

    for (final opt in extraFonts) {
      if (!opt.isBuiltIn && isDownloaded(opt)) {
        await _registerFileFont(opt);
      }
    }

    if (saved != null && _loadedFamilies.contains(saved)) {
      selectedUiFont = saved;
    } else {
      selectedUiFont = AppTypography.arabicFont;
    }
  }

  static Future<void> selectUiFont(
    WidgetRef ref,
    DownloadableFontOption option,
  ) async {
    if (!option.isBuiltIn && isDownloaded(option)) {
      await _registerFileFont(option);
    }
    selectedUiFont = option.fontFamily;
    ref.read(quranUiFontProvider.notifier).state = option.fontFamily;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSelectedUiFont, option.fontFamily);
  }

  static Future<void> downloadAndSave(
    DownloadableFontOption option, {
    void Function(double progress)? onProgress,
  }) async {
    if (option.downloadUrl == null) return;
    if (isDownloaded(option)) {
      await _registerFileFont(option);
      return;
    }

    final dir = _fontsDir();
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    final target = _fontFile(option);
    final temp = File('${target.path}.tmp');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);

    try {
      var currentUri = Uri.parse(option.downloadUrl!);
      HttpClientResponse? response;

      for (var hop = 0; hop < 5; hop++) {
        final req = await client.getUrl(currentUri);
        req.followRedirects = false;
        response = await req.close();

        if (response.isRedirect ||
            response.statusCode == 301 ||
            response.statusCode == 302 ||
            response.statusCode == 307 ||
            response.statusCode == 308) {
          final loc = response.headers.value(HttpHeaders.locationHeader);
          await response.drain<void>();
          if (loc == null || loc.isEmpty) {
            throw Exception('Invalid redirect');
          }
          currentUri = currentUri.resolve(loc);
          continue;
        }
        break;
      }

      if (response == null || response.statusCode != 200) {
        throw Exception('HTTP ${response?.statusCode}');
      }

      final total = response.contentLength;
      var received = 0;
      final sink = temp.openWrite();

      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && onProgress != null) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      if (target.existsSync()) target.deleteSync();
      temp.renameSync(target.path);

      await _registerFileFont(option);
    } catch (e) {
      if (temp.existsSync()) {
        try {
          temp.deleteSync();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _registerFileFont(DownloadableFontOption option) async {
    if (_loadedFamilies.contains(option.fontFamily)) return;
    final file = _fontFile(option);
    if (!file.existsSync()) return;

    final bytes = await file.readAsBytes();
    final loader = FontLoader(option.fontFamily);
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    _loadedFamilies.add(option.fontFamily);
  }
}
