/// Lightweight Hijri (Islamic civil) date conversion using the tabular
/// "Kuwaiti" algorithm. It can differ from the official moon-sighting
/// calendar by ±1 day, which is acceptable for a display-only date.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month; // 1..12
  final int day;

  static const monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const weekdayNames = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  String get monthName => monthNames[(month - 1).clamp(0, 11)];

  /// e.g. "24 جمادى الآخرة 1448 هـ"
  String get formatted => '$day $monthName $year هـ';

  static String weekdayOf(DateTime date) => weekdayNames[date.weekday - 1];

  /// Day offset applied before conversion. The tabular calendar usually runs
  /// one day ahead of Umm al-Qura, so -1 keeps it aligned in practice.
  static const dayAdjustment = -1;

  factory HijriDate.fromGregorian(DateTime input) {
    final date = DateTime(input.year, input.month, input.day + dayAdjustment);
    final day = date.day;
    var m = date.month;
    var y = date.year;
    if (m < 3) {
      y -= 1;
      m += 12;
    }

    final a = (y / 100).floor();
    var b = 2 - a + (a / 4).floor();
    if (y < 1583) b = 0;
    if (y == 1582) {
      if (m > 10) b = -10;
      if (m == 10) {
        b = 0;
        if (day > 4) b = -10;
      }
    }

    final jd =
        (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524;

    const iyear = 10631.0 / 30.0;
    const epochAstro = 1948084;
    const shift1 = 8.01 / 60.0;

    var z = jd - epochAstro;
    final cyc = (z / 10631.0).floor();
    z = z - 10631 * cyc;
    final j = ((z - shift1) / iyear).floor();
    final iy = 30 * cyc + j;
    z = z - (j * iyear + shift1).floor();
    var im = ((z + 28.5001) / 29.5).floor();
    if (im == 13) im = 12;
    final id = z - (29.5001 * im - 29).floor();

    return HijriDate(iy, im, id);
  }
}
