/// Spaced-repetition scheduling for memorized ayahs.
///
/// A small adaptation of SM-2 (the algorithm behind Anki/SuperMemo) to the
/// three self-ratings the memorization screen offers. Each ayah keeps an
/// interval in days and an ease factor: recited well, the interval grows by
/// the ease; recited with hesitation, it grows slowly and the ease drops;
/// forgotten, it goes back to today's review.
library;

enum HifzRating {
  /// Forgot it or made a mistake.
  wrong(0),

  /// Recited it, but with hesitation or a small slip.
  hard(1),

  /// Recited it correctly and fluently.
  good(2);

  const HifzRating(this.value);
  final int value;

  static HifzRating? fromValue(int? v) {
    for (final r in values) {
      if (r.value == v) return r;
    }
    return null;
  }
}

class HifzCardState {
  const HifzCardState({
    this.ease = 2.5,
    this.intervalDays = 0,
    this.reps = 0,
    this.lapses = 0,
    this.dueMs = 0,
    this.lastRating,
    this.lastReviewedMs = 0,
    this.correct = 0,
    this.wrong = 0,
  });

  final double ease;
  final int intervalDays;

  /// Successful reviews in a row (reset by a wrong answer).
  final int reps;
  final int lapses;
  final int dueMs;
  final HifzRating? lastRating;
  final int lastReviewedMs;
  final int correct;
  final int wrong;

  static const int masteredIntervalDays = 21;

  bool get isNew => lastReviewedMs == 0;
  bool get isMemorized => !isNew && lastRating != HifzRating.wrong;
  bool get isMastered => isMemorized && intervalDays >= masteredIntervalDays;
  bool get isWeak => !isNew && (lastRating == HifzRating.wrong || lapses >= 2);

  bool isDue(DateTime now) {
    if (isNew) return false;
    return dueMs <= endOfDay(now).millisecondsSinceEpoch;
  }

  Map<String, dynamic> toMap() => {
        'e': ease,
        'i': intervalDays,
        'r': reps,
        'l': lapses,
        'd': dueMs,
        if (lastRating != null) 'lr': lastRating!.value,
        't': lastReviewedMs,
        'c': correct,
        'w': wrong,
      };

  factory HifzCardState.fromMap(Map<dynamic, dynamic> m) {
    int i(String k) => (m[k] as num?)?.toInt() ?? 0;
    return HifzCardState(
      ease: (m['e'] as num?)?.toDouble() ?? 2.5,
      intervalDays: i('i'),
      reps: i('r'),
      lapses: i('l'),
      dueMs: i('d'),
      lastRating: HifzRating.fromValue((m['lr'] as num?)?.toInt()),
      lastReviewedMs: i('t'),
      correct: i('c'),
      wrong: i('w'),
    );
  }
}

DateTime startOfDay(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime endOfDay(DateTime t) =>
    DateTime(t.year, t.month, t.day, 23, 59, 59, 999);

const double _minEase = 1.3;

/// Returns the card state after rating it [rating] at [now].
HifzCardState scheduleReview(
  HifzCardState card,
  HifzRating rating,
  DateTime now,
) {
  var ease = card.ease;
  var reps = card.reps;
  var lapses = card.lapses;
  int interval;

  switch (rating) {
    case HifzRating.wrong:
      reps = 0;
      lapses += 1;
      interval = 0;
      ease = (ease - 0.2).clamp(_minEase, 3.0);
    case HifzRating.hard:
      reps += 1;
      ease = (ease - 0.15).clamp(_minEase, 3.0);
      interval = reps == 1
          ? 1
          : [card.intervalDays + 1, (card.intervalDays * 1.2).round()]
              .reduce((a, b) => a > b ? a : b);
    case HifzRating.good:
      reps += 1;
      interval = switch (reps) {
        1 => 1,
        2 => 3,
        _ => (card.intervalDays * ease).round().clamp(card.intervalDays + 1, 365),
      };
  }
  interval = interval.clamp(0, 365);

  // A wrong answer is due again today; otherwise at the start of the day
  // [interval] days from now, so reviews line up by calendar day.
  final due = interval == 0
      ? now
      : startOfDay(now).add(Duration(days: interval));

  return HifzCardState(
    ease: ease,
    intervalDays: interval,
    reps: reps,
    lapses: lapses,
    dueMs: due.millisecondsSinceEpoch,
    lastRating: rating,
    lastReviewedMs: now.millisecondsSinceEpoch,
    correct: card.correct + (rating == HifzRating.wrong ? 0 : 1),
    wrong: card.wrong + (rating == HifzRating.wrong ? 1 : 0),
  );
}
