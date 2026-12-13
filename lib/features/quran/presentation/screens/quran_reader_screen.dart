import 'package:flutter/material.dart';
import 'package:quran_library/quran_library.dart';
import '../../../../core/theme/app_colors.dart';

class QuranReaderScreen extends StatelessWidget {
  const QuranReaderScreen({super.key, this.onPageChanged});

  final void Function(int pageIndex)? onPageChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        isDark ? AppColors.modernBackground : const Color(0xFFFAF7F3);
    final textColor =
        isDark ? AppColors.modernOnBackground : const Color(0xFF1A1A1A);
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;

    return Theme(
      data: ThemeData(
        useMaterial3: false,
        brightness: isDark ? Brightness.dark : Brightness.light,
        primaryColor: accent,
        scaffoldBackgroundColor: bgColor,
      ),
      child: QuranLibraryScreen(
        parentContext: context,
        isDark: isDark,
        backgroundColor: bgColor,
        textColor: textColor,
        ayahIconColor: accent,
        bookmarksColor: accent,
        ayahSelectedBackgroundColor: accent.withValues(alpha: isDark ? 0.24 : 0.16),
        useDefaultAppBar: true,
        isShowAudioSlider: true,
        showAyahBookmarkedIcon: true,
        juzName: 'الجزء',
        sajdaName: 'سجدة',
        languageCode: 'en',
        onPageChanged: onPageChanged,
      ),
    );
  }
}
