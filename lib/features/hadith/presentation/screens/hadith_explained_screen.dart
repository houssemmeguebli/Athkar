import 'package:flutter/material.dart';

import '../../data/hadeethenc_api.dart';
import '../../data/hadith_learning_store.dart';
import '../widgets/hadith_ui.dart';
import '../widgets/memorize_view.dart';
import '../widgets/study_actions.dart';

/// One hadith from HadeethEnc with everything needed to understand it:
/// text, grade, source, explanation, lessons, word meanings and references.
class HadithExplainedScreen extends StatefulWidget {
  const HadithExplainedScreen({
    super.key,
    required this.id,
    this.title,
    this.preloaded,
  });

  final String id;
  final String? title;
  final EncHadeeth? preloaded;

  @override
  State<HadithExplainedScreen> createState() => _HadithExplainedScreenState();
}

class _HadithExplainedScreenState extends State<HadithExplainedScreen> {
  late Future<EncHadeeth> _future = widget.preloaded != null
      ? Future.value(widget.preloaded!)
      : HadeethEncApi.instance.hadeeth(widget.id);
  double _fontSize = 21;
  bool _memorize = false;

  void _retry() =>
      setState(() => _future = HadeethEncApi.instance.hadeeth(widget.id));

  SavedHadith _entry(EncHadeeth h) => SavedHadith(
    key: HadithLearningStore.encKey(h.id),
    title: h.title,
    text: h.text,
    source: h.attribution,
    grade: h.grade,
    savedAt: DateTime.now(),
    encId: h.id,
  );

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.hero,
          foregroundColor: Colors.white,
          title: const Text(
            'شرح الحديث',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تصغير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize - 1.5).clamp(15, 32)),
              icon: const Icon(Icons.text_decrease_rounded),
            ),
            IconButton(
              tooltip: 'تكبير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize + 1.5).clamp(15, 32)),
              icon: const Icon(Icons.text_increase_rounded),
            ),
            FutureBuilder<EncHadeeth>(
              future: _future,
              builder: (_, snap) => snap.hasData
                  ? FavoriteButton(
                      entry: () => _entry(snap.data!),
                      color: Colors.white,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        body: FutureBuilder<EncHadeeth>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return HadithStateView.error(
                error: 'تعذر تحميل الحديث. تحقق من اتصال الإنترنت.',
                onRetry: _retry,
              );
            }
            if (!snap.hasData) return const HadithStateView.loading();
            return _body(context, p, snap.data!);
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, HadithPalette p, EncHadeeth h) {
    final gradeColor = HadithPalette.gradeColor(h.grade);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (h.title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              h.title,
              style: TextStyle(
                color: p.text,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                height: 1.5,
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (h.grade.isNotEmpty)
              HadithPill(
                label: 'الدرجة: ${h.grade}',
                color: gradeColor,
                icon: Icons.verified_rounded,
              ),
            if (h.attribution.isNotEmpty)
              HadithPill(
                label: 'المصدر: ${h.attribution}',
                color: p.primary,
                icon: Icons.menu_book_rounded,
              ),
          ],
        ),
        const SizedBox(height: 12),

        // The hadith text, or the memorize view.
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: p.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (h.intro.isNotEmpty) ...[
                Text(
                  h.intro,
                  style: TextStyle(color: p.subtle, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 6),
              ],
              if (_memorize)
                MemorizeView(text: h.text, fontSize: _fontSize)
              else
                HadithMatn(h.text, fontSize: _fontSize),
              const SizedBox(height: 6),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => _memorize = !_memorize),
                    icon: Icon(
                      _memorize
                          ? Icons.visibility_rounded
                          : Icons.psychology_alt_rounded,
                      size: 18,
                    ),
                    label: Text(_memorize ? 'عرض النص' : 'اختبر حفظك'),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'نسخ',
                    onPressed: () => copyHadith(
                      context,
                      '${h.text}\n\n[${h.attribution}${h.grade.isNotEmpty ? ' - ${h.grade}' : ''}]',
                    ),
                    icon: Icon(Icons.copy_rounded, size: 19, color: p.accent),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        StudyStatusBar(studyKey: HadithLearningStore.encKey(h.id)),
        const SizedBox(height: 18),

        if (h.words.isNotEmpty)
          _Section(
            icon: Icons.translate_rounded,
            title: 'معاني الكلمات',
            child: Column(
              children: [
                for (final w in h.words)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            w.word,
                            style: TextStyle(
                              color: p.isDark ? p.accent : p.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            w.meaning,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 14,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

        if (h.explanation.isNotEmpty)
          _Section(
            icon: Icons.lightbulb_rounded,
            title: 'الشرح',
            child: SelectableText(
              h.explanation,
              textAlign: TextAlign.justify,
              style: TextStyle(color: p.text, fontSize: 15, height: 1.8),
            ),
          ),

        if (h.hints.isNotEmpty)
          _Section(
            icon: Icons.tips_and_updates_rounded,
            title: 'من فوائد الحديث',
            child: Column(
              children: [
                for (var i = 0; i < h.hints.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: p.primary.withValues(alpha: 0.14),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: p.isDark ? p.accent : p.primary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            h.hints[i],
                            style: TextStyle(
                              color: p.text,
                              fontSize: 14.5,
                              height: 1.65,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

        if (h.reference.isNotEmpty)
          _Section(
            icon: Icons.library_books_rounded,
            title: 'المراجع',
            initiallyOpen: false,
            child: Text(
              h.reference,
              style: TextStyle(color: p.subtle, fontSize: 13, height: 1.7),
            ),
          ),

        const SizedBox(height: 6),
        Text(
          'المصدر: ${HadeethEncApi.sourceName}',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.subtle, fontSize: 11.5),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.initiallyOpen = true,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final bool initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: p.card(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyOpen,
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            expandedAlignment: Alignment.centerRight,
            iconColor: p.accent,
            collapsedIconColor: p.accent,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            leading: Icon(icon, color: p.accent),
            title: Text(
              title,
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.bold,
                fontSize: 15.5,
              ),
            ),
            children: [child],
          ),
        ),
      ),
    );
  }
}
