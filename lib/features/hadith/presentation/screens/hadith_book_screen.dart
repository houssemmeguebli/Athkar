import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/hadith_learning_store.dart';
import '../../data/hadith_service.dart';
import '../widgets/study_actions.dart';

class HadithBookScreen extends StatefulWidget {
  const HadithBookScreen({super.key, required this.book});

  final HadithBookMeta book;

  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  double _progress = 0;
  String? _error;
  HadithBookData? _data;

  String _query = '';
  int? _selectedChapterId;
  String _gradeFilter = 'all'; // all | sahih | hasan | daif
  double _fontSize = 20.0;
  final Set<int> _expandedEnglish = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _progress = 0;
    });
    try {
      final data = await HadithService.instance.loadBook(
        widget.book,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل ${widget.book.arabicTitle}. تحقق من اتصال الإنترنت.';
      });
    }
  }

  Color _authenticityColor(HadithAuthenticity auth) {
    switch (auth) {
      case HadithAuthenticity.sahihAll:
        return const Color(0xFF1B8A5A);
      case HadithAuthenticity.mostlySahihHasan:
        return const Color(0xFF2B7A9B);
      case HadithAuthenticity.mixed:
        return const Color(0xFFD97706);
    }
  }

  ({String label, Color color}) _gradeBadgeFor(HadithItem item) {
    if (widget.book.authenticity == HadithAuthenticity.sahihAll) {
      return (label: 'صحيح', color: const Color(0xFF1B8A5A));
    }
    final detected = item.detectedInlineGrade;
    if (detected != null) {
      if (detected.contains('صحيح')) {
        return (label: detected, color: const Color(0xFF1B8A5A));
      }
      if (detected.contains('حسن')) {
        return (label: detected, color: const Color(0xFF2B7A9B));
      }
      if (detected.contains('ضعيف')) {
        return (label: detected, color: const Color(0xFFC2410C));
      }
    }
    return (
      label: widget.book.authenticity.label,
      color: _authenticityColor(widget.book.authenticity),
    );
  }

  void _openChaptersSheet(bool isDark) {
    final chapters = _data?.chapters ?? const <HadithChapter>[];
    if (chapters.isEmpty) return;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          height: MediaQuery.of(ctx).size.height * 0.72,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'أبواب ${widget.book.arabicTitle}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_selectedChapterId != null)
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        setState(() => _selectedChapterId = null);
                      },
                      child: const Text('عرض الكل'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: chapters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final ch = chapters[i];
                    final selected = ch.id == _selectedChapterId;
                    return ListTile(
                      tileColor: selected
                          ? accent.withValues(alpha: 0.14)
                          : surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: selected
                              ? accent
                              : accent.withValues(alpha: 0.15),
                        ),
                      ),
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: accent.withValues(alpha: 0.15),
                        child: Text(
                          '${ch.id}',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        ch.arabic.isNotEmpty ? ch.arabic : ch.english,
                        style: const TextStyle(fontSize: 14),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        setState(() => _selectedChapterId = ch.id);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    final chapterMap = <int, String>{
      if (_data != null)
        for (final c in _data!.chapters)
          c.id: c.arabic.isNotEmpty ? c.arabic : c.english,
    };

    final allHadiths = _data?.hadiths ?? const <HadithItem>[];
    final q = _query.trim();
    final filtered = allHadiths.where((h) {
      if (_selectedChapterId != null && h.chapterId != _selectedChapterId) {
        return false;
      }
      if (_gradeFilter != 'all' &&
          widget.book.authenticity != HadithAuthenticity.sahihAll) {
        final grade = h.detectedInlineGrade ?? '';
        if (_gradeFilter == 'sahih' && !grade.contains('صحيح')) return false;
        if (_gradeFilter == 'hasan' && !grade.contains('حسن')) return false;
        if (_gradeFilter == 'daif' && !grade.contains('ضعيف')) return false;
      }
      if (q.isNotEmpty) {
        final matchesText =
            h.arabic.contains(q) || h.englishText.toLowerCase().contains(q.toLowerCase());
        final matchesNum = h.idInBook.toString() == q || h.id.toString() == q;
        if (!matchesText && !matchesNum) return false;
      }
      return true;
    }).toList();

    final authColor = _authenticityColor(widget.book.authenticity);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor:
              isDark ? AppColors.modernSurface : AppColors.classicBackground,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.book.arabicTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${widget.book.authenticity.label} • ${allHadiths.length} حديث',
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تصغير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize - 1.5).clamp(14, 28)),
              icon: const Icon(Icons.text_decrease_rounded),
            ),
            IconButton(
              tooltip: 'تكبير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize + 1.5).clamp(14, 28)),
              icon: const Icon(Icons.text_increase_rounded),
            ),
            if ((_data?.chapters.isNotEmpty ?? false))
              IconButton(
                tooltip: 'الأبواب',
                onPressed: () => _openChaptersSheet(isDark),
                icon: Icon(Icons.format_list_bulleted_rounded, color: accent),
              ),
          ],
        ),
        body: _loading
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        color: accent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'جاري تحميل ${widget.book.arabicTitle}...',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_progress > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${(_progress * 100).round()}%',
                          style: TextStyle(color: accent, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_off_rounded,
                              color: accent, size: 42),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: textPrimary, fontSize: 15),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('إعادة المحاولة'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      // Book source & authenticity clarification banner
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: authColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: authColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_user_rounded,
                                color: authColor, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${widget.book.authorArabic} — ${widget.book.clarification}',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Search + Chapter/Grade filter bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          controller: _searchCtrl,
                          style: TextStyle(color: textPrimary),
                          decoration: InputDecoration(
                            hintText: 'ابحث في نص الحديث أو رقمه...',
                            hintStyle: TextStyle(color: textSecondary),
                            prefixIcon:
                                Icon(Icons.search_rounded, color: accent),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: surface,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: accent.withValues(alpha: 0.25),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: accent.withValues(alpha: 0.22),
                              ),
                            ),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),

                      if (widget.book.authenticity !=
                              HadithAuthenticity.sahihAll ||
                          _selectedChapterId != null)
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                            children: [
                              if (_selectedChapterId != null)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: InputChip(
                                    label: Text(
                                      chapterMap[_selectedChapterId!] ??
                                          'باب $_selectedChapterId',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onDeleted: () => setState(
                                        () => _selectedChapterId = null),
                                  ),
                                ),
                              if (widget.book.authenticity !=
                                  HadithAuthenticity.sahihAll) ...[
                                for (final f in const [
                                  ('all', 'الكل'),
                                  ('sahih', 'صحيح (مصرّح به)'),
                                  ('hasan', 'حسن (مصرّح به)'),
                                  ('daif', 'ضعيف (مصرّح به)'),
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: ChoiceChip(
                                      label: Text(f.$2),
                                      selected: _gradeFilter == f.$1,
                                      selectedColor: primary,
                                      labelStyle: TextStyle(
                                        fontSize: 12,
                                        color: _gradeFilter == f.$1
                                            ? Colors.white
                                            : textPrimary,
                                      ),
                                      onSelected: (_) => setState(
                                          () => _gradeFilter = f.$1),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),

                      const SizedBox(height: 8),

                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'لا توجد أحاديث مطابقة للبحث',
                                  style: TextStyle(color: textSecondary),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 4, 14, AppSpacing.xl),
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, idx) {
                                  final item = filtered[idx];
                                  final badge = _gradeBadgeFor(item);
                                  final chTitle =
                                      chapterMap[item.chapterId] ?? '';
                                  final showEn =
                                      _expandedEnglish.contains(item.id);

                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: surface,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.25),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                              alpha: isDark ? 0.22 : 0.04),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // Top row: Hadith # + Source & Grade badge + Copy
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: primary.withValues(
                                                    alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                'حديث ${item.idInBook}',
                                                style: TextStyle(
                                                  color: primary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: badge.color
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: badge.color
                                                        .withValues(alpha: 0.4),
                                                  ),
                                                ),
                                                child: Text(
                                                  '${widget.book.arabicTitle} • ${badge.label}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: badge.color,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            FavoriteButton(
                                              color: accent,
                                              entry: () => SavedHadith(
                                                key: HadithLearningStore
                                                    .bookKey(widget.book.id,
                                                        item.idInBook),
                                                title:
                                                    '${widget.book.arabicTitle} • حديث ${item.idInBook}',
                                                text: item.arabic,
                                                source:
                                                    widget.book.arabicTitle,
                                                grade: item
                                                        .detectedInlineGrade ??
                                                    (widget.book.authenticity ==
                                                            HadithAuthenticity
                                                                .sahihAll
                                                        ? 'صحيح'
                                                        : ''),
                                                savedAt: DateTime.now(),
                                                bookId: widget.book.id,
                                                idInBook: item.idInBook,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'نسخ الحديث',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () async {
                                                final copyText =
                                                    '${item.arabic}\n\n[${widget.book.arabicTitle} - حديث ${item.idInBook} (${badge.label})]';
                                                await Clipboard.setData(
                                                    ClipboardData(
                                                        text: copyText));
                                                if (!mounted) return;
                                                ScaffoldMessenger.of(context)
                                                  ..hideCurrentSnackBar()
                                                  ..showSnackBar(
                                                    const SnackBar(
                                                      content:
                                                          Text('تم نسخ الحديث'),
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                              },
                                              icon: Icon(
                                                Icons.copy_rounded,
                                                size: 18,
                                                color: accent,
                                              ),
                                            ),
                                          ],
                                        ),

                                        if (chTitle.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            chTitle,
                                            style: TextStyle(
                                              color: accent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],

                                        const SizedBox(height: 10),

                                        // Arabic Matn & Isnad
                                        SelectableText(
                                          item.arabic,
                                          textAlign: TextAlign.justify,
                                          style: TextStyle(
                                            fontFamily:
                                                AppTypography.arabicFont,
                                            color: textPrimary,
                                            fontSize: _fontSize,
                                            height: 1.85,
                                          ),
                                        ),

                                        if (item.englishText.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: TextButton.icon(
                                              onPressed: () {
                                                setState(() {
                                                  if (showEn) {
                                                    _expandedEnglish
                                                        .remove(item.id);
                                                  } else {
                                                    _expandedEnglish
                                                        .add(item.id);
                                                  }
                                                });
                                              },
                                              icon: Icon(
                                                showEn
                                                    ? Icons.expand_less_rounded
                                                    : Icons.translate_rounded,
                                                size: 16,
                                              ),
                                              label: Text(
                                                showEn
                                                    ? 'إخفاء الترجمة'
                                                    : 'عرض الترجمة الإنجليزية',
                                                style: const TextStyle(
                                                    fontSize: 12),
                                              ),
                                            ),
                                          ),
                                          if (showEn)
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: bg,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                item.englishNarrator.isNotEmpty
                                                    ? '${item.englishNarrator}\n${item.englishText}'
                                                    : item.englishText,
                                                textDirection:
                                                    TextDirection.ltr,
                                                style: TextStyle(
                                                  color: textSecondary,
                                                  fontSize: 13.5,
                                                  height: 1.55,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
