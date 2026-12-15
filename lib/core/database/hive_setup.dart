import 'package:hive_flutter/hive_flutter.dart';
import '../../features/dhikr_library/data/models/dhikr_item.dart';

class HiveBoxes {
  HiveBoxes._();
  static const dhikr = 'dhikr';
  static const appMeta = 'app_meta';
  static const settings = 'settings';
  static const hifz = 'hifz';
  static const hadithLearn = 'hadith_learn';
}

class HiveMetaKeys {
  HiveMetaKeys._();
  static const seededContentVersion = 'seededContentVersion';
}

Future<void> initHive() async {
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(DhikrItemAdapter());
  }
  await Future.wait([
    if (!Hive.isBoxOpen(HiveBoxes.dhikr)) Hive.openBox<DhikrItem>(HiveBoxes.dhikr),
    if (!Hive.isBoxOpen(HiveBoxes.appMeta)) Hive.openBox(HiveBoxes.appMeta),
    if (!Hive.isBoxOpen(HiveBoxes.settings)) Hive.openBox(HiveBoxes.settings),
    if (!Hive.isBoxOpen(HiveBoxes.hifz)) Hive.openBox(HiveBoxes.hifz),
    if (!Hive.isBoxOpen(HiveBoxes.hadithLearn))
      Hive.openBox(HiveBoxes.hadithLearn),
  ]);
}
