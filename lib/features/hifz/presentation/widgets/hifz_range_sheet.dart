import 'package:flutter/material.dart';

import '../../../quran/data/quran_riwaya_service.dart';
import '../../data/hifz_text_source.dart';
import 'hifz_widgets.dart';

typedef HifzRangeChoice = ({int surah, int from, int to});

/// Bottom sheet to choose a surah and an ayah range to memorize.
Future<HifzRangeChoice?> showHifzRangeSheet(
  BuildContext context, {
  required QuranRiwaya riwaya,
  Map<int, int> memorizedPerSurah = const {},
}) {
  return showModalBottomSheet<HifzRangeChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: _HifzRangeSheet(
        riwaya: riwaya,
        memorizedPerSurah: memorizedPerSurah,
      ),
    ),
  );
}

class _HifzRangeSheet extends StatefulWidget {
  const _HifzRangeSheet({
    required this.riwaya,
    required this.memorizedPerSurah,
  });

  final QuranRiwaya riwaya;
  final Map<int, int> memorizedPerSurah;

  @override
  State<_HifzRangeSheet> createState() => _HifzRangeSheetState();
}

class _HifzRangeSheetState extends State<_HifzRangeSheet> {
  final _source = HifzTextSource.instance;
  String _query = '';
  int? _surah;
  int _from = 1;
  int _to = 1;

  int get _count => _surah == null ? 0 : _source.ayahCount(widget.riwaya, _surah!);

  void _pickSurah(int s) {
    final count = _source.ayahCount(widget.riwaya, s);
    // Start after the ayahs already memorized in this surah, five at a time.
    final done = widget.memorizedPerSurah[s] ?? 0;
    final from = (done + 1).clamp(1, count);
    setState(() {
      _surah = s;
      _from = from;
      _to = (from + 4).clamp(from, count);
    });
  }

  void _setFrom(int v) => setState(() {
        _from = v.clamp(1, _count);
        if (_to < _from) _to = _from;
      });

  void _setTo(int v) => setState(() {
        _to = v.clamp(1, _count);
        if (_from > _to) _from = _to;
      });

  void _samePage() {
    final start = _source.find(widget.riwaya, _surah!, _from);
    if (start == null) return;
    final pageAyahs = _source
        .surahAyahs(widget.riwaya, _surah!)
        .where((a) => a.page == start.page && a.ayah >= _from);
    if (pageAyahs.isEmpty) return;
    setState(() => _to = pageAyahs.last.ayah);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) =>
          _surah == null ? _buildSurahList(scroll) : _buildRange(scroll),
    );
  }

  Widget _handle() => Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 10, bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).dividerColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );

  Widget _buildSurahList(ScrollController scroll) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);
    final q = _query.trim();
    final surahs = [
      for (var s = 1; s <= 114; s++)
        if (q.isEmpty ||
            '$s' == q ||
            HifzTextSource.surahName(s).contains(q))
          s,
    ];
    return Column(
      children: [
        _handle(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('اختر السورة', style: theme.textTheme.titleLarge),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            textDirection: TextDirection.rtl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ابحث باسم السورة أو رقمها...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: hifzCardColor(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: scroll,
            itemCount: surahs.length,
            itemBuilder: (_, i) {
              final s = surahs[i];
              final count = _source.ayahCount(widget.riwaya, s);
              final done = widget.memorizedPerSurah[s] ?? 0;
              return ListTile(
                onTap: () => _pickSurah(s),
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: accent.withValues(alpha: 0.12),
                  child: Text(
                    '$s',
                    style: TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                title: Text('سورة ${HifzTextSource.surahName(s)}'),
                subtitle: Text(done > 0
                    ? 'حفظت $done من $count آية'
                    : '$count آية'),
                trailing: done > 0
                    ? SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          value: count == 0 ? 0 : done / count,
                          strokeWidth: 3,
                          color: hifzGood,
                          backgroundColor: hifzGood.withValues(alpha: 0.15),
                        ),
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRange(ScrollController scroll) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);
    final count = _count;
    final first = _source.find(widget.riwaya, _surah!, _from);

    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _handle(),
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _surah = null),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'السور',
            ),
            Expanded(
              child: Text(
                'سورة ${HifzTextSource.surahName(_surah!)}',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Stepper(
          label: 'من الآية',
          value: _from,
          onChanged: _setFrom,
          min: 1,
          max: count,
        ),
        const SizedBox(height: 8),
        _Stepper(
          label: 'إلى الآية',
          value: _to,
          onChanged: _setTo,
          min: 1,
          max: count,
        ),
        if (count > 1)
          RangeSlider(
            values: RangeValues(_from.toDouble(), _to.toDouble()),
            min: 1,
            max: count.toDouble(),
            divisions: count - 1,
            activeColor: accent,
            onChanged: (v) => setState(() {
              _from = v.start.round();
              _to = v.end.round();
            }),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              label: const Text('3 آيات'),
              onPressed: () => _setTo(_from + 2),
            ),
            ActionChip(
              label: const Text('5 آيات'),
              onPressed: () => _setTo(_from + 4),
            ),
            ActionChip(
              label: const Text('10 آيات'),
              onPressed: () => _setTo(_from + 9),
            ),
            ActionChip(
              label: const Text('حتى نهاية الصفحة'),
              onPressed: _samePage,
            ),
            ActionChip(
              label: const Text('السورة كاملة'),
              onPressed: () => setState(() {
                _from = 1;
                _to = count;
              }),
            ),
          ],
        ),
        if (first != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: hifzCardColor(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              first.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.8),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'ننصح بمقطع قصير (3 إلى 10 آيات) يوميًا، مع مراجعة ما حفظته قبله.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.of(context)
              .pop((surah: _surah!, from: _from, to: _to)),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            minimumSize: const Size.fromHeight(50),
          ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(
            'ابدأ الحفظ (${_to - _from + 1} آيات)',
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final accent = hifzAccent(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: hifzCardColor(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          IconButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
            color: accent,
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
            color: accent,
          ),
        ],
      ),
    );
  }
}
