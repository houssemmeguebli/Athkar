import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/quran_riwaya_service.dart';
import '../../data/hifz_repository.dart';
import '../../data/hifz_text_source.dart';
import '../widgets/hifz_range_sheet.dart';
import '../widgets/hifz_widgets.dart';
import 'hifz_session_screen.dart';

/// Entry page of the memorization (حفظ) and review (مراجعة) mode: progress,
/// today's review queue, new passages and recent passages.
class HifzHomeScreen extends ConsumerStatefulWidget {
  const HifzHomeScreen({super.key});

  @override
  ConsumerState<HifzHomeScreen> createState() => _HifzHomeScreenState();
}

class _HifzHomeScreenState extends ConsumerState<HifzHomeScreen> {
  final _repo = HifzRepository.instance;
  final _source = HifzTextSource.instance;

  late QuranRiwaya _riwaya = ref.read(quranRiwayaProvider);
  bool _loading = false;
  double _progress = 0;
  String? _error;

  static const _reviewLimit = 60;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_source.isReady(_riwaya)) {
      setState(() => _error = null);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _progress = 0;
    });
    try {
      await _source.ensureReady(
        _riwaya,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } catch (e) {
      _error = _riwaya == QuranRiwaya.qaloon
          ? 'تعذر تحميل مصحف قالون. تحقق من الاتصال بالإنترنت ثم أعد المحاولة.'
          : 'تعذر تحميل نص المصحف.';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _switchRiwaya(QuranRiwaya r) {
    if (r == _riwaya) return;
    setState(() => _riwaya = r);
    _load();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  Future<void> _startNew() async {
    final choice = await showHifzRangeSheet(
      context,
      riwaya: _riwaya,
      memorizedPerSurah: _repo.memorizedPerSurah(_riwaya),
    );
    if (choice == null || !mounted) return;
    final range = await _repo.saveRange(HifzRange(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      riwaya: _riwaya,
      surah: choice.surah,
      from: choice.from,
      to: choice.to,
    ));
    if (!mounted) return;
    await _openRange(range);
  }

  Future<void> _openRange(HifzRange range) async {
    final ayahs = _source.range(range.riwaya, range.surah, range.from, range.to);
    final updated = await _repo.saveRange(range);
    if (!mounted) return;
    await _open(HifzSessionScreen(
      riwaya: range.riwaya,
      ayahs: ayahs,
      kind: HifzSessionKind.memorize,
      range: updated,
      title:
          'سورة ${HifzTextSource.surahName(range.surah)} (${range.from}–${range.to})',
    ));
  }

  List<HifzAyah> _resolve(Iterable<({int surah, int ayah})> refs) => [
        for (final r in refs)
          if (_source.find(_riwaya, r.surah, r.ayah) case final a?) a,
      ];

  Future<void> _startReview() async {
    final due = _repo.dueCards(_riwaya, limit: _reviewLimit);
    final ayahs = _resolve(due.map((c) => (surah: c.surah, ayah: c.ayah)));
    if (ayahs.isEmpty) return;
    await _open(HifzSessionScreen(
      riwaya: _riwaya,
      ayahs: ayahs,
      kind: HifzSessionKind.review,
      title: 'مراجعة اليوم',
    ));
  }

  Future<void> _startWeak() async {
    final weak = _repo.weakCards(_riwaya);
    final ayahs = _resolve(weak.map((c) => (surah: c.surah, ayah: c.ayah)));
    if (ayahs.isEmpty) return;
    await _open(HifzSessionScreen(
      riwaya: _riwaya,
      ayahs: ayahs,
      kind: HifzSessionKind.review,
      title: 'الآيات الضعيفة',
    ));
  }

  Future<void> _deleteRange(HifzRange r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف المقطع من القائمة؟'),
          content: const Text(
            'سيبقى تقدمك في الآيات محفوظًا في جدول المراجعة.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _repo.deleteRange(r.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          title: const Text('الحفظ والمراجعة'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: SegmentedButton<QuranRiwaya>(
                segments: [
                  for (final r in QuranRiwaya.values)
                    ButtonSegment(value: r, label: Text(r.arabicTitle)),
                ],
                selected: {_riwaya},
                showSelectedIcon: false,
                onSelectionChanged: (s) => _switchRiwaya(s.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: accent,
                  selectedForegroundColor: theme.brightness == Brightness.dark
                      ? AppColors.modernOnPrimary
                      : Colors.white,
                ),
              ),
            ),
          ),
        ),
        body: _loading
            ? _Loading(progress: _progress, riwaya: _riwaya)
            : _error != null
                ? _ErrorView(message: _error!, onRetry: _load)
                : _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final stats = _repo.stats(_riwaya);
    final ranges = _repo.ranges().where((r) => r.riwaya == _riwaya).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _StatsCard(stats: stats),
        const SizedBox(height: 14),
        _ActionCard(
          icon: Icons.event_repeat_rounded,
          title: 'مراجعة اليوم',
          subtitle: stats.due == 0
              ? 'لا توجد آيات مستحقة للمراجعة اليوم'
              : '${stats.due} آية حان وقت مراجعتها'
                  '${stats.due > _reviewLimit ? ' (نبدأ بأقدم $_reviewLimit)' : ''}',
          badge: stats.due,
          color: const Color(0xFF0D9488),
          onTap: stats.due == 0 ? null : _startReview,
        ),
        const SizedBox(height: 10),
        _ActionCard(
          icon: Icons.add_circle_outline_rounded,
          title: 'حفظ مقطع جديد',
          subtitle: 'اختر سورة وآيات، واكشفها آية آية',
          color: hifzAccent(context),
          onTap: _startNew,
        ),
        if (stats.weak > 0) ...[
          const SizedBox(height: 10),
          _ActionCard(
            icon: Icons.healing_rounded,
            title: 'تثبيت الآيات الضعيفة',
            subtitle: '${stats.weak} آية أخطأت فيها مؤخرًا',
            badge: stats.weak,
            color: hifzWrong,
            onTap: _startWeak,
          ),
        ],
        if (ranges.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text('مقاطعك', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final r in ranges)
            _RangeTile(
              range: r,
              memorized: [
                for (var a = r.from; a <= r.to; a++)
                  if (_repo.card(r.riwaya, r.surah, a)?.isMemorized ?? false)
                    a,
              ].length,
              onTap: () => _openRange(r),
              onDelete: () => _deleteRange(r),
            ),
        ],
        const SizedBox(height: 18),
        const _TipsCard(),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.progress, required this.riwaya});
  final double progress;
  final QuranRiwaya riwaya;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                value: progress > 0 ? progress : null,
                color: hifzAccent(context),
              ),
              const SizedBox(height: 16),
              Text('جاري تحميل مصحف ${riwaya.arabicTitle}...'),
            ],
          ),
        ),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 40),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});
  final HifzStats stats;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.modernOnSurface : Colors.white;
    final gold = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isDark
              ? const [Color(0xFF1C1D21), AppColors.modernSurface]
              : const [AppColors.classicPrimary, AppColors.classicBackground],
        ),
        border: isDark ? Border.all(color: AppColors.modernCardBorder) : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded, color: gold),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stats.streakDays > 0
                      ? '${stats.streakDays} يوم متتالٍ من المراجعة'
                      : 'ابدأ سلسلة أيامك اليوم',
                  style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                ),
              ),
              if (stats.reviewedToday > 0)
                Text(
                  'اليوم: ${stats.reviewedToday}',
                  style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(value: stats.memorized, label: 'آية محفوظة', color: fg),
              _Stat(value: stats.mastered, label: 'آية متقنة', color: gold),
              _Stat(value: stats.due, label: 'للمراجعة', color: fg),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(color: color.withValues(alpha: 0.85), fontSize: 12),
            ),
          ],
        ),
      );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: hifzCardColor(context),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color:
                              theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  )
                else
                  Icon(Icons.chevron_left_rounded, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeTile extends StatelessWidget {
  const _RangeTile({
    required this.range,
    required this.memorized,
    required this.onTap,
    required this.onDelete,
  });

  final HifzRange range;
  final int memorized;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = hifzAccent(context);
    final progress = range.length == 0 ? 0.0 : memorized / range.length;
    final resumeAt = range.position > 0 ? range.from + range.position : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: hifzCardColor(context),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          onLongPress: onDelete,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 3.5,
                        color: hifzGood,
                        backgroundColor: accent.withValues(alpha: 0.12),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'سورة ${HifzTextSource.surahName(range.surah)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'الآيات ${range.from}–${range.to}'
                        '${resumeAt != null ? ' • تابع من الآية $resumeAt' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'حذف من القائمة',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  static const _tips = [
    'استمع للآية 3 إلى 5 مرات قبل أن تحاول حفظها، وردّدها مع القارئ.',
    'احفظ آية آية، ثم اربط آخر كل آية بأول التي بعدها قبل الانتقال.',
    'اقرأ الآية من حفظك قبل الضغط على +، ثم قيّم نفسك بصدق.',
    'ابدأ يومك بالمراجعة قبل الحفظ الجديد؛ فالمراجعة تثبّت ما حفظت.',
    'التزم بالمصحف نفسه وبالرواية نفسها حتى تثبت صورة الصفحة في ذهنك.',
    'اقرأ ما حفظته في صلاتك، فهو من أنفع طرق التثبيت.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: hifzCardColor(context),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ExpansionTile(
          leading: const Icon(Icons.tips_and_updates_outlined,
              color: AppColors.classicAccent),
          title: const Text('نصائح للحفظ والمراجعة'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            for (final t in _tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(t, style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
