import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/salat_service.dart';

class SalatScreen extends StatefulWidget {
  const SalatScreen({super.key});

  @override
  State<SalatScreen> createState() => _SalatScreenState();
}

class _SalatScreenState extends State<SalatScreen> {
  final _service = SalatService.instance;

  SalatLocation? _location;
  SalatMethodOption _method = SalatMethodOption.muslimWorldLeague;
  Madhab _madhab = Madhab.shafi;
  bool _notificationsEnabled = false;
  bool _loading = true;
  bool _detectingGps = false;
  String? _statusMessage;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _init();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _location != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final cached = await _service.getCachedLocation();
    final method = await _service.getMethod();
    final madhab = await _service.getMadhab();
    final notify = await _service.getNotificationsEnabled();

    if (!mounted) return;
    setState(() {
      _location = cached;
      _method = method;
      _madhab = madhab;
      _notificationsEnabled = notify;
      _loading = false;
    });

    if (cached == null) {
      await _tryGpsOrFallback();
    }
  }

  Future<void> _tryGpsOrFallback() async {
    setState(() {
      _detectingGps = true;
      _statusMessage = null;
    });
    final res = await _service.detectGpsLocation();
    if (!mounted) return;

    if (res.location != null) {
      final autoMethod = SalatMethodOption.fromId(res.location!.defaultMethod);
      await _service.setMethod(autoMethod);
      setState(() {
        _location = res.location;
        _method = autoMethod;
        _detectingGps = false;
      });
      if (_notificationsEnabled) {
        await _service.schedulePrayerNotifications(
          location: res.location!,
          method: autoMethod,
          madhab: _madhab,
        );
      }
      return;
    }

    setState(() {
      _detectingGps = false;
      _statusMessage = res.error;
    });

    if (_location == null && mounted) {
      // Fallback automatically to first bundled city until user picks another
      final cities = await _service.getBundledCities();
      if (cities.isNotEmpty && mounted) {
        await _selectCity(cities.first);
        _openCityPicker();
      }
    }
  }

  Future<void> _selectCity(SalatLocation city) async {
    final autoMethod = SalatMethodOption.fromId(city.defaultMethod);
    await _service.saveLocation(city);
    await _service.setMethod(autoMethod);
    if (!mounted) return;
    setState(() {
      _location = city;
      _method = autoMethod;
      _statusMessage = null;
    });
    if (_notificationsEnabled) {
      await _service.schedulePrayerNotifications(
        location: city,
        method: autoMethod,
        madhab: _madhab,
      );
    }
  }

  Future<void> _openCityPicker() async {
    final cities = await _service.getBundledCities();
    if (!mounted) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = query.trim();
          final filtered = q.isEmpty
              ? cities
              : cities
                  .where((c) =>
                      c.nameAr.contains(q) || c.countryAr.contains(q))
                  .toList();

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              height: MediaQuery.of(ctx).size.height * 0.80,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'تحديد الموقع أو المدينة',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await _tryGpsOrFallback();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: isDark
                              ? AppColors.modernBackground
                              : Colors.white,
                        ),
                        icon: const Icon(Icons.my_location_rounded, size: 17),
                        label: const Text('GPS تلقائي'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    style: TextStyle(color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم المدينة أو الدولة...',
                      hintStyle: TextStyle(color: textSecondary),
                      prefixIcon: Icon(Icons.search_rounded, color: accent),
                      filled: true,
                      fillColor: surface,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setSheetState(() => query = v),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, idx) {
                        final city = filtered[idx];
                        final selected = _location?.nameAr == city.nameAr &&
                            !(_location?.isGps ?? false);
                        return ListTile(
                          tileColor: selected
                              ? accent.withValues(alpha: 0.14)
                              : surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? accent
                                  : accent.withValues(alpha: 0.15),
                            ),
                          ),
                          leading: Icon(
                            Icons.location_city_rounded,
                            color: selected ? accent : textSecondary,
                          ),
                          title: Text(
                            city.nameAr,
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${city.countryAr} • ${city.timezone}',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: selected
                              ? Icon(Icons.check_circle_rounded, color: accent)
                              : null,
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _selectCity(city);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCalculationSettings() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final primary =
        isDark ? AppColors.modernPrimary : AppColors.classicPrimary;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            height: MediaQuery.of(ctx).size.height * 0.72,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'طريقة الحساب والمذهب',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('الجمهور (الشافعي/المالكي/الحنبلي)'),
                        selected: _madhab == Madhab.shafi,
                        selectedColor: primary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: _madhab == Madhab.shafi
                              ? (isDark
                                  ? AppColors.modernBackground
                                  : Colors.white)
                              : textPrimary,
                        ),
                        onSelected: (_) async {
                          await _service.setMadhab(Madhab.shafi);
                          setState(() => _madhab = Madhab.shafi);
                          setSheetState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('الحنفي'),
                      selected: _madhab == Madhab.hanafi,
                      selectedColor: primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: _madhab == Madhab.hanafi
                            ? (isDark
                                ? AppColors.modernBackground
                                : Colors.white)
                            : textPrimary,
                      ),
                      onSelected: (_) async {
                        await _service.setMadhab(Madhab.hanafi);
                        setState(() => _madhab = Madhab.hanafi);
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: SalatMethodOption.values.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final m = SalatMethodOption.values[idx];
                      final selected = m == _method;
                      return ListTile(
                        tileColor: selected
                            ? accent.withValues(alpha: 0.14)
                            : surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? accent
                                : accent.withValues(alpha: 0.15),
                          ),
                        ),
                        title: Text(
                          m.arabicTitle,
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: selected
                            ? Icon(Icons.check_circle_rounded, color: accent)
                            : null,
                        onTap: () async {
                          await _service.setMethod(m);
                          setState(() => _method = m);
                          setSheetState(() {});
                          if (_notificationsEnabled && _location != null) {
                            await _service.schedulePrayerNotifications(
                              location: _location!,
                              method: m,
                              madhab: _madhab,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForPrayer(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return Icons.nights_stay_rounded;
      case Prayer.sunrise:
        return Icons.wb_twilight_rounded;
      case Prayer.dhuhr:
        return Icons.wb_sunny_rounded;
      case Prayer.asr:
        return Icons.sunny_snowing;
      case Prayer.maghrib:
        return Icons.wb_shade_rounded;
      case Prayer.isha:
        return Icons.bedtime_rounded;
      case Prayer.none:
        return Icons.mosque_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.modernBackground : AppColors.classicSurface;
    final surface = isDark ? AppColors.modernSurface : Colors.white;
    final accent = isDark ? AppColors.modernAccent : AppColors.classicAccent;
    final textPrimary =
        isDark ? AppColors.modernOnBackground : AppColors.classicOnSurface;
    final textSecondary =
        isDark ? AppColors.modernSubtle : AppColors.classicSubtle;

    final cardGradient = isDark
        ? const [Color(0xFF1F2421), Color(0xFF111412)]
        : const [Color(0xFF1A5C57), Color(0xFF0F3D3A)];
    const gold = AppColors.classicAccent;

    final summary = _location != null
        ? _service.calculateSummary(
            location: _location!,
            method: _method,
            madhab: _madhab,
          )
        : null;

    final remaining = summary != null
        ? summary.nextPrayerTime.difference(DateTime.now())
        : Duration.zero;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor:
              isDark ? AppColors.modernSurface : AppColors.classicBackground,
          foregroundColor: Colors.white,
          title: const Text(
            'مواقيت الصلاة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'اختيار المدينة / GPS',
              onPressed: _openCityPicker,
              icon: Icon(Icons.location_on_rounded, color: gold),
            ),
            IconButton(
              tooltip: 'طريقة الحساب',
              onPressed: _openCalculationSettings,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        body: _loading || _detectingGps
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: accent),
                    const SizedBox(height: 14),
                    Text(
                      _detectingGps
                          ? 'جاري تحديد الموقع عبر GPS...'
                          : 'جاري حساب مواقيت الصلاة...',
                      style: TextStyle(color: textPrimary, fontSize: 15),
                    ),
                  ],
                ),
              )
            : summary == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_off_rounded,
                              color: accent, size: 46),
                          const SizedBox(height: 12),
                          Text(
                            _statusMessage ??
                                'اختر مدينتك أو فعّل GPS لحساب المواقيت بدقة',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: textPrimary, fontSize: 15),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _tryGpsOrFallback,
                                icon: const Icon(Icons.my_location_rounded),
                                label: const Text('تحديد عبر GPS'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openCityPicker,
                                icon: const Icon(Icons.location_city_rounded),
                                label: const Text('اختيار المدينة'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      if (_statusMessage != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _statusMessage!,
                            style: TextStyle(color: textPrimary, fontSize: 12),
                          ),
                        ),

                      // Hero Countdown Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: cardGradient,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: gold.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                InkWell(
                                  onTap: _openCityPicker,
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 5),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: gold.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _location!.isGps
                                              ? Icons.my_location_rounded
                                              : Icons.location_city_rounded,
                                          size: 14,
                                          color: gold,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _location!.nameAr,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 16,
                                          color: gold,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: gold.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.explore_rounded,
                                          size: 13, color: gold),
                                      const SizedBox(width: 4),
                                      Text(
                                        'القبلة ${_service.qiblaCompassLabel(summary.qiblaDegrees)}',
                                        style: const TextStyle(
                                          color: gold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'المتبقي لصلاة ${summary.nextPrayerName}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _service.formatCountdown(remaining),
                              style: const TextStyle(
                                color: gold,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'موعد الأذان: ${_service.formatClock(summary.nextPrayerTime)} • ${_method.arabicTitle}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Prayer Notification Toggle
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.24),
                          ),
                        ),
                        child: SwitchListTile(
                          value: _notificationsEnabled,
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(Icons.notifications_active_rounded,
                              color: accent),
                          title: Text(
                            'تنبيهات أوقات الصلاة',
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: Text(
                            'إشعار محلي عند دخول وقت كل صلاة (بدون إنترنت)',
                            style: TextStyle(color: textSecondary, fontSize: 12),
                          ),
                          onChanged: (val) async {
                            await _service.setNotificationsEnabled(val);
                            setState(() => _notificationsEnabled = val);
                            if (val && _location != null) {
                              await _service.schedulePrayerNotifications(
                                location: _location!,
                                method: _method,
                                madhab: _madhab,
                              );
                            } else {
                              await _service.cancelPrayerNotifications();
                            }
                          },
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Prayer Times List
                      for (final entry in summary.entries) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: entry.isNext
                                ? accent.withValues(alpha: isDark ? 0.16 : 0.10)
                                : surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: entry.isNext
                                  ? accent
                                  : accent.withValues(alpha: 0.20),
                              width: entry.isNext ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _iconForPrayer(entry.prayer),
                                  color: accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.arabicName,
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 16,
                                        fontWeight: entry.isNext
                                            ? FontWeight.bold
                                            : FontWeight.w600,
                                      ),
                                    ),
                                    if (entry.isNext)
                                      Text(
                                        'الصلاة القادمة',
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                _service.formatClock(entry.time),
                                style: TextStyle(
                                  color: entry.isNext ? accent : textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}
