import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../localization/app_strings.dart';
import 'dhikr_audio_service.dart';

class DhikrAudioButton extends ConsumerWidget {
  const DhikrAudioButton({
    super.key,
    required this.itemId,
    required this.audioUrl,
    this.color,
    this.activeColor,
    this.compact = true,
  });

  final String itemId;
  final String? audioUrl;
  final Color? color;
  final Color? activeColor;
  final bool compact;

  Future<void> _onPressed(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(dhikrAudioProvider.notifier);
    final error = await notifier.togglePlay(
      itemId: itemId,
      audioUrl: audioUrl,
    );
    if (error != null && context.mounted) {
      await showNoInternetDialog(context, message: error);
    }
  }

  static Future<void> showNoInternetDialog(
    BuildContext context, {
    String message = AppStrings.audioNoInternet,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          textDirection: TextDirection.rtl,
          children: [
            Icon(Icons.wifi_off_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'الاتصال بالإنترنت',
                textDirection: TextDirection.rtl,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (audioUrl == null || audioUrl!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final audioState = ref.watch(dhikrAudioProvider);
    final isLoading = audioState.isLoading(itemId);
    final isPlaying = audioState.isPlaying(itemId);
    final baseColor = color ?? theme.colorScheme.onSurface.withValues(alpha: 0.7);
    final playingColor = activeColor ?? theme.colorScheme.primary;

    ref.listen<DhikrAudioState>(dhikrAudioProvider, (prev, next) {
      if (next.itemId == itemId &&
          next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage &&
          context.mounted) {
        final msg = next.errorMessage!;
        ref.read(dhikrAudioProvider.notifier).clearError();
        showNoInternetDialog(context, message: msg);
      }
    });

    if (compact) {
      return InkWell(
        onTap: () => _onPressed(context, ref),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: (isPlaying || isLoading)
                ? playingColor.withValues(alpha: 0.14)
                : baseColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (isPlaying || isLoading)
                  ? playingColor.withValues(alpha: 0.45)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.rtl,
            children: [
              if (isLoading)
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: playingColor,
                  ),
                )
              else
                Icon(
                  isPlaying
                      ? Icons.stop_circle_rounded
                      : Icons.volume_up_rounded,
                  size: 17,
                  color: isPlaying ? playingColor : baseColor,
                ),
              const SizedBox(width: 5),
              Text(
                isLoading
                    ? AppStrings.audioLoading
                    : (isPlaying
                        ? AppStrings.audioStop
                        : AppStrings.audioListen),
                textDirection: TextDirection.rtl,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: (isPlaying || isLoading) ? playingColor : baseColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: () => _onPressed(context, ref),
      style: OutlinedButton.styleFrom(
        foregroundColor: (isPlaying || isLoading) ? playingColor : baseColor,
        side: BorderSide(
          color: (isPlaying || isLoading)
              ? playingColor
              : baseColor.withValues(alpha: 0.4),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      icon: isLoading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: playingColor,
              ),
            )
          : Icon(
              isPlaying ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
              size: 20,
            ),
      label: Text(
        isLoading
            ? AppStrings.audioLoading
            : (isPlaying ? AppStrings.audioStop : AppStrings.audioListen),
      ),
    );
  }
}
