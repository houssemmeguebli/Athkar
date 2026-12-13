import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/custom_dhikr_validator.dart';
import '../providers/custom_dhikr_providers.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';

const _categories = [
  'morning',
  'evening',
  'sleep_wake',
  'prayer',
  'tasbih_istighfar',
  'protection',
  'home_daily',
  'travel_nature',
  'hajj_umrah',
  'general',
  'custom',
];
const _categoryLabels = {
  'morning': AppStrings.categoryMorning,
  'evening': AppStrings.categoryEvening,
  'sleep_wake': AppStrings.categorySleepWake,
  'prayer': AppStrings.categoryPrayer,
  'tasbih_istighfar': AppStrings.categoryTasbih,
  'protection': AppStrings.categoryProtection,
  'home_daily': AppStrings.categoryHomeDaily,
  'travel_nature': AppStrings.categoryTravelNature,
  'hajj_umrah': AppStrings.categoryHajj,
  'general': AppStrings.categoryGeneral,
  'custom': AppStrings.categoryCustom,
};

class CustomDhikrFormScreen extends ConsumerStatefulWidget {
  const CustomDhikrFormScreen({super.key, this.existing});

  final DhikrItem? existing;

  @override
  ConsumerState<CustomDhikrFormScreen> createState() =>
      _CustomDhikrFormScreenState();
}

class _CustomDhikrFormScreenState extends ConsumerState<CustomDhikrFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _arabicCtrl;
  late final TextEditingController _repeatCtrl;
  late String _selectedCategory;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _arabicCtrl = TextEditingController(text: e?.arabic ?? '');
    _repeatCtrl = TextEditingController(text: e?.repeat.toString() ?? '1');
    _selectedCategory = e?.category ?? 'custom';
  }

  @override
  void dispose() {
    _arabicCtrl.dispose();
    _repeatCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(customDhikrRepositoryProvider);

    if (_isEdit) {
      repo.update(DhikrItem(
        id: widget.existing!.id,
        arabic: _arabicCtrl.text.trim(),
        translation: '',
        transliteration: '',
        repeat: int.parse(_repeatCtrl.text.trim()),
        category: _selectedCategory,
        isCustom: true,
        createdAt: widget.existing!.createdAt,
        source: null,
      ));
    } else {
      repo.add(
        arabic: _arabicCtrl.text.trim(),
        repeat: int.parse(_repeatCtrl.text.trim()),
        category: _selectedCategory,
        source: null,
      );
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? AppStrings.customEditTitle : AppStrings.customAddButton),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              AppStrings.customSaveButton,
              style: TextStyle(
                  color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _Label(AppStrings.customFieldArabic),
            const SizedBox(height: AppSpacing.xs),
            TextFormField(
              controller: _arabicCtrl,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  fontFamily: AppTypography.arabicFont, fontSize: 20, height: 1.8),
              maxLines: 4,
              decoration: _decor(context),
              validator: CustomDhikrValidator.validateArabic,
            ),

            const SizedBox(height: AppSpacing.md),
            _Label(AppStrings.customFieldRepeat),
            const SizedBox(height: AppSpacing.xs),
            TextFormField(
              controller: _repeatCtrl,
              keyboardType: TextInputType.number,
              decoration: _decor(context),
              validator: CustomDhikrValidator.validateRepeat,
            ),

            const SizedBox(height: AppSpacing.md),
            _Label(AppStrings.customFieldCategory),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: _categories.map((cat) {
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(_categoryLabels[cat] ?? cat,
                      textDirection: TextDirection.rtl),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: theme.colorScheme.primary,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  InputDecoration _decor(BuildContext context) {
    final theme = Theme.of(context);
    return InputDecoration(
      filled: true,
      fillColor: theme.colorScheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.4)),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textDirection: TextDirection.rtl,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      );
}
