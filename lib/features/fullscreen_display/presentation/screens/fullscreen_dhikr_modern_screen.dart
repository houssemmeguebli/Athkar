import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/audio/dhikr_audio_button.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';

class FullscreenDhikrModernScreen extends StatefulWidget {
  const FullscreenDhikrModernScreen({super.key, required this.item});

  final DhikrItem item;

  @override
  State<FullscreenDhikrModernScreen> createState() =>
      _FullscreenDhikrModernScreenState();
}

class _FullscreenDhikrModernScreenState
    extends State<FullscreenDhikrModernScreen>
    with SingleTickerProviderStateMixin {
  int _count = 0;
  late AnimationController _animController;
  late Animation<double> _progressAnim;
  double _targetProgress = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _progressAnim = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _animController.dispose();
    super.dispose();
  }

  void _increment() {
    if (_count >= widget.item.repeat) return;
    setState(() => _count++);
    final newProgress =
        widget.item.repeat > 0 ? _count / widget.item.repeat : 0.0;
    _progressAnim = Tween<double>(
      begin: _targetProgress,
      end: newProgress,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _targetProgress = newProgress;
    _animController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final done = _count >= widget.item.repeat;

    return GestureDetector(
      onTap: done ? () => Navigator.of(context).pop() : _increment,
      child: Scaffold(
        backgroundColor: AppColors.modernBackground,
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
                    color: AppColors.modernOnBackground,
                    activeColor: AppColors.modernAccent,
                    compact: false,
                  ),
                ),

                const Spacer(),

                // Ring progress indicator
                AnimatedBuilder(
                  animation: _progressAnim,
                  builder: (_, __) => SizedBox(
                    width: 160,
                    height: 160,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: _progressAnim.value,
                          strokeWidth: 6,
                          backgroundColor:
                              AppColors.modernOnBackground.withValues(alpha: 0.1),
                          valueColor: const AlwaysStoppedAnimation(
                              AppColors.modernAccent),
                        ),
                        Text(
                          '$_count\n${widget.item.repeat}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.uiFontModern,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.modernAccent,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Arabic dhikr text
                Text(
                  widget.item.arabic,
                  style: const TextStyle(
                    fontFamily: AppTypography.arabicFont,
                    fontSize: 26,
                    height: 2.0,
                    color: AppColors.modernOnBackground,
                  ),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                ),

                const Spacer(),

                Text(
                  done ? AppStrings.fullscreenDismiss : '',
                  style: TextStyle(
                    fontFamily: AppTypography.uiFontModern,
                    fontSize: 13,
                    color: AppColors.modernAccent.withValues(alpha: 0.7),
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
