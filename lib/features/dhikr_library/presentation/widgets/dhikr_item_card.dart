import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/audio/dhikr_audio_button.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/dhikr_item.dart';
import '../../data/repositories/dhikr_repository.dart';

class DhikrItemCard extends StatefulWidget {
  const DhikrItemCard({
    super.key,
    required this.item,
    required this.repo,
    this.index,
    this.accentColor,
  });

  final DhikrItem item;
  final DhikrRepository repo;
  final int? index;
  final Color? accentColor;

  @override
  State<DhikrItemCard> createState() => _DhikrItemCardState();
}

class _DhikrItemCardState extends State<DhikrItemCard> {
  int _count = 0;

  bool get _isDone => _count >= widget.item.repeat;

  void _increment() {
    if (_isDone) return;
    final next = _count + 1;
    if (next >= widget.item.repeat) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    setState(() => _count = next);
  }

  void _reset() {
    HapticFeedback.selectionClick();
    setState(() => _count = 0);
  }

  Future<void> _copyText(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: widget.item.arabic));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الذكر', textDirection: TextDirection.rtl),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text(AppStrings.customDeleteConfirm,
                textDirection: TextDirection.rtl),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(AppStrings.customCancelButton),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(AppStrings.customDeleteButton,
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>()!;
    final isDark = theme.brightness == Brightness.dark;
    final accent = widget.accentColor ?? theme.colorScheme.primary;
    final progress = widget.item.repeat > 0
        ? (_count / widget.item.repeat).clamp(0.0, 1.0)
        : 1.0;

    return Dismissible(
      key: ValueKey(widget.item.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => widget.repo.delete(widget.item.id),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: _increment,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isDone
                    ? Colors.green.withValues(alpha: 0.7)
                    : (isDark
                        ? ext.cardBorderColor
                        : accent.withValues(alpha: 0.22)),
                width: _isDone ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.28)
                      : accent.withValues(alpha: 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm + 2,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Top meta & action bar ────────────────────
                        Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            if (widget.index != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                      alpha: isDark ? 0.16 : 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '#${widget.index}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            DhikrAudioButton(
                              itemId: widget.item.id,
                              audioUrl: widget.item.audioUrl,
                              activeColor: accent,
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'نسخ',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _copyText(context),
                              icon: Icon(
                                Icons.copy_rounded,
                                size: 18,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            IconButton(
                              tooltip: 'شاشة كاملة',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => context.push(
                                AppRoutes.fullscreen,
                                extra: widget.item,
                              ),
                              icon: Icon(
                                Icons.open_in_full_rounded,
                                size: 18,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSpacing.xs),

                        // ── Arabic Dhikr Text ────────────────────────
                        Text(
                          widget.item.arabic,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontFamily: AppTypography.arabicFont,
                            fontSize: 22,
                            height: 1.95,
                          ),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // ── Bottom interactive counter bar ───────────
                        Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _isDone
                                      ? Colors.green
                                          .withValues(alpha: isDark ? 0.2 : 0.12)
                                      : accent.withValues(
                                          alpha: isDark ? 0.14 : 0.09),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _isDone
                                        ? Colors.green.withValues(alpha: 0.45)
                                        : accent.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  textDirection: TextDirection.rtl,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      textDirection: TextDirection.rtl,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _isDone
                                              ? Icons.check_circle_rounded
                                              : Icons.touch_app_rounded,
                                          size: 18,
                                          color: _isDone
                                              ? Colors.green
                                              : accent,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isDone
                                              ? 'اكتمل التكرار'
                                              : 'اضغط للعد',
                                          textDirection: TextDirection.rtl,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                            color: _isDone
                                                ? Colors.green
                                                : accent,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '$_count / ${widget.item.repeat}',
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        color:
                                            _isDone ? Colors.green : accent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_count > 0) ...[
                              const SizedBox(width: AppSpacing.xs),
                              IconButton(
                                tooltip: 'إعادة',
                                onPressed: _reset,
                                style: IconButton.styleFrom(
                                  backgroundColor: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.06),
                                ),
                                icon: Icon(
                                  Icons.refresh_rounded,
                                  size: 20,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Subtle bottom progress bar
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: accent.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isDone ? Colors.green : accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
