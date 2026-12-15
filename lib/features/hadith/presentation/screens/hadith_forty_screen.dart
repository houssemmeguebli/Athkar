import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../data/hadith_learning_store.dart';
import '../../data/nawawi_forty.dart';
import '../widgets/hadith_ui.dart';
import '../widgets/memorize_view.dart';
import '../widgets/study_actions.dart';

/// Learning path for الأربعون النووية: track what was understood and
/// memorized, one hadith at a time.
class HadithFortyScreen extends StatefulWidget {
  const HadithFortyScreen({super.key});

  @override
  State<HadithFortyScreen> createState() => _HadithFortyScreenState();
}

class _HadithFortyScreenState extends State<HadithFortyScreen> {
  late Future<List<FortyHadith>> _future = NawawiFortySource.instance.load();

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final store = HadithLearningStore.instance;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.hero,
          foregroundColor: Colors.white,
          title: const Text(
            'الأربعون النووية',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        body: FutureBuilder<List<FortyHadith>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return HadithStateView.error(
                error: 'تعذر تحميل الأربعين النووية. تحقق من اتصال الإنترنت.',
                onRetry: () =>
                    setState(() => _future = NawawiFortySource.instance.load()),
              );
            }
            if (!snap.hasData) return const HadithStateView.loading();
            final list = snap.data!;
            return ValueListenableBuilder<Box>(
              valueListenable: store.listenable(),
              builder: (context, _, __) {
                final prog = store.progress(list.map((h) => h.studyKey));
                final nextIndex = list.indexWhere(
                  (h) => store.status(h.studyKey) == StudyStatus.fresh,
                );
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    FortyProgressCard(
                      total: list.length,
                      understood: prog.understood,
                      memorized: prog.memorized,
                      actionLabel: nextIndex < 0
                          ? 'راجع من البداية'
                          : (prog.understood + prog.memorized == 0
                                ? 'ابدأ بالحديث الأول'
                                : 'تابع: الحديث ${list[nextIndex].number}'),
                      onAction: () =>
                          _open(context, list, nextIndex < 0 ? 0 : nextIndex),
                    ),
                    const SizedBox(height: 18),
                    for (var i = 0; i < list.length; i++) ...[
                      _FortyTile(
                        hadith: list[i],
                        status: store.status(list[i].studyKey),
                        onTap: () => _open(context, list, i),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _open(BuildContext context, List<FortyHadith> list, int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FortyStudyScreen(list: list, initialIndex: index),
      ),
    );
  }
}

/// Progress summary for the Forty Hadith, used here and on the hub.
class FortyProgressCard extends StatelessWidget {
  const FortyProgressCard({
    super.key,
    required this.total,
    required this.understood,
    required this.memorized,
    required this.actionLabel,
    required this.onAction,
  });

  final int total;
  final int understood;
  final int memorized;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final done = understood + memorized;
    final ratio = total == 0 ? 0.0 : done / total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.isDark
              ? [const Color(0xFF1C1D21), const Color(0xFF141518)]
              : [const Color(0xFF1A5C57), const Color(0xFF0F3D3A)],
        ),
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: ratio,
                      strokeWidth: 5,
                      color: p.accent,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                    Center(
                      child: Text(
                        '${(ratio * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'رحلة الأربعين النووية',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'فهمت $understood • حفظت $memorized • من $total حديثاً',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.isDark ? p.onPrimary : const Color(0xFF0F3D3A),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              actionLabel,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _FortyTile extends StatelessWidget {
  const _FortyTile({
    required this.hadith,
    required this.status,
    required this.onTap,
  });

  final FortyHadith hadith;
  final StudyStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final color = switch (status) {
      StudyStatus.memorized => HadithPalette.sahih,
      StudyStatus.understood => HadithPalette.hasan,
      StudyStatus.fresh => p.subtle,
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: p.card(radius: 16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  '${hadith.number}',
                  style: TextStyle(
                    color: p.isDark ? p.accent : p.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hadith.preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13.5,
                        height: 1.55,
                      ),
                    ),
                    if (status != StudyStatus.fresh) ...[
                      const SizedBox(height: 4),
                      Text(
                        status.label,
                        style: TextStyle(
                          color: color,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(switch (status) {
                StudyStatus.memorized => Icons.workspace_premium_rounded,
                StudyStatus.understood => Icons.check_circle_rounded,
                StudyStatus.fresh => Icons.chevron_left_rounded,
              }, color: status == StudyStatus.fresh ? p.accent : color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Swipeable study pages, one per hadith.
class FortyStudyScreen extends StatefulWidget {
  const FortyStudyScreen({
    super.key,
    required this.list,
    required this.initialIndex,
  });

  final List<FortyHadith> list;
  final int initialIndex;

  @override
  State<FortyStudyScreen> createState() => _FortyStudyScreenState();
}

class _FortyStudyScreenState extends State<FortyStudyScreen> {
  late final PageController _pc = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  bool _memorize = false;
  double _fontSize = 22;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.list.length) return;
    _pc.animateToPage(
      next,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final current = widget.list[_index];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.hero,
          foregroundColor: Colors.white,
          title: Text(
            'الحديث ${current.number} من ${widget.list.length}',
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تصغير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize - 1.5).clamp(15, 34)),
              icon: const Icon(Icons.text_decrease_rounded),
            ),
            IconButton(
              tooltip: 'تكبير الخط',
              onPressed: () =>
                  setState(() => _fontSize = (_fontSize + 1.5).clamp(15, 34)),
              icon: const Icon(Icons.text_increase_rounded),
            ),
            FavoriteButton(
              color: Colors.white,
              entry: () => SavedHadith(
                key: current.studyKey,
                title: 'الأربعون النووية • الحديث ${current.number}',
                text: current.body,
                source: current.takhrij,
                grade: '',
                savedAt: DateTime.now(),
                bookId: 'nawawi40',
                idInBook: current.number,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / widget.list.length,
              minHeight: 3,
              color: p.accent,
              backgroundColor: p.accent.withValues(alpha: 0.12),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: widget.list.length,
                onPageChanged: (i) => setState(() {
                  _index = i;
                  _memorize = false;
                }),
                itemBuilder: (context, i) {
                  final h = widget.list[i];
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        decoration: p.card(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_memorize && i == _index)
                              MemorizeView(text: h.body, fontSize: _fontSize)
                            else
                              HadithMatn(h.body, fontSize: _fontSize),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _memorize = !_memorize),
                                  icon: Icon(
                                    _memorize
                                        ? Icons.visibility_rounded
                                        : Icons.psychology_alt_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _memorize ? 'عرض النص' : 'اختبر حفظك',
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'نسخ',
                                  onPressed: () => copyHadith(
                                    context,
                                    '${h.body}\n${h.takhrij}\n[الأربعون النووية - ${h.number}]',
                                  ),
                                  icon: Icon(
                                    Icons.copy_rounded,
                                    size: 19,
                                    color: p.accent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (h.takhrij.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: p.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 17,
                                    color: p.accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'التخريج والدرجة (من كلام الإمام النووي)',
                                    style: TextStyle(
                                      color: p.text,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                h.takhrij,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 14,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      StudyStatusBar(studyKey: h.studyKey),
                      const SizedBox(height: 14),
                      _StudyTips(),
                    ],
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _index > 0 ? () => _go(-1) : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: const Text('السابق'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _index < widget.list.length - 1
                            ? () => _go(1)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: p.primary,
                          foregroundColor: p.onPrimary,
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('التالي'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyTips extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    const tips = [
      'اقرأ الحديث بتمهّل مرتين أو ثلاثاً.',
      'افهم المعنى العام وكلماته قبل أن تبدأ الحفظ.',
      'استعمل «اختبر حفظك» وزد الصعوبة تدريجياً.',
      'راجع ما حفظته في اليوم التالي ثم بعد أسبوع.',
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.card(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school_rounded, size: 18, color: p.accent),
              const SizedBox(width: 6),
              Text(
                'طريقة مقترحة للحفظ',
                style: TextStyle(
                  color: p.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < tips.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${i + 1}. ${tips[i]}',
                style: TextStyle(color: p.subtle, fontSize: 12.5, height: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}
