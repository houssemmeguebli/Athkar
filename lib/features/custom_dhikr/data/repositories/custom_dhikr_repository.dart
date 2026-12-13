import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/database/hive_setup.dart';
import '../../../../core/overlay/overlay_service.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';

class CustomDhikrRepository {
  Box<DhikrItem> get _box => Hive.box<DhikrItem>(HiveBoxes.dhikr);

  List<DhikrItem> getAll() =>
      _box.values.where((d) => d.isCustom).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Stream<BoxEvent> watch() => _box.watch();

  void add({
    required String arabic,
    required int repeat,
    required String category,
    String? source,
  }) {
    final id = const Uuid().v4();
    _box.put(
      id,
      DhikrItem(
        id: id,
        arabic: arabic,
        translation: '',
        transliteration: '',
        repeat: repeat,
        category: category,
        isCustom: true,
        createdAt: DateTime.now(),
        source: source,
      ),
    );
    OverlayService.syncAndSchedule();
  }

  void update(DhikrItem item) {
    assert(item.isCustom, 'Cannot mutate a bundled dhikr entry');
    _box.put(item.id, item);
    OverlayService.syncAndSchedule();
  }

  void delete(String id) {
    _box.delete(id);
    OverlayService.syncAndSchedule();
  }
}
