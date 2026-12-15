import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/quran_fonts_service.dart';
import '../../../quran/data/quran_riwaya_service.dart';
import '../../data/hifz_audio.dart';
import '../../data/hifz_repository.dart';
import '../../data/hifz_text_source.dart';
import '../../domain/hifz_scheduler.dart';
import '../widgets/hifz_mushaf_page.dart';
import '../widgets/hifz_widgets.dart';

enum HifzSessionKind { memorize, review }

/// The memorization page: the mushaf pages of the passage are shown with
/// its ayahs hidden in their real places. The user recites the next ayah from
/// memory, presses + to reveal it where it sits on the page, rates it, and
/// can hide it again with −. Ratings feed the spaced-repetition schedule.
class HifzSessionScreen extends ConsumerStatefulWidget {
  const HifzSessionScreen({
    super.key,
    required this.riwaya,
    required this.ayahs,
    required this.kind,
    required this.title,
    this.range,
  });

  final QuranRiwaya riwaya;

  /// The ayahs to recite, in order.
  final List<HifzAyah> ayahs;
  final HifzSessionKind kind;
  final String title;

  /// The saved passage this session belongs to, to remember the position.
  final HifzRange? range;

  @override
  ConsumerState<HifzSessionScreen> createState() => _HifzSessionScreenState();
}

class _HifzSessionScreenState extends ConsumerState<HifzSessionScreen> {
  final _repo = HifzRepository.instance;
  final _audio = HifzAudio();

  int _revealed = 0;
  int _hintWords = 0;
  String? _selectedKey;
  final Map<String, HifzRating> _ratings = {};

  /// Schedule of each ayah before its first rating in this session, so a
  /// changed rating replaces the earlier one instead of counting twice.
  final Map<String, HifzCardState?> _before = {};

  late double _fontScale = _repo.fontScale;
  late int _repeat = _repo.repeatCount;
  late bool _autoPlay = _repo.autoPlayOnReveal;

  late final List<int> _pages;
  late final Map<String, int> _indexOf;
  late final PageController _pageCtrl;
  int _pageIndex = 0;

  static const _repeatOptions = [1, 3, 5, 10, 0];

  List<HifzAyah> get _ayahs => widget.ayahs;
  int get _total => _ayahs.length;
  bool get _done => _revealed >= _total;
  HifzAyah? get _next => _done ? null : _ayahs[_revealed];

  HifzAyah? get _selected {
    final i = _selectedKey == null ? null : _indexOf[_selectedKey!];
    return i == null ? null : _ayahs[i];
  }

  @override
  void initState() {
    super.initState();
    _pages = (_ayahs.map((a) => a.page).toSet().toList()..sort());
    _indexOf = {for (var i = 0; i < _total; i++) _ayahs[i].key: i};
    final pos = widget.range?.position ?? 0;
    if (pos > 0 && pos < _total) {
      _revealed = pos;
      _selectedKey = _ayahs[pos - 1].key;
    }
    final focus = _next ?? (_total > 0 ? _ayahs.last : null);
    _pageIndex = focus == null ? 0 : _pages.indexOf(focus.page).clamp(0, _pages.length - 1);
    _pageCtrl = PageController(initialPage: _pageIndex);
  }

  @override
  void dispose() {
    final range = widget.range;
    if (range != null) {
      _repo.saveRange(range.copyWith(position: _done ? 0 : _revealed));
    }
    _audio.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _showPageOf(HifzAyah? ayah) {
    if (ayah == null) return;
    final i = _pages.indexOf(ayah.page);
    if (i < 0 || i == _pageIndex || !_pageCtrl.hasClients) return;
    _pageCtrl.animateToPage(
      i,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOut,
    );
  }

  void _reveal() {
    final ayah = _next;
    if (ayah == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _revealed++;
      _hintWords = 0;
      _selectedKey = ayah.key;
    });
    _showPageOf(ayah);
    if (_autoPlay) _play(ayah);
    if (_done) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showSummary();
      });
    }
  }

  void _hide() {
    if (_revealed == 0) return;
    HapticFeedback.selectionClick();
    final hidden = _ayahs[_revealed - 1];
    if (_audio.playingKey.value == hidden.key) _audio.stop();
    setState(() {
      _revealed--;
      _hintWords = 0;
      _selectedKey = _revealed > 0 ? _ayahs[_revealed - 1].key : null;
    });
    _showPageOf(hidden);
  }

  void _hint() {
    final next = _next;
    if (next == null) return;
    if (_hintWords >= next.words.length) return;
    HapticFeedback.lightImpact();
    setState(() => _hintWords++);
    _showPageOf(next);
  }

  void _onTapAyah(int surah, int ayah) {
    final key = HifzAyah.keyOf(widget.riwaya, surah, ayah);
    final i = _indexOf[key];
    if (i == null || i >= _revealed) return;
    setState(() => _selectedKey = key);
  }

  Future<void> _rate(HifzAyah ayah, HifzRating rating) async {
    final previous = _ratings[ayah.key];
    if (previous == rating) return;
    HapticFeedback.lightImpact();
    if (previous != null) {
      await _repo.undoRating(ayah, _before[ayah.key]);
    } else {
      _before[ayah.key] = _repo.card(ayah.riwaya, ayah.surah, ayah.ayah);
    }
    await _repo.rate(ayah, rating);
    if (!mounted) return;
    setState(() => _ratings[ayah.key] = rating);
  }

  Future<void> _play(HifzAyah ayah) async {
    if (_audio.playingKey.value == ayah.key) {
      await _audio.stop();
      return;
    }
    final ok = await _audio.play(ayah, times: _repeat);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.riwaya == QuranRiwaya.qaloon
                  ? 'تعذر تشغيل الآية برواية قالون، تحقق من الاتصال بالإنترنت'
                  : 'تعذر تشغيل الآية، تحقق من الاتصال بالإنترنت',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
    }
  }

  void _cycleRepeat() {
    final i = _repeatOptions.indexOf(_repeat);
    final next = _repeatOptions[(i + 1) % _repeatOptions.length];
    setState(() => _repeat = next);
    _repo.setRepeatCount(next);
  }

  void _setFontScale(double v) {
    final s = v.clamp(0.8, 1.8).toDouble();
    setState(() => _fontScale = s);
    _repo.setFontScale(s);
  }

  void _restart() {
    _audio.stop();
    setState(() {
      _revealed = 0;
      _hintWords = 0;
      _selectedKey = null;
      _ratings.clear();
      _before.clear();
    });
    _showPageOf(_next);
  }

  void _revealAll() {
    setState(() {
      _revealed = _total;
      _hintWords = 0;
      _selectedKey = _total > 0 ? _ayahs.last.key : null;
    });
  }

  void _retryMistakes() {
    final again = _ayahs
        .where((a) =>
            _ratings[a.key] == HifzRating.wrong ||
            _ratings[a.key] == HifzRating.hard)
        .toList();
    if (again.isEmpty) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HifzSessionScreen(
          riwaya: widget.riwaya,
          ayahs: again,
          kind: HifzSessionKind.review,
          title: 'إعادة الآيات الصعبة',
        ),
      ),
    );
  }

  void _showSummary() {
    final values = _ratings.values;
    final wrong = values.where((r) => r == HifzRating.wrong).length;
    final hard = values.where((r) => r == HifzRating.hard).length;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: SafeArea(
            child: HifzSummaryCard(
              total: _total,
              rated: _ratings.length,
              good: values.where((r) => r == HifzRating.good).length,
              hard: hard,
              wrong: wrong,
              onRetryMistakes: wrong + hard > 0
                  ? () {
                      Navigator.pop(ctx);
                      _retryMistakes();
                    }
                  : null,
              onRestart: () {
                Navigator.pop(ctx);
                _restart();
              },
              onFinish: () {
                Navigator.pop(ctx);
                Navigator.of(context).maybePop();
              },
              onClose: () => Navigator.pop(ctx),
            ),
          ),
        ),
      ),
    );
  }

  HifzAyahView _viewOf(int surah, int ayah) {
    final i = _indexOf[HifzAyah.keyOf(widget.riwaya, surah, ayah)];
    if (i == null) return HifzAyahView.context;
    if (i < _revealed) return HifzAyahView.revealed;
    if (i == _revealed) return HifzAyahView.next;
    return HifzAyahView.hidden;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicPrimary;
    final font = ref.watch(quranUiFontProvider);
    final rated = _ratings.length;
    final correct = _ratings.values.where((r) => r != HifzRating.wrong).length;
    final isHafs = widget.riwaya == QuranRiwaya.hafs;

    final model = HifzPageModel(
      viewOf: _viewOf,
      ratingOf: (s, a) => _ratings[HifzAyah.keyOf(widget.riwaya, s, a)],
      hintWords: _hintWords,
      selectedKey: _selectedKey,
      onTapAyah: _onTapAyah,
    );

    final selected = _selected;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                '${widget.kind == HifzSessionKind.memorize ? 'حفظ' : 'مراجعة'} • ${widget.riwaya.arabicTitle}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          actions: [
            Tooltip(
              message: 'عدد مرات تكرار الاستماع',
              child: TextButton.icon(
                onPressed: _cycleRepeat,
                icon: Icon(Icons.repeat_rounded, size: 18, color: accent),
                label: Text(
                  _repeat == 0 ? '∞' : '×$_repeat',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (v) {
                switch (v) {
                  case 'bigger':
                    _setFontScale(_fontScale + 0.1);
                  case 'smaller':
                    _setFontScale(_fontScale - 0.1);
                  case 'autoplay':
                    setState(() => _autoPlay = !_autoPlay);
                    _repo.setAutoPlayOnReveal(_autoPlay);
                  case 'all':
                    _revealAll();
                  case 'restart':
                    _restart();
                  case 'summary':
                    _showSummary();
                }
              },
              itemBuilder: (_) => [
                if (!isHafs) ...[
                  const PopupMenuItem(
                    value: 'bigger',
                    child: HifzMenuRow(
                        icon: Icons.zoom_in_rounded, label: 'تكبير الخط'),
                  ),
                  const PopupMenuItem(
                    value: 'smaller',
                    child: HifzMenuRow(
                        icon: Icons.zoom_out_rounded, label: 'تصغير الخط'),
                  ),
                ],
                CheckedPopupMenuItem(
                  value: 'autoplay',
                  checked: _autoPlay,
                  child: const Text('تشغيل التلاوة عند الكشف'),
                ),
                const PopupMenuItem(
                  value: 'all',
                  child: HifzMenuRow(
                      icon: Icons.visibility_rounded, label: 'كشف كل الآيات'),
                ),
                const PopupMenuItem(
                  value: 'summary',
                  child: HifzMenuRow(
                      icon: Icons.insights_rounded, label: 'النتيجة'),
                ),
                const PopupMenuItem(
                  value: 'restart',
                  child: HifzMenuRow(
                      icon: Icons.restart_alt_rounded, label: 'البدء من جديد'),
                ),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(24),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _total == 0 ? 0 : _revealed / _total,
                        minHeight: 6,
                        color: accent,
                        backgroundColor: accent.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_pages.isNotEmpty)
                    Text(
                      'صفحة ${_pages[_pageIndex.clamp(0, _pages.length - 1)]}',
                      style: theme.textTheme.bodySmall,
                    ),
                  if (rated > 0) ...[
                    const SizedBox(width: 10),
                    Text(
                      '✓ $correct / $rated',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: hifzGood,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        body: _total == 0
            ? const Center(child: Text('لا توجد آيات في هذا المقطع'))
            : Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pageCtrl,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _pageIndex = i),
                      itemBuilder: (_, i) => Container(
                        margin: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                        padding: isHafs
                            ? const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 12)
                            : EdgeInsets.zero,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.modernSurface
                              : const Color(0xFFFFFDF7),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: (isDark
                                    ? AppColors.modernAccent
                                    : AppColors.classicAccent)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: isHafs
                            ? Center(
                                child: HifzHafsPage(page: _pages[i], model: model),
                              )
                            : HifzQaloonPage(
                                page: _pages[i],
                                model: model,
                                fontFamily: font,
                                fontScale: _fontScale,
                              ),
                      ),
                    ),
                  ),
                  if (selected != null)
                    ValueListenableBuilder<String?>(
                      valueListenable: _audio.playingKey,
                      builder: (_, playing, __) => HifzSelectedAyahBar(
                        ayah: selected,
                        rating: _ratings[selected.key],
                        isPlaying: playing == selected.key,
                        onPlay: () => _play(selected),
                        onRate: (r) => _rate(selected, r),
                      ),
                    ),
                ],
              ),
        bottomNavigationBar: ValueListenableBuilder<String?>(
          valueListenable: _audio.playingKey,
          builder: (_, playing, __) => HifzControlBar(
            revealed: _revealed,
            total: _total,
            nextAyahNumber: _next?.ayah,
            isListening: _next != null && playing == _next!.key,
            onPlus: _done ? _showSummary : _reveal,
            plusIsSummary: _done,
            onMinus: _revealed == 0 ? null : _hide,
            onHint: _done ? null : _hint,
            onListen: _done ? null : () => _play(_next!),
          ),
        ),
      ),
    );
  }
}
