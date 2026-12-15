import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:quran_library/quran_library.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/quran_riwaya_service.dart';
import '../../data/hifz_text_source.dart';
import '../../domain/hifz_scheduler.dart';
import 'hifz_widgets.dart';

/// How one ayah is drawn on a memorization page.
enum HifzAyahView {
  /// Outside the passage being memorized: shown faded, as context.
  context,

  /// In the passage and not revealed yet: keeps its place, text invisible.
  hidden,

  /// The next hidden ayah, the one to recite now (hint words may show).
  next,

  /// Revealed with +.
  revealed,
}

/// What the page needs to know about the session.
class HifzPageModel {
  const HifzPageModel({
    required this.viewOf,
    required this.ratingOf,
    required this.hintWords,
    required this.selectedKey,
    required this.onTapAyah,
  });

  final HifzAyahView Function(int surah, int ayah) viewOf;
  final HifzRating? Function(int surah, int ayah) ratingOf;

  /// Words of the [HifzAyahView.next] ayah to show as a hint.
  final int hintWords;
  final String? selectedKey;
  final void Function(int surah, int ayah) onTapAyah;
}

final RegExp _trailingNumber = RegExp(r'\s*[٠-٩۰-۹]+\s*$');

/// A Hafs page laid out line by line exactly as the Madinah mushaf (15
/// lines), from quran_library's page data and its bundled `hafs` font.
/// Hidden ayahs are drawn in a transparent colour, so each ayah appears in
/// its real place when revealed and nothing on the page moves.
class HifzHafsPage extends StatefulWidget {
  const HifzHafsPage({super.key, required this.page, required this.model});

  final int page;
  final HifzPageModel model;

  @override
  State<HifzHafsPage> createState() => _HifzHafsPageState();
}

class _HifzHafsPageState extends State<HifzHafsPage> {
  final List<TapGestureRecognizer> _recognizers = [];

  static const double _width = 400;
  static const double _lineHeight = 46;

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _tap(int surah, int ayah) {
    final r = TapGestureRecognizer()
      ..onTap = () => widget.model.onTapAyah(surah, ayah);
    _recognizers.add(r);
    return r;
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final pages = QuranLibrary.quranCtrl.staticPages;
    if (widget.page < 1 || widget.page > pages.length) {
      return const SizedBox.shrink();
    }
    final lines = pages[widget.page - 1].lines;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.modernOnSurface : Colors.black;
    final accent = hifzAccent(context);
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final firstTwo = widget.page <= 2;

    // Word counters for the hint, across the fragments of the next ayah.
    var nextWordsSeen = 0;
    final seenSurahs = <int>{};
    final children = <Widget>[];

    for (final line in lines) {
      if (line.ayahs.isEmpty) continue;
      final first = line.ayahs.first;
      final firstSurah = first.surahNumber ?? 0;
      if (first.ayahNumber == 1 && seenSurahs.add(firstSurah)) {
        children.add(_SurahBanner(surah: firstSurah, accent: accent, gold: gold));
        if (firstSurah != 9 && firstSurah != 1) {
          children.add(SizedBox(
            height: 40,
            child: Center(
              child: Text(
                'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'hafs',
                  package: 'quran_library',
                  fontSize: 22,
                  color: textColor,
                ),
              ),
            ),
          ));
        }
      }

      final spans = <InlineSpan>[];
      for (final frag in line.ayahs) {
        final s = frag.surahNumber ?? 0;
        final a = frag.ayahNumber;
        final view = widget.model.viewOf(s, a);
        final rating = widget.model.ratingOf(s, a);
        final selected =
            widget.model.selectedKey == HifzAyah.keyOf(QuranRiwaya.hafs, s, a);
        final raw = frag.text.replaceAll('\n', '');
        final endsAyah = _trailingNumber.hasMatch(raw);
        final body = raw.replaceAll(_trailingNumber, '');
        final recognizer = _tap(s, a);

        Color colorFor(bool visible) => switch (view) {
              HifzAyahView.context => textColor.withValues(alpha: 0.35),
              HifzAyahView.revealed => textColor,
              _ => visible ? textColor.withValues(alpha: 0.75) : Colors.transparent,
            };

        final background = switch (view) {
          HifzAyahView.next => accent.withValues(alpha: isDark ? 0.16 : 0.10),
          HifzAyahView.revealed when selected =>
            gold.withValues(alpha: isDark ? 0.22 : 0.20),
          _ => null,
        };
        final decoration = view == HifzAyahView.hidden ||
                view == HifzAyahView.next
            ? TextDecoration.underline
            : null;

        TextStyle style(bool visible) => TextStyle(
              color: colorFor(visible),
              backgroundColor: background,
              decoration: decoration,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: accent.withValues(alpha: 0.35),
            );

        if (view == HifzAyahView.next && widget.model.hintWords > 0) {
          final words = body.split(' ');
          for (var i = 0; i < words.length; i++) {
            if (words[i].isEmpty) {
              spans.add(TextSpan(text: ' ', style: style(false)));
              continue;
            }
            nextWordsSeen++;
            final visible = nextWordsSeen <= widget.model.hintWords;
            spans.add(TextSpan(
              text: i < words.length - 1 ? '${words[i]} ' : words[i],
              style: style(visible),
              recognizer: recognizer,
            ));
          }
        } else {
          spans.add(TextSpan(
            text: body,
            style: style(false),
            recognizer: recognizer,
          ));
        }

        if (endsAyah) {
          spans.add(const TextSpan(text: ' '));
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: () => widget.model.onTapAyah(s, a),
              child: HifzAyahMarker(
                number: a,
                color: rating != null
                    ? hifzRatingColor(rating)
                    : (view == HifzAyahView.context
                        ? gold.withValues(alpha: 0.45)
                        : gold),
                filled: rating != null,
              ),
            ),
          ));
          spans.add(const TextSpan(text: ' '));
        }
      }

      final centered = firstTwo || (line.ayahs.last.centered ?? false);
      children.add(SizedBox(
        width: _width,
        height: _lineHeight,
        child: FittedBox(
          fit: centered ? BoxFit.contain : BoxFit.fill,
          child: Text.rich(
            TextSpan(children: spans),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'hafs',
              package: 'quran_library',
              fontSize: 22.55,
              height: 1.3,
              color: textColor,
            ),
          ),
        ),
      ));
    }

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: _width,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

/// A Qalun page. The app has no line-by-line layout for the Qalun mushaf,
/// so the page's ayahs flow as in the Qalun reader, with hidden ayahs kept
/// in place in a transparent colour.
class HifzQaloonPage extends StatefulWidget {
  const HifzQaloonPage({
    super.key,
    required this.page,
    required this.model,
    required this.fontFamily,
    required this.fontScale,
  });

  final int page;
  final HifzPageModel model;
  final String fontFamily;
  final double fontScale;

  @override
  State<HifzQaloonPage> createState() => _HifzQaloonPageState();
}

class _HifzQaloonPageState extends State<HifzQaloonPage> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.modernOnSurface : Colors.black;
    final accent = hifzAccent(context);
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final ayahs = QaloonMushafService.instance.ayahsForPage(widget.page);
    final fs = 22 * widget.fontScale;

    final blocks = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: widget.fontFamily,
          fontSize: fs,
          height: 2.0,
          color: textColor,
        ),
      ));
      spans = [];
    }

    for (final a in ayahs) {
      if (a.ayah == 1) {
        flush();
        blocks.add(_SurahBanner(surah: a.surah, accent: accent, gold: gold));
        if (a.surah != 1 && a.surah != 9) {
          blocks.add(Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: widget.fontFamily,
                fontSize: fs * 0.9,
                color: textColor,
              ),
            ),
          ));
        }
      }
      final view = widget.model.viewOf(a.surah, a.ayah);
      final rating = widget.model.ratingOf(a.surah, a.ayah);
      final selected = widget.model.selectedKey ==
          HifzAyah.keyOf(QuranRiwaya.qaloon, a.surah, a.ayah);
      final r = TapGestureRecognizer()
        ..onTap = () => widget.model.onTapAyah(a.surah, a.ayah);
      _recognizers.add(r);

      final background = switch (view) {
        HifzAyahView.next => accent.withValues(alpha: isDark ? 0.16 : 0.10),
        HifzAyahView.revealed when selected =>
          gold.withValues(alpha: isDark ? 0.22 : 0.20),
        _ => null,
      };
      TextStyle style(bool visible) => TextStyle(
            color: switch (view) {
              HifzAyahView.context => textColor.withValues(alpha: 0.35),
              HifzAyahView.revealed => textColor,
              _ => visible
                  ? textColor.withValues(alpha: 0.75)
                  : Colors.transparent,
            },
            backgroundColor: background,
            decoration: view == HifzAyahView.hidden || view == HifzAyahView.next
                ? TextDecoration.underline
                : null,
            decorationStyle: TextDecorationStyle.dotted,
            decorationColor: accent.withValues(alpha: 0.35),
          );

      final text = a.text.replaceAll(_trailingNumber, '');
      if (view == HifzAyahView.next && widget.model.hintWords > 0) {
        final words = text.split(' ');
        for (var i = 0; i < words.length; i++) {
          spans.add(TextSpan(
            text: '${words[i]} ',
            style: style(i < widget.model.hintWords),
            recognizer: r,
          ));
        }
      } else {
        spans.add(TextSpan(text: '$text ', style: style(false), recognizer: r));
      }
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: GestureDetector(
          onTap: () => widget.model.onTapAyah(a.surah, a.ayah),
          child: HifzAyahMarker(
            number: a.ayah,
            size: 24 * widget.fontScale,
            color: rating != null
                ? hifzRatingColor(rating)
                : (view == HifzAyahView.context
                    ? gold.withValues(alpha: 0.45)
                    : gold),
            filled: rating != null,
          ),
        ),
      ));
      spans.add(const TextSpan(text: ' '));
    }
    flush();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: blocks,
      ),
    );
  }
}

/// End-of-ayah marker with the ayah number in Western digits.
class HifzAyahMarker extends StatelessWidget {
  const HifzAyahMarker({
    super.key,
    required this.number,
    required this.color,
    this.filled = false,
    this.size = 26,
  });

  final int number;
  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : null,
        border: Border.all(color: color, width: 1.6),
      ),
      child: Text(
        '$number',
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: size * (number >= 100 ? 0.38 : 0.46),
          fontWeight: FontWeight.w700,
          height: 1.0,
          color: filled ? Colors.white : color,
        ),
      ),
    );
  }
}

class _SurahBanner extends StatelessWidget {
  const _SurahBanner({
    required this.surah,
    required this.accent,
    required this.gold,
  });

  final int surah;
  final Color accent;
  final Color gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: gold.withValues(alpha: 0.8), width: 1.4),
        color: accent.withValues(alpha: 0.07),
      ),
      child: Text(
        'سورة ${HifzTextSource.surahName(surah)}',
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: accent,
        ),
      ),
    );
  }
}
