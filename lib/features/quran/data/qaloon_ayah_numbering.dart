/// Converts between the Hafs (Kufi) ayah numbering used by the Qaloon text
/// edition loaded in the app and the Qaloon (Madani al-Awwal) numbering used
/// by MP3Quran's Qaloon `ayat_timing` data.
///
/// The two traditions split the same text into ayahs differently: for example
/// Hafs counts `الم` as 2:1 on its own while Qaloon joins it with Hafs 2:2, and
/// Hafs counts the basmala of Al-Fatiha as 1:1 while Qaloon does not. Looking a
/// Hafs-numbered ayah up directly in Qaloon timings therefore lands on the
/// following ayah from the first such difference onwards.
///
/// Data: the Qalun ayah boundary differences from the `quran-meta` package
/// (MIT), built by aligning the KFGQPC Qaloon text with Hafs. It yields 6214
/// Qaloon ayahs (285 in Al-Baqarah), matching MP3Quran's timing files.
library;

/// A position inside a surah in Hafs coordinates: the Hafs ayah and the word
/// offset inside it where a Qaloon ayah starts.
typedef _Pos = ({int ayah, int word});

class QaloonAyahNumbering {
  QaloonAyahNumbering._();

  static const int totalHafsAyahs = 6236;
  static const int totalQaloonAyahs = 6214;

  /// Hafs ayah count of each surah (index 0 = surah 1).
  static const List<int> hafsAyahCounts = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37,
    35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13,
    14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40,
    31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20,
    15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5,
    4, 7, 3, 6, 3, 5, 4, 5, 6,
  ];

  /// Per surah: Hafs ayah starts that are not Qaloon ayah starts, and extra
  /// Qaloon ayah starts that fall inside a Hafs ayah (at word offset `word`).
  static const Map<int, ({List<int> removed, List<_Pos> added})> _diffs = {
    1: (
      removed: [1],
      added: [(ayah: 7, word: 4)],
    ),
    2: (
      removed: [2, 201],
      added: [(ayah: 255, word: 7)],
    ),
    3: (
      removed: [2, 49],
      added: [(ayah: 4, word: 6), (ayah: 92, word: 7)],
    ),
    4: (
      removed: [45],
      added: [],
    ),
    5: (
      removed: [],
      added: [(ayah: 1, word: 5), (ayah: 15, word: 16)],
    ),
    6: (
      removed: [67],
      added: [(ayah: 1, word: 9), (ayah: 73, word: 10), (ayah: 161, word: 7)],
    ),
    7: (
      removed: [2, 30],
      added: [(ayah: 38, word: 34), (ayah: 137, word: 18)],
    ),
    8: (
      removed: [],
      added: [(ayah: 42, word: 21)],
    ),
    9: (
      removed: [],
      added: [(ayah: 70, word: 10)],
    ),
    11: (
      removed: [55, 83, 119, 122],
      added: [(ayah: 82, word: 11), (ayah: 86, word: 7)],
    ),
    13: (
      removed: [24],
      added: [(ayah: 5, word: 11), (ayah: 16, word: 28)],
    ),
    14: (
      removed: [20],
      added: [(ayah: 1, word: 10), (ayah: 5, word: 11), (ayah: 9, word: 10)],
    ),
    17: (
      removed: [108],
      added: [],
    ),
    18: (
      removed: [24, 36, 86, 90, 93, 104],
      added: [(ayah: 22, word: 22)],
    ),
    19: (
      removed: [2],
      added: [(ayah: 41, word: 4), (ayah: 75, word: 9)],
    ),
    20: (
      removed: [2, 42, 79, 88, 93, 107],
      added: [(ayah: 39, word: 19), (ayah: 86, word: 13), (ayah: 89, word: 6), (ayah: 123, word: 11), (ayah: 131, word: 12)],
    ),
    21: (
      removed: [67],
      added: [],
    ),
    22: (
      removed: [20, 21],
      added: [],
    ),
    23: (
      removed: [],
      added: [(ayah: 45, word: 5)],
    ),
    24: (
      removed: [37, 44],
      added: [],
    ),
    26: (
      removed: [2, 211],
      added: [(ayah: 49, word: 14)],
    ),
    27: (
      removed: [],
      added: [(ayah: 33, word: 7), (ayah: 44, word: 17)],
    ),
    28: (
      removed: [2],
      added: [(ayah: 23, word: 10)],
    ),
    29: (
      removed: [2],
      added: [(ayah: 29, word: 5)],
    ),
    30: (
      removed: [2, 3],
      added: [(ayah: 4, word: 3)],
    ),
    31: (
      removed: [2],
      added: [],
    ),
    32: (
      removed: [2],
      added: [(ayah: 10, word: 9)],
    ),
    35: (
      removed: [],
      added: [(ayah: 43, word: 21)],
    ),
    36: (
      removed: [2],
      added: [],
    ),
    38: (
      removed: [2, 85],
      added: [],
    ),
    39: (
      removed: [12, 15, 37, 40],
      added: [(ayah: 3, word: 25)],
    ),
    40: (
      removed: [2, 54, 74],
      added: [(ayah: 18, word: 8), (ayah: 58, word: 4)],
    ),
    41: (
      removed: [2],
      added: [],
    ),
    42: (
      removed: [2, 3, 33],
      added: [],
    ),
    43: (
      removed: [2],
      added: [(ayah: 52, word: 8)],
    ),
    44: (
      removed: [2, 35, 44],
      added: [],
    ),
    45: (
      removed: [2],
      added: [],
    ),
    46: (
      removed: [2],
      added: [],
    ),
    47: (
      removed: [],
      added: [(ayah: 4, word: 20)],
    ),
    52: (
      removed: [2, 14],
      added: [],
    ),
    53: (
      removed: [29],
      added: [],
    ),
    55: (
      removed: [2, 4],
      added: [(ayah: 35, word: 5)],
    ),
    56: (
      removed: [23, 50],
      added: [(ayah: 8, word: 2), (ayah: 9, word: 2), (ayah: 18, word: 2), (ayah: 41, word: 2), (ayah: 50, word: 1)],
    ),
    57: (
      removed: [14],
      added: [],
    ),
    58: (
      removed: [21],
      added: [],
    ),
    67: (
      removed: [],
      added: [(ayah: 9, word: 5)],
    ),
    69: (
      removed: [2],
      added: [(ayah: 25, word: 5)],
    ),
    71: (
      removed: [],
      added: [(ayah: 23, word: 9), (ayah: 25, word: 5)],
    ),
    73: (
      removed: [2, 18],
      added: [],
    ),
    74: (
      removed: [41],
      added: [],
    ),
    75: (
      removed: [17],
      added: [],
    ),
    79: (
      removed: [38],
      added: [],
    ),
    89: (
      removed: [30],
      added: [(ayah: 15, word: 8), (ayah: 16, word: 7), (ayah: 23, word: 3)],
    ),
    96: (
      removed: [],
      added: [(ayah: 15, word: 4)],
    ),
    99: (
      removed: [],
      added: [(ayah: 6, word: 4)],
    ),
    101: (
      removed: [2],
      added: [],
    ),
    103: (
      removed: [2],
      added: [(ayah: 3, word: 7)],
    ),
    106: (
      removed: [],
      added: [(ayah: 4, word: 4)],
    ),
    107: (
      removed: [7],
      added: [],
    ),
  };

  static final Map<int, List<_Pos>> _cache = {};

  static int _compare(_Pos a, _Pos b) =>
      a.ayah != b.ayah ? a.ayah - b.ayah : a.word - b.word;

  /// Start positions of every Qaloon ayah of [surah], in Hafs coordinates.
  static List<_Pos> _qaloonStarts(int surah) {
    return _cache.putIfAbsent(surah, () {
      final count = hafsAyahCounts[surah - 1];
      final diff = _diffs[surah];
      final starts = <_Pos>[
        for (var a = 1; a <= count; a++)
          if (diff == null || !diff.removed.contains(a)) (ayah: a, word: 0),
        ...?diff?.added,
      ]..sort(_compare);
      return starts;
    });
  }

  /// Number of Qaloon ayah starts at or before [pos] (strictly before when
  /// [strict] is true).
  static int _countUpTo(List<_Pos> list, _Pos pos, {bool strict = false}) {
    var lo = 0;
    var hi = list.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final cmp = _compare(list[mid], pos);
      if (cmp < 0 || (!strict && cmp == 0)) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// Number of Qaloon ayahs in [surah].
  static int qaloonAyahCount(int surah) => _qaloonStarts(surah).length;

  /// The Qaloon ayahs that hold the text of Hafs ayah [surah]:[hafsAyah], as
  /// an inclusive range. `first` is 0 when the Hafs ayah comes before Qaloon
  /// ayah 1 (the basmala of Al-Fatiha, which Qaloon does not count).
  static ({int first, int last}) hafsToQaloon(int surah, int hafsAyah) {
    final starts = _qaloonStarts(surah);
    final count = hafsAyahCounts[surah - 1];
    final first = _countUpTo(starts, (ayah: hafsAyah, word: 0));
    final last = hafsAyah < count
        ? _countUpTo(starts, (ayah: hafsAyah + 1, word: 0), strict: true)
        : starts.length;
    return (first: first, last: last < first ? first : last);
  }

  /// The Hafs ayah in which Qaloon ayah [surah]:[qaloonAyah] starts.
  static int qaloonToHafs(int surah, int qaloonAyah) {
    final starts = _qaloonStarts(surah);
    final i = (qaloonAyah - 1).clamp(0, starts.length - 1);
    return starts[i].ayah;
  }
}
