import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';
import '../../domain/custom_dhikr_validator.dart';
import '../providers/custom_dhikr_providers.dart';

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

  void _stepRepeat(int delta) {
    final current = int.tryParse(_repeatCtrl.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 999);
    setState(() => _repeatCtrl.text = '$next');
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor:
              isDark ? AppColors.modernSurface : AppColors.classicBackground,
          foregroundColor: Colors.white,
          title: Text(
            _isEdit ? AppStrings.customEditTitle : AppStrings.customAddButton,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: _save,
              child: Text(
                AppStrings.customSaveButton,
                style: TextStyle(color: accent, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // Arabic Text Card
              _SectionCard(
                surface: surface,
                accent: accent,
                title: AppStrings.customFieldArabic,
                icon: Icons.menu_book_rounded,
                textColor: textPrimary,
                child: TextFormField(
                  controller: _arabicCtrl,
                  style: TextStyle(
                    fontFamily: AppTypography.arabicFont,
                    color: textPrimary,
                    fontSize: 20,
                    height: 1.8,
                  ),
                  maxLines: 4,
                  decoration: _decor(bg, accent, 'اكتب نص الذكر أو الدعاء...'),
                  validator: CustomDhikrValidator.validateArabic,
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Repeat Count Card
              _SectionCard(
                surface: surface,
                accent: accent,
                title: AppStrings.customFieldRepeat,
                icon: Icons.repeat_rounded,
                textColor: textPrimary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => _stepRepeat(-1),
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _repeatCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: _decor(bg, accent, '1'),
                            validator: CustomDhikrValidator.validateRepeat,
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filledTonal(
                          onPressed: () => _stepRepeat(1),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final preset in const [1, 3, 7, 33, 100])
                          ChoiceChip(
                            label: Text('$preset×'),
                            selected: _repeatCtrl.text.trim() == '$preset',
                            selectedColor: primary,
                            labelStyle: TextStyle(
                              color: _repeatCtrl.text.trim() == '$preset'
                                  ? (isDark
                                      ? AppColors.modernBackground
                                      : Colors.white)
                                  : textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _repeatCtrl.text = '$preset'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Category Card
              _SectionCard(
                surface: surface,
                accent: accent,
                title: AppStrings.customFieldCategory,
                icon: Icons.category_rounded,
                textColor: textPrimary,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: _categories.map((cat) {
                    final isSelected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(_categoryLabels[cat] ?? cat),
                      selected: isSelected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                      selectedColor: primary,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? (isDark
                                ? AppColors.modernBackground
                                : Colors.white)
                            : textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    AppStrings.customSaveButton,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor:
                        isDark ? AppColors.modernBackground : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decor(Color fill, Color accent, String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: fill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.surface,
    required this.accent,
    required this.title,
    required this.icon,
    required this.textColor,
    required this.child,
  });

  final Color surface;
  final Color accent;
  final String title;
  final IconData icon;
  final Color textColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
