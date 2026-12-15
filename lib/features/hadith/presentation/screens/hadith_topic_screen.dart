import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../data/hadeethenc_api.dart';
import '../../data/hadith_learning_store.dart';
import '../widgets/hadith_ui.dart';
import 'hadith_explained_screen.dart';

/// A HadeethEnc topic: its sub-topics and its explained hadiths.
class HadithTopicScreen extends StatefulWidget {
  const HadithTopicScreen({super.key, required this.category});

  final EncCategory category;

  @override
  State<HadithTopicScreen> createState() => _HadithTopicScreenState();
}

class _HadithTopicScreenState extends State<HadithTopicScreen> {
  final _api = HadeethEncApi.instance;
  final _scroll = ScrollController();

  List<EncCategory> _all = const [];
  List<EncCategory> _children = const [];
  late EncCategory _selected = widget.category;

  final List<EncSummary> _items = [];
  int _page = 0;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadChildren();
    _loadMore();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadChildren() async {
    try {
      final all = await _api.allCategories();
      if (!mounted) return;
      setState(() {
        _all = all;
        _children = all.where((c) => c.parentId == widget.category.id).toList();
      });
    } catch (_) {
      // Sub-topics are optional; the hadith list still works.
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _page >= _lastPage) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final category = _selected;
    try {
      final res = await _api.hadeeths(category.id, page: _page + 1);
      if (!mounted || category != _selected) return;
      setState(() {
        _items.addAll(res.items);
        _page = res.currentPage > 0 ? res.currentPage : _page + 1;
        _lastPage = res.lastPage > 0 ? res.lastPage : _page;
        _total = res.totalItems;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || category != _selected) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل الأحاديث. تحقق من اتصال الإنترنت.';
      });
    }
  }

  void _select(EncCategory c) {
    if (c == _selected) return;
    setState(() {
      _selected = c;
      _items.clear();
      _page = 0;
      _lastPage = 1;
      _total = 0;
      _loading = false;
    });
    _loadMore();
  }

  /// A sub-topic with its own sub-topics opens as a page; a leaf filters
  /// the list here.
  void _tapChild(EncCategory c) {
    if (_all.any((x) => x.parentId == c.id)) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => HadithTopicScreen(category: c)));
    } else {
      _select(c);
    }
  }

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
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.category.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${widget.category.count} حديث مشروح',
                style: TextStyle(
                  color: p.accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        body: ValueListenableBuilder<Box>(
          valueListenable: store.listenable(),
          builder: (context, _, __) => CustomScrollView(
            controller: _scroll,
            slivers: [
              if (_children.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'الأبواب الفرعية',
                          style: TextStyle(
                            color: p.subtle,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _chip(
                              p,
                              'الكل',
                              _selected == widget.category,
                              () => _select(widget.category),
                            ),
                            for (final c in _children)
                              _chip(
                                p,
                                '${c.title} (${c.count})',
                                _selected == c,
                                () => _tapChild(c),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    _total > 0
                        ? '${_selected.title} • $_total حديث'
                        : _selected.title,
                    style: TextStyle(
                      color: p.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final item = _items[i];
                    final status = store.status(
                      HadithLearningStore.encKey(item.id),
                    );
                    return _HadithTitleTile(
                      index: i + 1,
                      title: item.title,
                      status: status,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HadithExplainedScreen(
                            id: item.id,
                            title: item.title,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: _items.isEmpty ? 320 : 90,
                  child: _error != null
                      ? HadithStateView.error(
                          error: _error!,
                          onRetry: _loadMore,
                        )
                      : _loading
                      ? const HadithStateView.loading()
                      : _items.isEmpty
                      ? Center(
                          child: Text(
                            'لا توجد أحاديث في هذا الباب',
                            style: TextStyle(color: p.subtle),
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(
    HadithPalette p,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: p.primary,
      backgroundColor: p.surface,
      side: BorderSide(color: selected ? p.primary : p.border),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? p.onPrimary : p.text,
      ),
      showCheckmark: false,
    );
  }
}

class _HadithTitleTile extends StatelessWidget {
  const _HadithTitleTile({
    required this.index,
    required this.title,
    required this.status,
    required this.onTap,
  });

  final int index;
  final String title;
  final StudyStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final done = status != StudyStatus.fresh;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: p.card(radius: 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: done
                    ? HadithPalette.sahih.withValues(alpha: 0.15)
                    : p.accent.withValues(alpha: 0.14),
                child: done
                    ? Icon(
                        status == StudyStatus.memorized
                            ? Icons.workspace_premium_rounded
                            : Icons.check_rounded,
                        size: 16,
                        color: HadithPalette.sahih,
                      )
                    : Text(
                        '$index',
                        style: TextStyle(
                          color: p.isDark ? p.accent : p.primary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text, fontSize: 14, height: 1.55),
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: p.accent),
            ],
          ),
        ),
      ),
    );
  }
}
