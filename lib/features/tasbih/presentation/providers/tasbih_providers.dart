import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/tasbih_preset.dart';
import '../../data/repositories/tasbih_repository.dart';
import '../../data/tasbih_catalog.dart';

final tasbihRepositoryProvider = Provider<TasbihRepository>(
  (_) => TasbihRepository(),
);

final tasbihProvider = AsyncNotifierProvider<TasbihNotifier, TasbihStateData>(
  TasbihNotifier.new,
);

/// What a tap inside a guided set achieved.
enum SetTapResult { counted, stepDone, setDone }

class TasbihNotifier extends AsyncNotifier<TasbihStateData> {
  @override
  Future<TasbihStateData> build() => ref.read(tasbihRepositoryProvider).load();

  Future<void> _commit(TasbihStateData next) async {
    state = AsyncData(next);
    await ref.read(tasbihRepositoryProvider).save(next);
  }

  /// Adds [delta] to today's total, the history and the lifetime total.
  TasbihStateData _addToToday(TasbihStateData s, int delta) {
    final key = TasbihRepository.currentDateKey();
    final history = Map<String, int>.from(s.history);
    final today = ((history[key] ?? 0) + delta).clamp(0, 1 << 30);
    if (today == 0) {
      history.remove(key);
    } else {
      history[key] = today;
    }
    return s.copyWith(
      history: history,
      todayCount: today,
      todayDateKey: key,
      lifetimeTotal: (s.lifetimeTotal + delta).clamp(0, 1 << 40),
    );
  }

  /// Increments [presetId] (defaults to currently selected preset).
  /// Returns `true` when this tap reaches the preset's target.
  Future<bool> increment([String? presetId]) async {
    final current = state.valueOrNull;
    if (current == null) return false;

    final targetId = presetId ?? current.selectedId;
    var reachedTarget = false;

    final updatedPresets = current.presets.map((p) {
      if (p.id != targetId) return p;
      int nextCount;
      int nextCycles = p.cycles;

      if (p.hasTarget && p.count >= p.target) {
        // Start a fresh round after completion
        nextCount = 1;
      } else {
        nextCount = p.count + 1;
      }
      if (p.hasTarget && nextCount == p.target) {
        nextCycles += 1;
        reachedTarget = true;
      }

      return p.copyWith(
        count: nextCount,
        cycles: nextCycles,
        total: p.total + 1,
      );
    }).toList();

    await _commit(
      _addToToday(
        current.copyWith(presets: updatedPresets, selectedId: targetId),
        1,
      ),
    );
    return reachedTarget;
  }

  /// Takes back the last tap on [presetId] (defaults to the selected one).
  Future<void> undo([String? presetId]) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final targetId = presetId ?? current.selectedId;
    var changed = false;
    final updated = current.presets.map((p) {
      if (p.id != targetId || p.count == 0) return p;
      changed = true;
      final wasComplete = p.hasTarget && p.count == p.target;
      return p.copyWith(
        count: p.count - 1,
        cycles: wasComplete && p.cycles > 0 ? p.cycles - 1 : p.cycles,
        total: p.total > 0 ? p.total - 1 : 0,
      );
    }).toList();
    if (!changed) return;
    await _commit(_addToToday(current.copyWith(presets: updated), -1));
  }

  /// Counts a tap made outside this page (e.g. the home tasbih circle) in
  /// today's total and statistics.
  Future<void> recordExternalTap([int delta = 1]) async {
    final current = state.valueOrNull;
    if (current == null) return;
    await _commit(_addToToday(current, delta));
  }

  Future<void> selectPreset(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    await _commit(current.copyWith(selectedId: id, clearSession: true));
  }

  Future<void> setTarget(String id, int target) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets
        .map((p) => p.id == id ? p.copyWith(target: target, count: 0) : p)
        .toList();
    await _commit(current.copyWith(presets: updated));
  }

  Future<void> resetCount(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets
        .map((p) => p.id == id ? p.copyWith(count: 0) : p)
        .toList();
    await _commit(current.copyWith(presets: updated));
  }

  Future<void> setDailyGoal(int goal) async {
    final current = state.valueOrNull;
    if (current == null || goal <= 0) return;
    await _commit(current.copyWith(dailyGoal: goal));
  }

  Future<void> addCustomPreset({
    required String phrase,
    required int target,
    String? subtitle,
    String? source,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final note = subtitle?.trim();
    final preset = TasbihPreset(
      id: id,
      phrase: phrase.trim(),
      target: target,
      subtitle: (note == null || note.isEmpty) ? 'تسبيح مخصص' : note,
      source: source,
      isCustom: true,
    );
    await _commit(
      current.copyWith(
        presets: [preset, ...current.presets],
        selectedId: id,
        clearSession: true,
      ),
    );
  }

  Future<void> addSuggested(SuggestedDhikr dhikr) => addCustomPreset(
    phrase: dhikr.phrase,
    target: dhikr.target,
    subtitle: dhikr.virtue,
    source: dhikr.source,
  );

  Future<void> updateCustomPreset(
    String id, {
    required String phrase,
    required int target,
    String? subtitle,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets.map((p) {
      if (p.id != id) return p;
      final note = subtitle?.trim();
      return TasbihPreset(
        id: p.id,
        phrase: phrase.trim(),
        target: target,
        count: target != p.target ? 0 : p.count,
        cycles: p.cycles,
        total: p.total,
        subtitle: (note == null || note.isEmpty) ? 'تسبيح مخصص' : note,
        source: p.source,
        isCustom: p.isCustom,
      );
    }).toList();
    await _commit(current.copyWith(presets: updated));
  }

  Future<void> deleteCustomPreset(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.presets
        .where((p) => !(p.isCustom && p.id == id))
        .toList();
    if (updated.isEmpty) return;
    final selectedId = current.selectedId == id
        ? updated.first.id
        : current.selectedId;
    await _commit(current.copyWith(presets: updated, selectedId: selectedId));
  }

  // ── Guided sets ─────────────────────────────────────────────────────

  Future<void> startSet(String setId) async {
    final current = state.valueOrNull;
    if (current == null || TasbihCatalog.setById(setId) == null) return;
    await _commit(current.copyWith(session: TasbihSession(setId: setId)));
  }

  Future<void> stopSet() async {
    final current = state.valueOrNull;
    if (current == null) return;
    await _commit(current.copyWith(clearSession: true));
  }

  Future<SetTapResult?> setTap() async {
    final current = state.valueOrNull;
    final session = current?.session;
    final set = TasbihCatalog.setById(session?.setId);
    if (current == null || session == null || set == null) return null;

    if (session.completed) {
      // Tapping a finished set starts it again.
      await _commit(
        _addToToday(
          current.copyWith(session: TasbihSession(setId: set.id, stepCount: 1)),
          1,
        ),
      );
      return SetTapResult.counted;
    }

    final step = set.steps[session.stepIndex];
    final count = session.stepCount + 1;
    TasbihSession next;
    SetTapResult result;
    if (count < step.target) {
      next = session.copyWith(stepCount: count);
      result = SetTapResult.counted;
    } else if (session.stepIndex + 1 < set.steps.length) {
      next = session.copyWith(stepIndex: session.stepIndex + 1, stepCount: 0);
      result = SetTapResult.stepDone;
    } else {
      next = session.copyWith(stepCount: count, completed: true);
      result = SetTapResult.setDone;
    }
    await _commit(_addToToday(current.copyWith(session: next), 1));
    return result;
  }

  Future<void> setUndo() async {
    final current = state.valueOrNull;
    final session = current?.session;
    final set = TasbihCatalog.setById(session?.setId);
    if (current == null || session == null || set == null) return;

    TasbihSession next;
    if (session.completed) {
      next = session.copyWith(
        completed: false,
        stepCount: set.steps.last.target - 1,
      );
    } else if (session.stepCount > 0) {
      next = session.copyWith(stepCount: session.stepCount - 1);
    } else if (session.stepIndex > 0) {
      final prev = set.steps[session.stepIndex - 1];
      next = session.copyWith(
        stepIndex: session.stepIndex - 1,
        stepCount: prev.target - 1,
      );
    } else {
      return;
    }
    await _commit(_addToToday(current.copyWith(session: next), -1));
  }
}
