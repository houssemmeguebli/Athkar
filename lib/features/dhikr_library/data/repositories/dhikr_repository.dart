import 'package:hive/hive.dart';
import '../models/dhikr_item.dart';
import '../../../../core/database/hive_setup.dart';
import '../../../../core/overlay/overlay_service.dart';

class DhikrRepository {
  Box<DhikrItem> get _box => Hive.box<DhikrItem>(HiveBoxes.dhikr);

  List<DhikrItem> getAll() => _box.values.toList();

  List<DhikrItem> getByCategory(String category) =>
      _box.values.where((d) => d.category == category).toList();

  List<String> getCategories() =>
      _box.values.map((d) => d.category).toSet().toList();

  DhikrItem? getById(String id) => _box.get(id);

  void delete(String id) {
    _box.delete(id);
    OverlayService.syncAndSchedule();
  }

  Stream<BoxEvent> watch() => _box.watch();
}
