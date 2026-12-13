// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dhikr_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DhikrItemAdapter extends TypeAdapter<DhikrItem> {
  @override
  final int typeId = 0;

  @override
  DhikrItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DhikrItem(
      id: fields[0] as String,
      arabic: fields[1] as String,
      translation: fields[2] as String,
      transliteration: fields[3] as String,
      repeat: fields[4] as int,
      category: fields[5] as String,
      isCustom: fields[6] as bool,
      createdAt: fields[7] as DateTime,
      source: fields[8] as String?,
      audioUrl: fields[9] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, DhikrItem obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.arabic)
      ..writeByte(2)
      ..write(obj.translation)
      ..writeByte(3)
      ..write(obj.transliteration)
      ..writeByte(4)
      ..write(obj.repeat)
      ..writeByte(5)
      ..write(obj.category)
      ..writeByte(6)
      ..write(obj.isCustom)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.source)
      ..writeByte(9)
      ..write(obj.audioUrl);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DhikrItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
