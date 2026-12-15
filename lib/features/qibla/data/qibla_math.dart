import 'package:adhan/adhan.dart';

import '../../salat/data/salat_service.dart';

/// Geometry helpers for the Qibla compass.
class QiblaMath {
  QiblaMath._();

  /// Centre of the Kaaba, Masjid al-Haram.
  static const kaabaLat = 21.422487;
  static const kaabaLng = 39.826206;

  /// Great-circle bearing to the Kaaba, in degrees clockwise from true north.
  static double bearing(double lat, double lng) =>
      normalize(Qibla(Coordinates(lat, lng)).direction);

  /// Great-circle distance to the Kaaba, in kilometres.
  static double distanceKm(double lat, double lng) =>
      SalatService.instance.distanceKm(lat, lng, kaabaLat, kaabaLng);

  /// Angle in [0, 360).
  static double normalize(double deg) => (deg % 360 + 360) % 360;

  /// Shortest signed turn from [from] to [to], in (-180, 180].
  /// Positive means turn clockwise (to the right).
  static double delta(double from, double to) {
    final d = normalize(to - from);
    return d > 180 ? d - 360 : d;
  }

  /// Eight-wind Arabic name of a bearing.
  static String directionName(double deg) {
    final d = normalize(deg);
    if (d >= 337.5 || d < 22.5) return 'الشمال';
    if (d < 67.5) return 'الشمال الشرقي';
    if (d < 112.5) return 'الشرق';
    if (d < 157.5) return 'الجنوب الشرقي';
    if (d < 202.5) return 'الجنوب';
    if (d < 247.5) return 'الجنوب الغربي';
    if (d < 292.5) return 'الغرب';
    return 'الشمال الغربي';
  }

  /// Whole number with thousands separators, Western digits: 2,345.
  static String groupDigits(num value) {
    final s = value.round().abs().toString();
    final b = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}
