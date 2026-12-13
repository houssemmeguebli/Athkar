import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/audio/dhikr_audio_button.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';

class FullscreenDhikrScreen extends StatefulWidget {
  const FullscreenDhikrScreen({super.key, required this.item});

  final DhikrItem item;

  @override
  State<FullscreenDhikrScreen> createState() => _FullscreenDhikrScreenState();
}

class _FullscreenDhikrScreenState extends State<FullscreenDhikrScreen> {
  int _count = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _increment() {
    if (_count < widget.item.repeat) {
      setState(() => _count++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _count >= widget.item.repeat;

    return GestureDetector(
      onTap: done ? () => Navigator.of(context).pop() : _increment,
      child: Scaffold(
        backgroundColor: AppColors.classicBackground,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: DhikrAudioButton(
                    itemId: widget.item.id,
                    audioUrl: widget.item.audioUrl,
                    color: AppColors.classicOnBackground,
                    activeColor: AppColors.classicAccent,
                    compact: false,
                  ),
                ),

                const Spacer(),

                // Arabic dhikr text
                Text(
                  widget.item.arabic,
                  style: const TextStyle(
                    fontFamily: AppTypography.arabicFont,
                    fontSize: 28,
                    height: 2.0,
                    color: AppColors.classicOnBackground,
                  ),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                ),

                const Spacer(),

                // Dot progress indicator
                _DotIndicator(
                  total: widget.item.repeat,
                  current: _count,
                ),

                const SizedBox(height: AppSpacing.lg),

                // Counter
                Text(
                  '$_count / ${widget.item.repeat} ${AppStrings.fullscreenCounter}',
                  style: TextStyle(
                    fontFamily: AppTypography.uiFontClassic,
                    fontSize: 16,
                    color: AppColors.classicOnBackground.withValues(alpha: 0.7),
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Dismiss hint
                Text(
                  done ? AppStrings.fullscreenDismiss : '',
                  style: TextStyle(
                    fontFamily: AppTypography.uiFontClassic,
                    fontSize: 13,
                    color: AppColors.classicAccent.withValues(alpha: 0.8),
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    // Cap dots at 10 for display — use fill ratio for larger counts
    final displayCount = total.clamp(1, 10);
    final filled = total <= 10
        ? current
        : (current / total * displayCount).round();

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      children: List.generate(displayCount, (i) {
        final active = i < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: active ? 12 : 8,
          height: active ? 12 : 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? AppColors.classicAccent
                : AppColors.classicOnBackground.withValues(alpha: 0.25),
          ),
        );
      }),
    );
  }
}
