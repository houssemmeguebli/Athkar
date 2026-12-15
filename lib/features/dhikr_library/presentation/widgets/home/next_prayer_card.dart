import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme_extension.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../salat/data/salat_service.dart';
import 'geometric_pattern_painter.dart';

/// Home card showing the next prayer, a live countdown and today's timeline.
/// Falls back to a call to action when no location has been saved yet.
class NextPrayerCard extends StatefulWidget {
  const NextPrayerCard({super.key});

  @override
  State<NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<NextPrayerCard> {
  final _service = SalatService.instance;

  bool _loading = true;
  SalatLocation? _location;
  SalatMethodOption? _method;
  Madhab? _madhab;
  SalatDaySummary? _summary;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final location = await _service.getCachedLocation();
    final method = await _service.getMethod();
    final madhab = await _service.getMadhab();
    if (!mounted) return;
    setState(() {
      _location = location;
      _method = method;
      _madhab = madhab;
      _loading = false;
      _recalculate();
    });
  }

  void _recalculate() {
    final loc = _location;
    final method = _method;
    if (loc == null || method == null || _madhab == null) {
      _summary = null;
      return;
    }
    _summary = _service.calculateSummary(
      location: loc,
      method: method,
      madhab: _madhab!,
    );
  }

  void _tick() {
    if (!mounted || _summary == null) return;
    setState(() {
      // Roll over to the following prayer once the countdown is done.
      if (!_summary!.nextPrayerTime.isAfter(DateTime.now())) {
        _recalculate();
      }
    });
  }

  Future<void> _openSalat() async {
    await context.push(AppRoutes.salat);
    // The user may have picked a location or changed the method.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ext = theme.extension<AppThemeExtension>()!;

    final gradient = isDark
        ? const [Color(0xFF1C1D21), AppColors.modernSurface]
        : const [AppColors.classicPrimary, AppColors.classicBackground];
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final onCard = isDark
        ? AppColors.modernOnSurface
        : AppColors.classicOnPrimary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: _openSalat,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: gradient,
            ),
            border: Border.all(
              color: isDark
                  ? ext.cardBorderColor
                  : gold.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppColors.classicBackground)
                    .withValues(alpha: isDark ? 0.4 : 0.22),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  left: -40,
                  top: -40,
                  child: CustomPaint(
                    size: const Size(190, 190),
                    painter: GeometricPatternPainter(
                      color: gold.withValues(alpha: isDark ? 0.10 : 0.16),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md + 2),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    alignment: Alignment.topCenter,
                    child: _loading
                        ? const SizedBox(height: 120)
                        : _summary == null
                        ? _buildSetLocation(theme, gold, onCard)
                        : _buildSummary(theme, _summary!, gold, onCard),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetLocation(ThemeData theme, Color gold, Color onCard) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: gold.withValues(alpha: 0.4)),
          ),
          child: Icon(Icons.mosque_rounded, color: gold),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.homeNextPrayer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: onCard,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.homeSetLocation,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: onCard.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilledButton.tonal(
          onPressed: _openSalat,
          style: FilledButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: AppColors.modernOnPrimary,
            visualDensity: VisualDensity.compact,
          ),
          child: const Text(AppStrings.homeSetLocationAction),
        ),
      ],
    );
  }

  Widget _buildSummary(
    ThemeData theme,
    SalatDaySummary summary,
    Color gold,
    Color onCard,
  ) {
    final remaining = summary.nextPrayerTime.difference(DateTime.now());
    // Sunrise is shown in the timeline but is not a prayer.
    final prayers = summary.entries
        .where((e) => e.arabicName != 'الشروق')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.mosque_rounded, size: 16, color: gold),
            const SizedBox(width: 6),
            Text(
              AppStrings.homeNextPrayer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: onCard.withValues(alpha: 0.8),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: onCard.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      _location?.nameAr ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onCard.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.nextPrayerName,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicFont,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: onCard,
                      height: 1.3,
                    ),
                  ),
                  Text(
                    _service.formatClock(summary.nextPrayerTime),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: gold.withValues(alpha: 0.35)),
              ),
              child: Column(
                children: [
                  Text(
                    AppStrings.homeRemaining,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: onCard.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    _service.formatCountdown(remaining),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: onCard,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final entry in prayers)
              Expanded(
                child: _PrayerSlot(
                  name: entry.arabicName,
                  time: _service.formatClock(entry.time),
                  isNext: entry.isNext,
                  gold: gold,
                  onCard: onCard,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PrayerSlot extends StatelessWidget {
  const _PrayerSlot({
    required this.name,
    required this.time,
    required this.isNext,
    required this.gold,
    required this.onCard,
  });

  final String name;
  final String time;
  final bool isNext;
  final Color gold;
  final Color onCard;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isNext
            ? gold.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isNext ? gold : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              color: isNext ? gold : onCard.withValues(alpha: 0.8),
              fontSize: 11.5,
              fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            time,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: isNext ? onCard : onCard.withValues(alpha: 0.65),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
