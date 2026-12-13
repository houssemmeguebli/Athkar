import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/tasbih_preset.dart';
import '../../data/repositories/tasbih_repository.dart';

final tasbihRepositoryProvider =
    Provider<TasbihRepository>((_) => TasbihRepository());

final tasbihProvider =
    AsyncNotifierProvider<TasbihNotifier, TasbihStateData>(TasbihNotifier.new);

class TasbihNotifier extends AsyncNotifier<TasbihStateData> {
  @override
  Future<TasbihStateData> build() => ref.read(tasbihRepositoryProvider).load();

  /// Increments [presetId] (defaults to currently selected preset).
  /// Returns `true` when this tap reaches the preset's target.
  Future<bool> increment([String? presetId]) async {
    final current = state.valueOrNull;
    if (current == null) return false;

    final targetId = presetId ?? current.selectedId;
    var reachedTarget = false;
    final dateKey = TasbihRepository.currentDateKey();
    final baseToday =
        current.todayDateKey == dateKey ? current.todayCount : 0;

    final updatedPresets = current.presets.map((p) {
      if (p.id != targetId) return p;
      int nextCount;
      int nextCycles = p.cycles;

      if (p.hasTarget && p.count >= p.target) {
        // Start a fresh round after completion
        nextCount = 1;
      } else {
        nextCount = p.count + 1;
        if (p.hasTarget && nextCount == p.target) {
          nextCycles += 1;
          reachedTarget = true;
        }
      }

      return p.copyWith(count: nextCount, cycles: nextCycles);
    }).toList();

    final next = TasbihStateData(
      presets: updatedPresets,
      selectedId: targetId,
      todayCount: baseToday + 1,
      todayDateKey: dateKey,
    );

    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
    return reachedTarget;
  }

  Future<void> selectPreset(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = TasbihStateData(
      presets: current.presets,
      selectedId: id,
      todayCount: current.todayCount,
      todayDateKey: current.todayDateKey,
    );
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }

  Future<void> setTarget(String id, int target) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets
        .map((p) => p.id == id ? p.copyWith(target: target, count: 0) : p)
        .toList();
    final next = TasbihStateData(
      presets: updated,
      selectedId: current.selectedId,
      todayCount: current.todayCount,
      todayDateKey: current.todayDateKey,
    );
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }

  Future<void> resetCount(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets
        .map((p) => p.id == id ? p.copyWith(count: 0) : p)
        .toList();
    final next = TasbihStateData(
      presets: updated,
      selectedId: current.selectedId,
      todayCount: current.todayCount,
      todayDateKey: current.todayDateKey,
    );
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }

  Future<void> addCustomPreset({
    required String phrase,
    required int target,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final preset = TasbihPreset(
      id: id,
      phrase: phrase.trim(),
      target: target,
      subtitle: 'تسبيح مخصص',
      isCustom: true,
    );
    final next = TasbihStateData(
      presets: [preset, ...current.presets],
      selectedId: id,
      todayCount: current.todayCount,
      todayDateKey: current.todayDateKey,
    );
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }

  Future<void> deleteCustomPreset(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated =
        current.presets.where((p) => !(p.isCustom && p.id == id)).toList();
    if (updated.isEmpty) return;
    final selectedId =
        current.selectedId == id ? updated.first.id : current.selectedId;
    final next = TasbihStateData(
      presets: updated,
      selectedId: selectedId,
      todayCount: current.todayCount,
      todayDateKey: current.todayDateKey,
    );
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }
}
