import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/hifz_text_source.dart';
import '../../domain/hifz_scheduler.dart';

const hifzGood = Color(0xFF2E7D32);
const hifzHard = Color(0xFFD97706);
const hifzWrong = Color(0xFFC62828);

Color hifzAccent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? AppColors.modernAccent
        : AppColors.classicPrimary;

Color hifzCardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? AppColors.modernSurface
        : Colors.white;

Color hifzRatingColor(HifzRating r) => switch (r) {
      HifzRating.good => hifzGood,
      HifzRating.hard => hifzHard,
      HifzRating.wrong => hifzWrong,
    };

String hifzRatingLabel(HifzRating r) => switch (r) {
      HifzRating.good => 'صحيح',
      HifzRating.hard => 'بتردد',
      HifzRating.wrong => 'خطأ',
    };

IconData hifzRatingIcon(HifzRating r) => switch (r) {
      HifzRating.good => Icons.check_circle_rounded,
      HifzRating.hard => Icons.error_outline_rounded,
      HifzRating.wrong => Icons.cancel_rounded,
    };


class HifzMenuRow extends StatelessWidget {
  const HifzMenuRow({super.key, required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        textDirection: TextDirection.rtl,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Text(label),
        ],
      );
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({
    required this.rating,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final HifzRating rating;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = hifzRatingColor(rating);
    return Opacity(
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: selected ? c : c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.rtl,
              children: [
                Icon(hifzRatingIcon(rating),
                    size: 16, color: selected ? Colors.white : c),
                const SizedBox(width: 4),
                Text(
                  hifzRatingLabel(rating),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : c,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HifzSummaryCard extends StatelessWidget {
  const HifzSummaryCard({
    super.key,
    required this.total,
    required this.rated,
    required this.good,
    required this.hard,
    required this.wrong,
    required this.onRetryMistakes,
    required this.onRestart,
    required this.onFinish,
    this.onClose,
  });

  final VoidCallback? onClose;
  final int total;
  final int rated;
  final int good;
  final int hard;
  final int wrong;
  final VoidCallback? onRetryMistakes;
  final VoidCallback onRestart;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);
    final score = rated == 0 ? 0 : ((good + hard * 0.5) / rated * 100).round();
    final unrated = total - rated;

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hifzCardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onClose != null)
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
                visualDensity: VisualDensity.compact,
              ),
            ),
          Icon(Icons.emoji_events_rounded, color: AppColors.classicAccent, size: 36),
          const SizedBox(height: 6),
          Text(
            rated == 0 ? 'انتهى المقطع' : 'أحسنت! نسبة الإتقان $score%',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _Count(label: 'صحيح', value: good, color: hifzGood),
              _Count(label: 'بتردد', value: hard, color: hifzHard),
              _Count(label: 'خطأ', value: wrong, color: hifzWrong),
            ],
          ),
          if (unrated > 0) ...[
            const SizedBox(height: 10),
            Text(
              'بقيت $unrated آيات دون تقييم، قيّمها لتدخل في جدول المراجعة',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),
          if (onRetryMistakes != null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRetryMistakes,
                style: FilledButton.styleFrom(backgroundColor: hifzWrong),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('أعد الآيات الصعبة والخاطئة'),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            textDirection: TextDirection.rtl,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRestart,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('من جديد'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onFinish,
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  child: const Text('إنهاء'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.background,
    required this.foreground,
    required this.size,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Material(
          color: background,
          shape: const CircleBorder(),
          elevation: enabled && size > 56 ? 3 : 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: foreground, size: size * 0.55),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rating and audio for the ayah selected on the page (by default the one
/// just revealed). Tap another revealed ayah on the page to select it.
class HifzSelectedAyahBar extends StatelessWidget {
  const HifzSelectedAyahBar({
    super.key,
    required this.ayah,
    required this.rating,
    required this.isPlaying,
    required this.onPlay,
    required this.onRate,
  });

  final HifzAyah ayah;
  final HifzRating? rating;
  final bool isPlaying;
  final VoidCallback onPlay;
  final ValueChanged<HifzRating> onRate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      decoration: BoxDecoration(
        color: hifzCardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: rating != null
              ? hifzRatingColor(rating!).withValues(alpha: 0.6)
              : accent.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          IconButton(
            tooltip: isPlaying ? 'إيقاف' : 'استمع للآية',
            onPressed: onPlay,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
              color: accent,
            ),
          ),
          Text(
            'الآية ${ayah.ayah}',
            style: theme.textTheme.labelLarge?.copyWith(color: accent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  for (final r in [
                    HifzRating.good,
                    HifzRating.hard,
                    HifzRating.wrong,
                  ]) ...[
                    const SizedBox(width: 6),
                    _RatingChip(
                      rating: r,
                      selected: rating == r,
                      dimmed: rating != null && rating != r,
                      onTap: () => onRate(r),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar: + reveals the next ayah in its place on the page, − hides
/// the last one; hint shows the next ayah word by word; listen plays it.
class HifzControlBar extends StatelessWidget {
  const HifzControlBar({
    super.key,
    required this.revealed,
    required this.total,
    required this.nextAyahNumber,
    required this.isListening,
    required this.onPlus,
    required this.plusIsSummary,
    required this.onMinus,
    required this.onHint,
    required this.onListen,
  });

  final int revealed;
  final int total;
  final int? nextAyahNumber;
  final bool isListening;
  final VoidCallback? onPlus;
  final bool plusIsSummary;
  final VoidCallback? onMinus;
  final VoidCallback? onHint;
  final VoidCallback? onListen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = hifzAccent(context);
    final onAccent = isDark ? AppColors.modernOnPrimary : Colors.white;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        decoration: BoxDecoration(
          color: hifzCardColor(context),
          border: Border(
            top: BorderSide(
              color: isDark
                  ? AppColors.modernCardBorder
                  : AppColors.classicAccent.withValues(alpha: 0.25),
            ),
          ),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            _RoundButton(
              icon: plusIsSummary ? Icons.flag_rounded : Icons.add_rounded,
              tooltip: plusIsSummary ? 'النتيجة' : 'إظهار الآية التالية',
              onTap: onPlus,
              background: accent,
              foreground: onAccent,
              size: 60,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    nextAyahNumber != null
                        ? 'اقرأ الآية $nextAyahNumber من حفظك  •  $revealed/$total'
                        : 'انتهى المقطع  •  $revealed/$total',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    textDirection: TextDirection.rtl,
                    children: [
                      TextButton.icon(
                        onPressed: onHint,
                        icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                        label: const Text('تلميح'),
                        style: TextButton.styleFrom(
                          foregroundColor: hifzHard,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onListen,
                        icon: Icon(
                          isListening ? Icons.stop_rounded : Icons.hearing_rounded,
                          size: 18,
                        ),
                        label: Text(isListening ? 'إيقاف' : 'استمع'),
                        style: TextButton.styleFrom(
                          foregroundColor: accent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _RoundButton(
              icon: Icons.remove_rounded,
              tooltip: 'إخفاء آخر آية',
              onTap: onMinus,
              background: accent.withValues(alpha: 0.12),
              foreground: accent,
              size: 52,
            ),
          ],
        ),
      ),
    );
  }
}
