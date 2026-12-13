import 'package:hive/hive.dart';

part 'dhikr_item.g.dart';

@HiveType(typeId: 0)
class DhikrItem extends HiveObject {
  DhikrItem({
    required this.id,
    required this.arabic,
    required this.translation,
    required this.transliteration,
    required this.repeat,
    required this.category,
    required this.isCustom,
    required this.createdAt,
    this.source,
    this.audioUrl,
  });

  @HiveField(0)
  String id;

  @HiveField(1)
  String arabic;

  @HiveField(2)
  String translation;

  @HiveField(3)
  String transliteration;

  @HiveField(4)
  int repeat;

  @HiveField(5)
  String category;

  @HiveField(6)
  bool isCustom;

  @HiveField(7)
  DateTime createdAt;

  @HiveField(8)
  String? source;

  @HiveField(9)
  String? audioUrl;
}
