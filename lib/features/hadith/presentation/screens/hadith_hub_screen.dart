import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/theme/app_typography.dart';
import '../../data/hadeethenc_api.dart';
import '../../data/hadith_learning_store.dart';
import '../../data/hadith_service.dart';
import '../../data/nawawi_forty.dart';
import '../widgets/hadith_ui.dart';
import 'hadith_book_screen.dart';
import 'hadith_explained_screen.dart';
import 'hadith_forty_screen.dart';
import 'hadith_topic_screen.dart';

/// Hadith home: learn (hadith of the day, Forty Hadith path, explained
/// topics), browse the books, and saved hadiths.
class HadithHubScreen extends StatefulWidget {
  const HadithHubScreen({super.key});

  @override
  State<HadithHubScreen> createState() => _HadithHubScreenState();
}

class _HadithHubScreenState extends State<HadithHubScreen> {
  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: p.bg,
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(child: _Header(p: p)),
              SliverPersistentHeader(pinned: true, delegate: _TabsDelegate(p)),
            ],
            body: const TabBarView(
              children: [_LearnTab(), _BooksTab(), _SavedTab()],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Header and tabs
// ─────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.p});
  final HadithPalette p;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(18, top + 14, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.isDark
              ? [const Color(0xFF17181C), p.bg]
              : [const Color(0xFF1A5C57), const Color(0xFF0F3D3A)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الأحاديث النبوية',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'تعلّم السنة وافهم معانيها، حديثاً بعد حديث',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'ما معنى صحيح وحسن وضعيف؟',
            onPressed: () => showGradingGuide(context),
            style: IconButton.styleFrom(
              backgroundColor: p.accent.withValues(alpha: 0.18),
            ),
            icon: Icon(Icons.info_outline_rounded, color: p.accent),
          ),
        ],
      ),
    );
  }
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate(this.p);
  final HadithPalette p;

  @override
  double get minExtent => 58;
  @override
  double get maxExtent => 58;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return Container(
      color: p.bg,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: TabBar(
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: p.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          labelColor: p.onPrimary,
          unselectedLabelColor: p.text,
          labelStyle: TextStyle(
            fontFamily: p.uiFont,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: p.uiFont,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
          tabs: const [
            Tab(height: 40, text: 'تعلّم'),
            Tab(height: 40, text: 'الكتب'),
            Tab(height: 40, text: 'محفوظاتي'),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsDelegate old) => old.p.isDark != p.isDark;
}

// ─────────────────────────────────────────────────────────────
// Learn tab
// ─────────────────────────────────────────────────────────────

class _LearnTab extends StatefulWidget {
  const _LearnTab();

  @override
  State<_LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<_LearnTab>
    with AutomaticKeepAliveClientMixin {
  late Future<EncHadeeth> _daily = HadeethEncApi.instance.hadithOfTheDay(
    DateTime.now(),
  );
  late Future<List<EncCategory>> _roots = HadeethEncApi.instance.roots();

  @override
  bool get wantKeepAlive => true;

  void _retry() => setState(() {
    _daily = HadeethEncApi.instance.hadithOfTheDay(DateTime.now());
    _roots = HadeethEncApi.instance.roots();
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = HadithPalette.of(context);
    final store = HadithLearningStore.instance;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        HadithSectionTitle('حديث اليوم', icon: Icons.wb_sunny_rounded),
        _DailyCard(future: _daily, onRetry: _retry),
        const SizedBox(height: 22),

        HadithSectionTitle('ابدأ رحلة الحفظ', icon: Icons.flag_rounded),
        ValueListenableBuilder<Box>(
          valueListenable: store.listenable(),
          builder: (context, _, __) {
            final cached = NawawiFortySource.instance.cached();
            final keys =
                cached?.map((h) => h.studyKey) ??
                List.generate(
                  42,
                  (i) => HadithLearningStore.bookKey('nawawi40', i + 1),
                );
            final prog = store.progress(keys);
            final started = prog.understood + prog.memorized > 0;
            return FortyProgressCard(
              total: cached?.length ?? 42,
              understood: prog.understood,
              memorized: prog.memorized,
              actionLabel: started ? 'تابع الحفظ' : 'ابدأ الأربعين النووية',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HadithFortyScreen()),
              ),
            );
          },
        ),
        const SizedBox(height: 22),

        HadithSectionTitle('تعلّم بالمواضيع', icon: Icons.category_rounded),
        Text(
          'أحاديث مشروحة مع الدرجة والتخريج ومعاني الكلمات والفوائد',
          style: TextStyle(color: p.subtle, fontSize: 12.5),
        ),
        const SizedBox(height: 10),
        FutureBuilder<List<EncCategory>>(
          future: _roots,
          builder: (context, snap) {
            if (snap.hasError) {
              return SizedBox(
                height: 200,
                child: HadithStateView.error(
                  error: 'تعذر تحميل المواضيع. تحقق من اتصال الإنترنت.',
                  onRetry: _retry,
                ),
              );
            }
            if (!snap.hasData) {
              return const SizedBox(
                height: 160,
                child: HadithStateView.loading(),
              );
            }
            final roots = snap.data!;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: roots.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.45,
              ),
              itemBuilder: (context, i) => _TopicCard(category: roots[i]),
            );
          },
        ),
        const SizedBox(height: 22),

        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => showGradingGuide(context),
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: p.card(),
            child: Row(
              children: [
                Icon(Icons.school_rounded, color: p.accent, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ما معنى صحيح وحسن وضعيف؟',
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'مدخل مبسّط إلى درجات الحديث ومصادره',
                        style: TextStyle(color: p.subtle, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: p.accent),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'الأحاديث المشروحة من ${HadeethEncApi.sourceName}',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.subtle, fontSize: 11.5),
        ),
      ],
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.future, required this.onRetry});

  final Future<EncHadeeth> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return FutureBuilder<EncHadeeth>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Container(
            height: 190,
            decoration: p.card(),
            child: HadithStateView.error(
              error: 'تعذر تحميل حديث اليوم.',
              onRetry: onRetry,
            ),
          );
        }
        if (!snap.hasData) {
          return Container(
            height: 190,
            decoration: p.card(),
            child: const HadithStateView.loading(),
          );
        }
        final h = snap.data!;
        void open() => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => HadithExplainedScreen(id: h.id, preloaded: h),
          ),
        );
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: open,
            child: Ink(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.accent.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (h.grade.isNotEmpty)
                        HadithPill(
                          label: h.grade,
                          color: HadithPalette.gradeColor(h.grade),
                          icon: Icons.verified_rounded,
                        ),
                      if (h.attribution.isNotEmpty)
                        HadithPill(
                          label: h.attribution,
                          color: p.isDark ? p.accent : p.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    h.text,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicFont,
                      color: p.text,
                      fontSize: 19,
                      height: 1.85,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.lightbulb_rounded, size: 17, color: p.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'اقرأ الشرح ومعاني الكلمات والفوائد',
                          style: TextStyle(
                            color: p.isDark ? p.accent : p.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, color: p.accent),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.category});
  final EncCategory category;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => HadithTopicScreen(category: category),
          ),
        ),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: p.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  topicIcon(category.title),
                  color: p.accent,
                  size: 21,
                ),
              ),
              const Spacer(),
              Text(
                category.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${category.count} حديث',
                style: TextStyle(color: p.subtle, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Books tab
// ─────────────────────────────────────────────────────────────

class _BooksTab extends StatefulWidget {
  const _BooksTab();

  @override
  State<_BooksTab> createState() => _BooksTabState();
}

class _BooksTabState extends State<_BooksTab>
    with AutomaticKeepAliveClientMixin {
  String _query = '';
  Set<String> _cachedIds = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _refreshCached();
  }

  Future<void> _refreshCached() async {
    final ids = await HadithService.instance.cachedBookIds();
    if (mounted) setState(() => _cachedIds = ids);
  }

  static const _sections = [
    (
      HadithCategory.sahihain,
      'الصحيحان',
      'أصح كتب الحديث، وكل أحاديثهما المسندة صحيحة',
    ),
    (
      HadithCategory.selected,
      'المختارات والآداب',
      'كتب مختصرة مناسبة للتعلّم والحفظ',
    ),
    (
      HadithCategory.sunan,
      'السنن والمسانيد',
      'دواوين كبيرة فيها الصحيح والحسن وقد يكون فيها الضعيف',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = HadithPalette.of(context);
    final q = _query.trim();
    bool match(HadithBookMeta b) =>
        q.isEmpty || b.arabicTitle.contains(q) || b.authorArabic.contains(q);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        TextField(
          style: TextStyle(color: p.text),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الكتاب أو الإمام',
            hintStyle: TextStyle(color: p.subtle),
            prefixIcon: Icon(Icons.search_rounded, color: p.accent),
            filled: true,
            fillColor: p.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.border),
            ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        for (final s in _sections) ...[
          if (HadithService.books.any(
            (b) => b.category == s.$1 && match(b),
          )) ...[
            HadithSectionTitle(s.$2),
            Transform.translate(
              offset: const Offset(0, -6),
              child: Text(
                s.$3,
                style: TextStyle(color: p.subtle, fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 6),
            for (final b in HadithService.books.where(
              (b) => b.category == s.$1 && match(b),
            )) ...[
              _BookTile(
                book: b,
                cached: _cachedIds.contains(b.id),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HadithBookScreen(book: b),
                    ),
                  );
                  _refreshCached();
                },
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

Color authenticityColor(HadithAuthenticity a) => switch (a) {
  HadithAuthenticity.sahihAll => HadithPalette.sahih,
  HadithAuthenticity.mostlySahihHasan => HadithPalette.hasan,
  HadithAuthenticity.mixed => HadithPalette.mixed,
};

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.cached,
    required this.onTap,
  });

  final HadithBookMeta book;
  final bool cached;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final c = authenticityColor(book.authenticity);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: p.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: p.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.arabicTitle,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          book.authorArabic,
                          style: TextStyle(color: p.subtle, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, color: p.accent),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                book.clarification,
                style: TextStyle(color: p.subtle, fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  HadithPill(
                    label: book.authenticity.label,
                    color: c,
                    icon: book.authenticity == HadithAuthenticity.sahihAll
                        ? Icons.verified_rounded
                        : Icons.info_outline_rounded,
                  ),
                  const Spacer(),
                  Icon(
                    cached
                        ? Icons.offline_pin_rounded
                        : Icons.cloud_download_outlined,
                    size: 14,
                    color: cached ? HadithPalette.sahih : p.subtle,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    cached ? 'متاح دون إنترنت' : 'يُحمّل عند الفتح',
                    style: TextStyle(
                      color: cached ? HadithPalette.sahih : p.subtle,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Saved tab
// ─────────────────────────────────────────────────────────────

class _SavedTab extends StatelessWidget {
  const _SavedTab();

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final store = HadithLearningStore.instance;
    return ValueListenableBuilder<Box>(
      valueListenable: store.listenable(),
      builder: (context, _, __) {
        final favs = store.favorites();
        final studied = store.allStudied().values;
        final understood = studied
            .where((s) => s == StudyStatus.understood)
            .length;
        final memorized = studied
            .where((s) => s == StudyStatus.memorized)
            .length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Row(
              children: [
                _StatBox(
                  icon: Icons.favorite_rounded,
                  value: favs.length,
                  label: 'في المفضلة',
                ),
                const SizedBox(width: 10),
                _StatBox(
                  icon: Icons.lightbulb_rounded,
                  value: understood,
                  label: 'فهمته',
                ),
                const SizedBox(width: 10),
                _StatBox(
                  icon: Icons.workspace_premium_rounded,
                  value: memorized,
                  label: 'حفظته',
                ),
              ],
            ),
            const SizedBox(height: 18),
            HadithSectionTitle('المفضلة', icon: Icons.favorite_rounded),
            if (favs.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: p.card(),
                child: Column(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      color: p.accent,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'لم تحفظ أي حديث بعد',
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اضغط على ♡ في أي حديث ليظهر هنا، حتى دون إنترنت.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.subtle, fontSize: 12.5),
                    ),
                  ],
                ),
              )
            else
              for (final f in favs) ...[
                _SavedTile(item: f),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: p.card(radius: 16),
        child: Column(
          children: [
            Icon(icon, color: p.accent, size: 20),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(label, style: TextStyle(color: p.subtle, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}

class _SavedTile extends StatelessWidget {
  const _SavedTile({required this.item});
  final SavedHadith item;

  Future<void> _open(BuildContext context) async {
    if (item.encId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HadithExplainedScreen(id: item.encId!),
        ),
      );
      return;
    }
    if (item.bookId == 'nawawi40') {
      try {
        final list = await NawawiFortySource.instance.load();
        final i = list.indexWhere((h) => h.number == item.idInBook);
        if (!context.mounted || i < 0) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FortyStudyScreen(list: list, initialIndex: i),
          ),
        );
        return;
      } catch (_) {
        // Offline: fall through to the saved copy.
      }
    }
    if (!context.mounted) return;
    showSavedHadithSheet(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(context),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: p.card(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.title.isNotEmpty)
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.isDark ? p.accent : p.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      item.text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.arabicFont,
                        color: p.text,
                        fontSize: 16,
                        height: 1.75,
                      ),
                    ),
                    if (item.grade.isNotEmpty || item.source.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (item.grade.isNotEmpty)
                            HadithPill(
                              label: item.grade,
                              color: HadithPalette.gradeColor(item.grade),
                            ),
                          if (item.source.isNotEmpty && item.encId != null)
                            HadithPill(label: item.source, color: p.subtle),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'إزالة',
                onPressed: () =>
                    HadithLearningStore.instance.toggleFavorite(item),
                icon: const Icon(
                  Icons.favorite_rounded,
                  color: HadithPalette.daif,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a saved hadith from its stored copy.
void showSavedHadithSheet(BuildContext context, SavedHadith item) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = HadithPalette.of(ctx);
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.8,
          ),
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            18 + MediaQuery.of(ctx).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: p.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  style: TextStyle(
                    color: p.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                HadithMatn(item.text),
                if (item.source.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.source,
                    style: TextStyle(
                      color: p.subtle,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

// ─────────────────────────────────────────────────────────────
// Grading guide
// ─────────────────────────────────────────────────────────────

/// A short guide to hadith grades and to how the books differ.
void showGradingGuide(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = HadithPalette.of(ctx);
      Widget tile(Color c, String title, String body) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: c,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(color: p.text, fontSize: 12.5, height: 1.55),
            ),
          ],
        ),
      );
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            18 + MediaQuery.of(ctx).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: p.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'درجات الحديث',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                tile(
                  HadithPalette.sahih,
                  'الصحيح',
                  'ما اتصل سنده بنقل العدل تامّ الضبط عن مثله إلى منتهاه، من غير شذوذ ولا علّة. ويُعمل به ويُحتج به.',
                ),
                tile(
                  HadithPalette.hasan,
                  'الحسن',
                  'كالصحيح في شروطه إلا أن بعض رواته أخفّ ضبطاً. وهو مقبول يُحتج به.',
                ),
                tile(
                  HadithPalette.daif,
                  'الضعيف',
                  'ما فقد شرطاً من شروط القبول، كانقطاع السند أو ضعف أحد الرواة. ولا يُنسب إلى النبي ﷺ على وجه الجزم.',
                ),
                tile(
                  HadithPalette.sahih,
                  'متفق عليه',
                  'ما اتفق البخاري ومسلم على روايته في صحيحيهما من حديث الصحابي نفسه، وهو أعلى درجات الصحيح.',
                ),
                const SizedBox(height: 10),
                Text(
                  'درجة الكتب في هذا التطبيق',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                tile(
                  HadithPalette.sahih,
                  'صحيح البخاري وصحيح مسلم',
                  'جميع الأحاديث المسندة فيهما صحيحة بإجماع أهل العلم.',
                ),
                tile(
                  HadithPalette.hasan,
                  'موطأ مالك، رياض الصالحين، الأربعون النووية',
                  'التزم أصحابها غالباً إيراد الصحيح والحسن.',
                ),
                tile(
                  HadithPalette.mixed,
                  'السنن الأربعة، مسند أحمد، الدارمي وغيرها',
                  'فيها الصحيح والحسن وقد يكون فيها الضعيف، فيُرجع إلى حكم المحدّثين على كل حديث بعينه.',
                ),
                tile(
                  p.isDark ? p.accent : p.primary,
                  'الأحاديث المشروحة',
                  'أحاديث قسم «تعلّم بالمواضيع» وحديث اليوم من ${HadeethEncApi.sourceName}، وتأتي مع درجة كل حديث وتخريجه.',
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
