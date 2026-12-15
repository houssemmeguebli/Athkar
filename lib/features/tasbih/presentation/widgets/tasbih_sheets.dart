import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_typography.dart';
import 'tasbih_style.dart';

Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: builder(ctx),
      ),
    ),
  );
}

/// Picks a count from quick choices or a custom number. Returns 0 for an
/// open count when [allowOpen] is true.
class _NumberPicker extends StatefulWidget {
  const _NumberPicker({
    required this.title,
    required this.subtitle,
    required this.choices,
    required this.current,
    required this.allowOpen,
    required this.max,
  });

  final String title;
  final String subtitle;
  final List<int> choices;
  final int current;
  final bool allowOpen;
  final int max;

  @override
  State<_NumberPicker> createState() => _NumberPickerState();
}

class _NumberPickerState extends State<_NumberPicker> {
  late int _value = widget.current;
  late final _ctrl = TextEditingController(
    text:
        widget.choices.contains(widget.current) ||
            (widget.allowOpen && widget.current == 0)
        ? ''
        : '${widget.current}',
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final options = [...widget.choices, if (widget.allowOpen) 0];
    final custom = int.tryParse(_ctrl.text.trim());
    final valid = custom == null || (custom > 0 && custom <= widget.max);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options)
                ChoiceChip(
                  label: Text(
                    o == 0 ? 'مفتوح ∞' : formatCount(o),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  selected: _ctrl.text.isEmpty && _value == o,
                  selectedColor: p.accent.withValues(alpha: 0.18),
                  side: BorderSide(color: p.accent.withValues(alpha: 0.3)),
                  onSelected: (_) => setState(() {
                    _value = o;
                    _ctrl.clear();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'عدد آخر',
              hintText: 'مثلاً 250',
              errorText: valid ? null : 'أدخل عدداً بين 1 و ${widget.max}',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.isDark ? Colors.black : Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: valid
                ? () => Navigator.pop(context, custom ?? _value)
                : null,
            child: const Text(AppStrings.customSaveButton),
          ),
        ],
      ),
    );
  }
}

Future<int?> showTargetSheet(BuildContext context, {required int current}) {
  return _showSheet<int>(
    context,
    (_) => _NumberPicker(
      title: 'عدد التسبيح',
      subtitle: 'اختر عدد المرات لهذا الذكر، أو اجعله مفتوحاً',
      choices: const [33, 99, 100, 300, 1000],
      current: current,
      allowOpen: true,
      max: 100000,
    ),
  );
}

Future<int?> showDailyGoalSheet(BuildContext context, {required int current}) {
  return _showSheet<int>(
    context,
    (_) => _NumberPicker(
      title: 'هدف اليوم',
      subtitle: 'مجموع التسبيحات التي تريد بلوغها كل يوم. تحسب السلسلة بالأيام التي تبلغ فيها هدفك.',
      choices: const [100, 300, 500, 1000, 2000],
      current: current,
      allowOpen: false,
      max: 100000,
    ),
  );
}

class DhikrDraft {
  const DhikrDraft({required this.phrase, required this.target, this.note});

  final String phrase;
  final int target;
  final String? note;
}

/// Add or edit a personal dhikr: text, target and an optional note.
Future<DhikrDraft?> showDhikrEditorSheet(
  BuildContext context, {
  DhikrDraft? initial,
}) {
  return _showSheet<DhikrDraft>(context, (_) => _DhikrEditor(initial: initial));
}

class _DhikrEditor extends StatefulWidget {
  const _DhikrEditor({this.initial});

  final DhikrDraft? initial;

  @override
  State<_DhikrEditor> createState() => _DhikrEditorState();
}

class _DhikrEditorState extends State<_DhikrEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _phrase = TextEditingController(text: widget.initial?.phrase);
  late final _note = TextEditingController(
    text: widget.initial?.note == 'تسبيح مخصص' ? '' : widget.initial?.note,
  );
  late int _target = widget.initial?.target ?? 100;

  static const _targets = [33, 100, 1000, 0];

  @override
  void dispose() {
    _phrase.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = TasbihPalette.of(context);
    final editing = widget.initial != null;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editing ? 'تعديل الذكر' : AppStrings.tasbihAddTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phrase,
              minLines: 1,
              maxLines: 3,
              style: const TextStyle(
                fontFamily: AppTypography.arabicFont,
                fontSize: 20,
              ),
              decoration: InputDecoration(
                labelText: AppStrings.tasbihPhraseLabel,
                border: border,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? AppStrings.customValidationArabicRequired
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              decoration: InputDecoration(
                labelText: 'ملاحظة أو فضل (اختياري)',
                border: border,
              ),
            ),
            const SizedBox(height: 16),
            Text('العدد المستهدف', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in {..._targets, _target})
                  ChoiceChip(
                    label: Text(
                      t == 0 ? 'مفتوح ∞' : formatCount(t),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    selected: _target == t,
                    selectedColor: p.accent.withValues(alpha: 0.18),
                    side: BorderSide(color: p.accent.withValues(alpha: 0.3)),
                    onSelected: (_) => setState(() => _target = t),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('عدد آخر'),
                  onPressed: () async {
                    final v = await showTargetSheet(context, current: _target);
                    if (v != null) setState(() => _target = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.isDark ? Colors.black : Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  DhikrDraft(
                    phrase: _phrase.text.trim(),
                    target: _target,
                    note: _note.text.trim(),
                  ),
                );
              },
              child: const Text(AppStrings.customSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
