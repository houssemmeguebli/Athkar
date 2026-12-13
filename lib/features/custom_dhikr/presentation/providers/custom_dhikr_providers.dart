import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../dhikr_library/data/models/dhikr_item.dart';
import '../../data/repositories/custom_dhikr_repository.dart';

final customDhikrRepositoryProvider =
    Provider<CustomDhikrRepository>((_) => CustomDhikrRepository());

final customDhikrListProvider = Provider<List<DhikrItem>>((ref) {
  ref.watch(_customBoxChangeProvider);
  return ref.read(customDhikrRepositoryProvider).getAll();
});

final _customBoxChangeProvider = StreamProvider<void>((ref) =>
    ref.read(customDhikrRepositoryProvider).watch().map((_) {}));
