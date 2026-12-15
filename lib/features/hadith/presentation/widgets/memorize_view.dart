import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import 'hadith_ui.dart';

/// "Test yourself" view for memorizing a short hadith: words are hidden
/// step by step, and a tap on a hidden word shows it.
class MemorizeView extends StatefulWidget {
  const MemorizeView({super.key, required this.text, this.fontSize = 21});

  final String text;
  final double fontSize;

  @override
  State<MemorizeView> createState() => _MemorizeViewState();
}

class _MemorizeViewState extends State<MemorizeView> {
  static const _levels = [
    'النص كاملاً',
    'إخفاء بعض الكلمات',
    'إخفاء نصف الكلمات',
    'الحرف الأول فقط',
    'إخفاء الكل',
  ];

  int _level = 1;
  final Set<int> _revealed = {};

  late List<String> _words = _split(widget.text);

  @override
  void didUpdateWidget(MemorizeView old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _words = _split(widget.text);
      _revealed.clear();
    }
  }

  static List<String> _split(String t) =>
      t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  bool _hidden(int i) {
    if (_revealed.contains(i)) return false;
    switch (_level) {
      case 0:
        return false;
      case 1:
        return i % 3 == 2;
      case 2:
        return i.isOdd;
      default:
        return true;
    }
  }

  /// First letter of a word, ignoring harakat.
  String _firstLetter(String w) {
    for (final r in w.runes) {
      final c = String.fromCharCode(r);
      if (RegExp(r'[ء-ي]').hasMatch(c)) return c;
    }
    return w.isEmpty ? '' : w.substring(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final p = HadithPalette.of(context);
    final style = TextStyle(
      fontFamily: AppTypography.arabicFont,
      color: p.text,
      fontSize: widget.fontSize,
      height: 1.9,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'أسهل',
              onPressed: _level > 0
                  ? () => setState(() {
                      _level--;
                      _revealed.clear();
                    })
                  : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    _levels[_level],
                    style: TextStyle(
                      color: p.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (_level + 1) / _levels.length,
                      minHeight: 5,
                      color: p.accent,
                      backgroundColor: p.accent.withValues(alpha: 0.15),
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'أصعب',
              onPressed: _level < _levels.length - 1
                  ? () => setState(() {
                      _level++;
                      _revealed.clear();
                    })
                  : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var i = 0; i < _words.length; i++)
                _hidden(i)
                    ? GestureDetector(
                        onTap: () => setState(() => _revealed.add(i)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border(
                              bottom: BorderSide(color: p.accent, width: 1.5),
                            ),
                          ),
                          child: Text(
                            _level == 3
                                ? '${_firstLetter(_words[i])}ـ  '
                                : ' ' * (_words[i].length ~/ 3 + 1),
                            style: style.copyWith(color: p.accent),
                          ),
                        ),
                      )
                    : Text(_words[i], style: style),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.touch_app_rounded, size: 16, color: p.subtle),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'اقرأ النص من ذاكرتك، واضغط على أي كلمة مخفية لإظهارها.',
                style: TextStyle(color: p.subtle, fontSize: 12.5),
              ),
            ),
            if (_revealed.isNotEmpty)
              TextButton(
                onPressed: () => setState(_revealed.clear),
                child: const Text('إخفاء مجدداً'),
              ),
          ],
        ),
      ],
    );
  }
}
