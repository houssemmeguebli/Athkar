import 'dart:math';
import '../../dhikr_library/data/models/dhikr_item.dart';

class NextDhikrPicker {
  final _random = Random();

  // Returns a random item from [items], avoiding [lastShownId] if possible.
  DhikrItem? pick(List<DhikrItem> items, {String? lastShownId}) {
    if (items.isEmpty) return null;
    if (items.length == 1) return items.first;

    final candidates =
        items.where((d) => d.id != lastShownId).toList();
    final pool = candidates.isEmpty ? items : candidates;
    return pool[_random.nextInt(pool.length)];
  }
}
