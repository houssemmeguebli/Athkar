import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/dhikr_item.dart';
import '../../data/repositories/dhikr_repository.dart';

final dhikrRepositoryProvider = Provider<DhikrRepository>((_) => DhikrRepository());

// All items in the box.
final allDhikrItemsProvider = Provider<List<DhikrItem>>((ref) {
  ref.watch(dhikrBoxChangeProvider);
  return ref.read(dhikrRepositoryProvider).getAll();
});

// All unique categories present in the box.
final categoriesProvider = Provider<List<String>>((ref) {
  ref.watch(dhikrBoxChangeProvider); // rebuild when box changes
  return ref.read(dhikrRepositoryProvider).getCategories();
});

// Items for a specific category.
final categoryItemsProvider = Provider.family<List<DhikrItem>, String>((ref, category) {
  ref.watch(dhikrBoxChangeProvider);
  return ref.read(dhikrRepositoryProvider).getByCategory(category);
});

// Emits whenever the Hive box changes so dependent providers rebuild.
final dhikrBoxChangeProvider = StreamProvider<void>((ref) {
  return ref.read(dhikrRepositoryProvider).watch().map((_) {});
});
