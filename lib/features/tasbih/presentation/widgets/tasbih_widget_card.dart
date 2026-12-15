import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_typography.dart';
import '../../data/models/tasbih_preset.dart';
import 'tasbih_style.dart';

/// One row of "أذكاري": progress, phrase, counts and quick actions.
class TasbihWidgetCard extends StatelessWidget {
  const TasbihWidgetCard({
    super.key,
    required this.preset,
    required this.isSelected,
    required this.onSelect,
    required this.onIncrement,
    required this.onReset,
    this.onEdit,
    this.onDelete,
  });

  final TasbihPreset preset;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onIncrement;
  final VoidCallback onReset;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final completed = preset.isCompleted;
    const success = Color(0xFF10B981);
    final accent = completed ? success : p.accent;

    return Material(
      color: isSelected
          ? Color.alphaBlend(p.accent.withValues(alpha: 0.07), p.card)
          : p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected ? p.gold : p.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
          child: Row(
            children: [
              SizedBox(
                width: 46,
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: preset.hasTarget ? preset.progress : 0,
                        strokeWidth: 3.5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: accent.withValues(alpha: 0.14),
                        valueColor: AlwaysStoppedAnimation(accent),
                      ),
                    ),
                    completed
                        ? Icon(Icons.check_rounded, size: 20, color: accent)
                        : Text(
                            '${preset.count}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: accent,
                              fontSize: preset.count >= 1000 ? 10 : 13,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.phrase,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.arabicFont,
                        fontSize: 19,
                        height: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      [
                        preset.hasTarget
                            ? '${preset.count} من ${preset.target}'
                            : '${preset.count} · مفتوح',
                        if (preset.cycles > 0) '${preset.cycles} جولة',
                        if (preset.total > 0)
                          'المجموع ${formatCount(preset.total)}',
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (preset.count > 0 || onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  tooltip: 'خيارات',
                  icon: Icon(Icons.more_vert_rounded, color: p.muted, size: 20),
                  onSelected: (v) {
                    switch (v) {
                      case 'reset':
                        onReset();
                      case 'edit':
                        onEdit?.call();
                      case 'delete':
                        onDelete?.call();
                    }
                  },
                  itemBuilder: (_) => [
                    if (preset.count > 0)
                      const PopupMenuItem(value: 'reset', child: Text('تصفير')),
                    if (onEdit != null)
                      const PopupMenuItem(value: 'edit', child: Text('تعديل')),
                    if (onDelete != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('حذف', style: TextStyle(color: Colors.red)),
                      ),
                  ],
                ),
              FilledButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onIncrement();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: p.isDark ? Colors.black : Colors.white,
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '+1',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
