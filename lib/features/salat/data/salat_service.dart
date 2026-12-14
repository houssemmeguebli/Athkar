import 'dart:convert';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum SalatMethodOption {
  muslimWorldLeague('muslim_world_league', 'رابطة العالم الإسلامي'),
  ummAlQura('umm_al_qura', 'أم القرى (مكة المكرمة)'),
  egyptian('egyptian', 'الهيئة المصرية العامة للمساحة'),
  dubai('dubai', 'دبي / الإمارات'),
  qatar('qatar', 'قطر'),
  kuwait('kuwait', 'الكويت'),
  turkey('turkey', 'تركيا (الشؤون الدينية)'),
  karachi('karachi', 'جامعة العلوم الإسلامية بكراتشي'),
  northAmerica('north_america', 'أمريكا الشمالية (ISNA)'),
  singapore('singapore', 'سنغافورة / ماليزيا');

  const SalatMethodOption(this.id, this.arabicTitle);
  final String id;
  final String arabicTitle;

  CalculationParameters toParameters(Madhab madhab) {
    final params = switch (this) {
      SalatMethodOption.muslimWorldLeague =>
        CalculationMethod.muslim_world_league.getParameters(),
      SalatMethodOption.ummAlQura =>
        CalculationMethod.umm_al_qura.getParameters(),
      SalatMethodOption.egyptian => CalculationMethod.egyptian.getParameters(),
      SalatMethodOption.dubai => CalculationMethod.dubai.getParameters(),
      SalatMethodOption.qatar => CalculationMethod.qatar.getParameters(),
      SalatMethodOption.kuwait => CalculationMethod.kuwait.getParameters(),
      SalatMethodOption.turkey => CalculationMethod.turkey.getParameters(),
      SalatMethodOption.karachi => CalculationMethod.karachi.getParameters(),
      SalatMethodOption.northAmerica =>
        CalculationMethod.north_america.getParameters(),
      SalatMethodOption.singapore =>
        CalculationMethod.singapore.getParameters(),
    };
    params.madhab = madhab;
    return params;
  }

  static SalatMethodOption fromId(String? id) {
    return SalatMethodOption.values.firstWhere(
      (e) => e.id == id,
      orElse: () => SalatMethodOption.muslimWorldLeague,
    );
  }
}

class SalatLocation {
  const SalatLocation({
    required this.nameAr,
    required this.countryAr,
    required this.lat,
    required this.lng,
    required this.timezone,
    this.isGps = false,
    this.defaultMethod = 'muslim_world_league',
  });

  final String nameAr;
  final String countryAr;
  final double lat;
  final double lng;
  final String timezone;
  final bool isGps;
  final String defaultMethod;

  factory SalatLocation.fromJson(Map<String, dynamic> json) {
    return SalatLocation(
      nameAr: (json['nameAr'] ?? 'تونس').toString(),
      countryAr: (json['countryAr'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 36.8065,
      lng: (json['lng'] as num?)?.toDouble() ?? 10.1815,
      timezone: (json['timezone'] ?? 'Africa/Tunis').toString(),
      isGps: json['isGps'] == true,
      defaultMethod: (json['method'] ?? 'muslim_world_league').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'nameAr': nameAr,
        'countryAr': countryAr,
        'lat': lat,
        'lng': lng,
        'timezone': timezone,
        'isGps': isGps,
        'method': defaultMethod,
      };
}

class SalatEntry {
  const SalatEntry({
    required this.prayer,
    required this.arabicName,
    required this.time,
    required this.isNext,
  });

  final Prayer prayer;
  final String arabicName;
  final DateTime time;
  final bool isNext;
}

class SalatDaySummary {
  const SalatDaySummary({
    required this.entries,
    required this.nextPrayerName,
    required this.nextPrayerTime,
    required this.qiblaDegrees,
  });

  final List<SalatEntry> entries;
  final String nextPrayerName;
  final DateTime nextPrayerTime;
  final double qiblaDegrees;
}

class SalatService {
  SalatService._();
  static final SalatService instance = SalatService._();

  static const _kLocationKey = 'salat_location_json';
  static const _kMethodKey = 'salat_calc_method';
  static const _kMadhabKey = 'salat_madhab';
  static const _kNotifyKey = 'salat_notifications_enabled';
  static const _salatNotifyBaseId = 7100;

  bool _tzInitialized = false;
  List<SalatLocation>? _bundledCities;

  void _ensureTz() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }

  Future<List<SalatLocation>> getBundledCities() async {
    if (_bundledCities != null) return _bundledCities!;
    final raw = await rootBundle.loadString('assets/data/cities.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _bundledCities = list
        .whereType<Map>()
        .map((m) => SalatLocation.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return _bundledCities!;
  }

  Future<SalatLocation?> getCachedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLocationKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map) {
        return SalatLocation.fromJson(Map<String, dynamic>.from(map));
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveLocation(SalatLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocationKey, jsonEncode(loc.toJson()));
  }

  Future<SalatMethodOption> getMethod() async {
    final prefs = await SharedPreferences.getInstance();
    return SalatMethodOption.fromId(prefs.getString(_kMethodKey));
  }

  Future<void> setMethod(SalatMethodOption method) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMethodKey, method.id);
  }

  Future<Madhab> getMadhab() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kMadhabKey) == 'hanafi'
        ? Madhab.hanafi
        : Madhab.shafi;
  }

  Future<void> setMadhab(Madhab madhab) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kMadhabKey,
      madhab == Madhab.hanafi ? 'hanafi' : 'shafi',
    );
  }

  Future<bool> getNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kNotifyKey) ?? false;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifyKey, enabled);
  }

  /// Offline GPS flow:
  /// 1. Check/request permission via geolocator
  /// 2. Read GPS coordinates (works offline)
  /// 3. Match nearest bundled city purely offline for IANA timezone & label
  Future<({SalatLocation? location, String? error})> detectGpsLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (
        location: null,
        error: 'خدمة الموقع (GPS) غير مفعلة. يمكنك اختيار مدينتك يدوياً.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return (
        location: null,
        error: 'تم رفض إذن الموقع. اختر مدينتك من القائمة المدمجة.',
      );
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 12),
      );
      final cities = await getBundledCities();
      final nearest = _findNearestCity(pos.latitude, pos.longitude, cities);
      final loc = SalatLocation(
        nameAr: nearest != null
            ? 'موقعي (${nearest.nameAr})'
            : 'موقعي الحالي (GPS)',
        countryAr: nearest?.countryAr ?? '',
        lat: pos.latitude,
        lng: pos.longitude,
        timezone: nearest?.timezone ?? 'UTC',
        isGps: true,
        defaultMethod: nearest?.defaultMethod ?? 'muslim_world_league',
      );
      await saveLocation(loc);
      return (location: loc, error: null);
    } catch (_) {
      return (
        location: null,
        error: 'تعذر التقاط إشارة GPS حالياً. اختر مدينتك من القائمة.',
      );
    }
  }

  SalatLocation? _findNearestCity(
    double lat,
    double lng,
    List<SalatLocation> cities,
  ) {
    if (cities.isEmpty) return null;
    SalatLocation? best;
    double bestDist = double.infinity;
    for (final c in cities) {
      final dLat = c.lat - lat;
      final dLng = c.lng - lng;
      final d = dLat * dLat + dLng * dLng;
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    return best;
  }

  tz.Location _resolveTzLocation(String tzId) {
    _ensureTz();
    try {
      return tz.getLocation(tzId);
    } catch (_) {
      return tz.UTC;
    }
  }

  SalatDaySummary calculateSummary({
    required SalatLocation location,
    required SalatMethodOption method,
    required Madhab madhab,
    DateTime? nowOverride,
  }) {
    final tzLoc = _resolveTzLocation(location.timezone);
    final now = nowOverride != null
        ? tz.TZDateTime.from(nowOverride, tzLoc)
        : tz.TZDateTime.now(tzLoc);

    final coords = Coordinates(location.lat, location.lng);
    final params = method.toParameters(madhab);

    final todayTimes = PrayerTimes(
      coords,
      DateComponents(now.year, now.month, now.day),
      params,
    );

    DateTime toLocal(DateTime utcTime) => tz.TZDateTime.from(utcTime, tzLoc);

    final fajr = toLocal(todayTimes.fajr);
    final sunrise = toLocal(todayTimes.sunrise);
    final dhuhr = toLocal(todayTimes.dhuhr);
    final asr = toLocal(todayTimes.asr);
    final maghrib = toLocal(todayTimes.maghrib);
    final isha = toLocal(todayTimes.isha);

    final nextPrayer = todayTimes.nextPrayer();
    DateTime nextTime;
    String nextName;

    if (nextPrayer == Prayer.none) {
      final tomorrow = now.add(const Duration(days: 1));
      final tomorrowTimes = PrayerTimes(
        coords,
        DateComponents(tomorrow.year, tomorrow.month, tomorrow.day),
        params,
      );
      nextTime = toLocal(tomorrowTimes.fajr);
      nextName = _prayerArabicName(Prayer.fajr);
    } else {
      nextTime = toLocal(todayTimes.timeForPrayer(nextPrayer)!);
      nextName = _prayerArabicName(nextPrayer);
    }

    final entries = [
      SalatEntry(
        prayer: Prayer.fajr,
        arabicName: 'الفجر',
        time: fajr,
        isNext: nextPrayer == Prayer.fajr || nextPrayer == Prayer.none,
      ),
      SalatEntry(
        prayer: Prayer.sunrise,
        arabicName: 'الشروق',
        time: sunrise,
        isNext: nextPrayer == Prayer.sunrise,
      ),
      SalatEntry(
        prayer: Prayer.dhuhr,
        arabicName: 'الظهر',
        time: dhuhr,
        isNext: nextPrayer == Prayer.dhuhr,
      ),
      SalatEntry(
        prayer: Prayer.asr,
        arabicName: 'العصر',
        time: asr,
        isNext: nextPrayer == Prayer.asr,
      ),
      SalatEntry(
        prayer: Prayer.maghrib,
        arabicName: 'المغرب',
        time: maghrib,
        isNext: nextPrayer == Prayer.maghrib,
      ),
      SalatEntry(
        prayer: Prayer.isha,
        arabicName: 'العشاء',
        time: isha,
        isNext: nextPrayer == Prayer.isha,
      ),
    ];

    final qibla = Qibla(coords).direction;

    return SalatDaySummary(
      entries: entries,
      nextPrayerName: nextName,
      nextPrayerTime: nextTime,
      qiblaDegrees: qibla,
    );
  }

  String _prayerArabicName(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'الفجر';
      case Prayer.sunrise:
        return 'الشروق';
      case Prayer.dhuhr:
        return 'الظهر';
      case Prayer.asr:
        return 'العصر';
      case Prayer.maghrib:
        return 'المغرب';
      case Prayer.isha:
        return 'العشاء';
      case Prayer.none:
        return 'الفجر';
    }
  }

  Future<void> schedulePrayerNotifications({
    required SalatLocation location,
    required SalatMethodOption method,
    required Madhab madhab,
  }) async {
    await cancelPrayerNotifications();
    final summary = calculateSummary(
      location: location,
      method: method,
      madhab: madhab,
    );
    final now = DateTime.now();
    var idOffset = 0;
    for (final entry in summary.entries) {
      if (entry.prayer == Prayer.sunrise) continue;
      if (entry.time.isAfter(now)) {
        await AwesomeNotifications().createNotification(
          content: NotificationContent(
            id: _salatNotifyBaseId + idOffset,
            channelKey: 'athkar_reminders',
            title: 'حان الآن وقت صلاة ${entry.arabicName}',
            body: 'حسب توقيت ${location.nameAr}',
            category: NotificationCategory.Reminder,
            wakeUpScreen: true,
          ),
          schedule: NotificationCalendar.fromDate(
            date: entry.time,
            allowWhileIdle: true,
            preciseAlarm: true,
          ),
        );
      }
      idOffset++;
    }
  }

  Future<void> cancelPrayerNotifications() async {
    for (var i = 0; i < 6; i++) {
      await AwesomeNotifications().cancel(_salatNotifyBaseId + i);
    }
  }

  String formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String formatCountdown(Duration d) {
    if (d.isNegative) return '00:00:00';
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String qiblaCompassLabel(double degrees) {
    final deg = (degrees % 360 + 360) % 360;
    return '${deg.round()}° (${_compassDirection(deg)})';
  }

  String _compassDirection(double deg) {
    if (deg >= 337.5 || deg < 22.5) return 'شمال';
    if (deg < 67.5) return 'شمال شرق';
    if (deg < 112.5) return 'شرق';
    if (deg < 157.5) return 'جنوب شرق';
    if (deg < 202.5) return 'جنوب';
    if (deg < 247.5) return 'جنوب غرب';
    if (deg < 292.5) return 'غرب';
    return 'شمال غرب';
  }

  double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
