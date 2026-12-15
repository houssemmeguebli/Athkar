import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_extension.dart';
import '../../../salat/data/salat_service.dart';
import '../../data/magnetic_declination.dart';
import '../../data/qibla_math.dart';
import '../widgets/calibration_sheet.dart' show showCompassCalibrationSheet;
import '../widgets/qibla_compass.dart';

enum _SensorState { starting, live, unavailable, needsLocationPermission }

/// Qibla compass: the phone's heading against the bearing to the Kaaba,
/// computed offline from the location saved for prayer times.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with WidgetsBindingObserver {
  final _salat = SalatService.instance;

  // Enter the aligned state within this angle, leave it beyond the wider one,
  // so the haptic does not chatter at the edge.
  static const _alignEnter = 3.0;
  static const _alignExit = 6.0;

  bool _loadingLocation = true;
  bool _detecting = false;
  String? _locationError;
  bool _locationDeniedForever = false;
  SalatLocation? _location;
  double? _qibla;
  double? _distanceKm;
  double _declination = 0;

  StreamSubscription<CompassEvent>? _sub;
  Timer? _sensorTimeout;
  _SensorState _sensor = _SensorState.starting;
  double? _heading;
  double? _accuracy;
  double? _sinF;
  double? _cosF;
  bool _aligned = false;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;
  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLocation();
    _startCompass();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCompass();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the sensors while the app is in the background.
    if (state == AppLifecycleState.resumed) {
      if (_sub == null) setState(_startCompass);
    } else if (state == AppLifecycleState.paused) {
      _stopCompass();
    }
  }

  // ---------------------------------------------------------------------------
  // Location

  Future<void> _loadLocation() async {
    final loc = await _salat.getCachedLocation();
    if (!mounted) return;
    setState(() {
      _loadingLocation = false;
      _applyLocation(loc);
    });
  }

  void _applyLocation(SalatLocation? loc) {
    _location = loc;
    if (loc == null) {
      _qibla = null;
      _distanceKm = null;
      return;
    }
    _qibla = QiblaMath.bearing(loc.lat, loc.lng);
    _distanceKm = QiblaMath.distanceKm(loc.lat, loc.lng);
    // Android reports magnetic north, iOS true north.
    _declination =
        _isAndroid ? MagneticDeclination.degrees(loc.lat, loc.lng) : 0;
  }

  Future<void> _detectGps() async {
    setState(() {
      _detecting = true;
      _locationError = null;
      _locationDeniedForever = false;
    });
    final result = await _salat.detectGpsLocation();
    var deniedForever = false;
    if (result.location == null) {
      deniedForever =
          await Geolocator.checkPermission() == LocationPermission.deniedForever;
    }
    if (!mounted) return;
    setState(() {
      _detecting = false;
      if (result.location != null) {
        _applyLocation(result.location);
      } else {
        _locationError = result.error;
        _locationDeniedForever = deniedForever;
      }
    });
    // A fresh location may let iOS resolve true north.
    if (result.location != null && _sensor != _SensorState.live) {
      _restartCompass();
    }
  }

  Future<void> _pickCity() async {
    await context.push(AppRoutes.salat);
    if (mounted) await _loadLocation();
  }

  Future<void> _showLocationOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.my_location_rounded),
                title: const Text(AppStrings.qiblaUseGps),
                onTap: () => Navigator.pop(ctx, 'gps'),
              ),
              ListTile(
                leading: const Icon(Icons.location_city_rounded),
                title: const Text(AppStrings.qiblaPickCity),
                onTap: () => Navigator.pop(ctx, 'city'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'gps') _detectGps();
    if (choice == 'city') _pickCity();
  }

  // ---------------------------------------------------------------------------
  // Compass

  void _startCompass() {
    final events = FlutterCompass.events;
    if (events == null) {
      _sensor = _SensorState.unavailable;
      return;
    }
    _sensorTimeout?.cancel();
    _sensorTimeout = Timer(const Duration(seconds: 4), _onSensorTimeout);
    _sub = events.listen(
      _onCompass,
      onError: (_) {
        if (mounted) setState(() => _sensor = _SensorState.unavailable);
      },
    );
  }

  void _stopCompass() {
    _sensorTimeout?.cancel();
    _sensorTimeout = null;
    _sub?.cancel();
    _sub = null;
  }

  void _restartCompass() {
    _stopCompass();
    setState(() => _sensor = _SensorState.starting);
    _startCompass();
  }

  Future<void> _onSensorTimeout() async {
    if (!mounted || _sensor == _SensorState.live) return;
    var state = _SensorState.unavailable;
    // iOS only reports true north when it may use the location.
    if (_isIos) {
      final p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        state = _SensorState.needsLocationPermission;
      }
    }
    if (mounted && _sensor != _SensorState.live) {
      setState(() => _sensor = state);
    }
  }

  void _onCompass(CompassEvent e) {
    final raw = e.heading;
    // iOS sends -1 while true north is unknown.
    if (raw == null || raw < 0 && _isIos) return;
    final heading = QiblaMath.normalize(raw + _declination);

    // Low-pass filter on the unit vector, so 359° -> 1° does not spin.
    final rad = heading * math.pi / 180;
    const k = 0.22;
    _sinF = _sinF == null ? math.sin(rad) : _sinF! + k * (math.sin(rad) - _sinF!);
    _cosF = _cosF == null ? math.cos(rad) : _cosF! + k * (math.cos(rad) - _cosF!);
    final smooth = QiblaMath.normalize(math.atan2(_sinF!, _cosF!) * 180 / math.pi);

    var aligned = _aligned;
    final qibla = _qibla;
    if (qibla != null) {
      final off = QiblaMath.delta(smooth, qibla).abs();
      if (!_aligned && off <= _alignEnter) aligned = true;
      if (_aligned && off > _alignExit) aligned = false;
    }
    if (aligned && !_aligned) HapticFeedback.lightImpact();

    if (!mounted) return;
    _sensorTimeout?.cancel();
    setState(() {
      _sensor = _SensorState.live;
      _heading = smooth;
      _accuracy = e.accuracy;
      _aligned = aligned;
    });
  }

  bool get _needsCalibration {
    final a = _accuracy;
    return _sensor == _SensorState.live && a != null && a > 25;
  }

  // ---------------------------------------------------------------------------
  // UI

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          title: const Text(AppStrings.qiblaTitle),
          actions: [
            IconButton(
              tooltip: AppStrings.qiblaCalibrateTooltip,
              icon: const Icon(Icons.screen_rotation_alt_rounded),
              onPressed: () => showCompassCalibrationSheet(context),
            ),
          ],
        ),
        body: _loadingLocation
            ? const Center(child: CircularProgressIndicator())
            : _location == null
                ? _NoLocationView(
                    detecting: _detecting,
                    error: _locationError,
                    deniedForever: _locationDeniedForever,
                    onGps: _detectGps,
                    onPickCity: _pickCity,
                  )
                : _buildCompassBody(context),
      ),
    );
  }

  Widget _buildCompassBody(BuildContext context) {
    final theme = Theme.of(context);
    final qibla = _qibla!;
    final live = _sensor == _SensorState.live;
    final heading = live ? _heading! : 0.0;
    final delta = QiblaMath.delta(heading, qibla);

    return LayoutBuilder(
      builder: (context, box) {
        final dial = math.min(box.maxWidth - 56, 320.0).clamp(200.0, 320.0);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _LocationBar(
              location: _location!,
              detecting: _detecting,
              onChange: _showLocationOptions,
            ),
            if (_locationError != null) ...[
              const SizedBox(height: 8),
              _InlineNote(
                icon: Icons.info_outline_rounded,
                text: _locationError!,
              ),
            ],
            const SizedBox(height: 20),
            _StatusPill(
              sensor: _sensor,
              aligned: _aligned,
              delta: delta,
            ),
            const SizedBox(height: 20),
            Center(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _sensor == _SensorState.starting ? 0.45 : 1,
                child: QiblaCompass(
                  heading: heading,
                  qiblaBearing: qibla,
                  aligned: live && _aligned,
                  live: live,
                  size: dial,
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_sensor == _SensorState.unavailable)
              _MessageCard(
                icon: Icons.explore_off_rounded,
                title: AppStrings.qiblaNoSensorTitle,
                body:
                    '${AppStrings.qiblaNoSensorBody} ${qibla.round()} ${AppStrings.qiblaDegrees} ${AppStrings.qiblaFromNorth} '
                    '(${QiblaMath.directionName(qibla)}).',
              )
            else if (_sensor == _SensorState.needsLocationPermission)
              _MessageCard(
                icon: Icons.location_disabled_rounded,
                title: AppStrings.qiblaIosLocationTitle,
                body: AppStrings.qiblaIosLocationBody,
                action: AppStrings.qiblaOpenSettings,
                onAction: () async {
                  await Geolocator.openAppSettings();
                },
              )
            else if (_needsCalibration)
              _CalibrationBanner(
                onTap: () => showCompassCalibrationSheet(context),
              ),
            if (_sensor != _SensorState.live || _needsCalibration)
              const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.mosque_rounded,
                    label: AppStrings.qiblaBearingLabel,
                    value: '${qibla.round()}°',
                    caption: QiblaMath.directionName(qibla),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    icon: Icons.route_rounded,
                    label: AppStrings.qiblaDistanceLabel,
                    value: QiblaMath.groupDigits(_distanceKm!),
                    caption: AppStrings.qiblaKm,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    icon: Icons.navigation_rounded,
                    label: AppStrings.qiblaHeadingLabel,
                    value: live ? '${heading.round()}°' : '—',
                    caption: live ? QiblaMath.directionName(heading) : ' ',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              AppStrings.qiblaHoldFlat,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        );
      },
    );
  }
}

Color _accentOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? AppColors.modernAccent
        : AppColors.classicPrimary;

BoxDecoration _cardDecoration(BuildContext context) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final ext = theme.extension<AppThemeExtension>()!;
  return BoxDecoration(
    color: isDark ? AppColors.modernSurface : Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: isDark
          ? ext.cardBorderColor
          : AppColors.classicAccent.withValues(alpha: 0.35),
    ),
  );
}

class _LocationBar extends StatelessWidget {
  const _LocationBar({
    required this.location,
    required this.detecting,
    required this.onChange,
  });

  final SalatLocation location;
  final bool detecting;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _accentOf(context);
    final subtitle = location.countryAr.isNotEmpty
        ? location.countryAr
        : '${location.lat.toStringAsFixed(3)}, ${location.lng.toStringAsFixed(3)}';
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
      decoration: _cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              location.isGps ? Icons.my_location_rounded : Icons.place_rounded,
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
                  detecting ? AppStrings.qiblaDetecting : location.nameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          if (detecting)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(foregroundColor: accent),
              child: const Text(AppStrings.qiblaChange),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.sensor,
    required this.aligned,
    required this.delta,
  });

  final _SensorState sensor;
  final bool aligned;
  final double delta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _accentOf(context);
    final live = sensor == _SensorState.live;

    late final String text;
    String? degrees;
    late final IconData icon;
    late final Color color;
    if (sensor == _SensorState.starting) {
      text = AppStrings.qiblaStarting;
      icon = Icons.explore_rounded;
      color = accent;
    } else if (!live) {
      text = AppStrings.qiblaTitle;
      icon = Icons.explore_rounded;
      color = accent;
    } else if (aligned) {
      text = AppStrings.qiblaAligned;
      icon = Icons.check_circle_rounded;
      color = qiblaAlignedColor;
    } else {
      final right = delta > 0;
      text = right ? AppStrings.qiblaTurnRight : AppStrings.qiblaTurnLeft;
      degrees = '${delta.abs().round()}°';
      // Arrows are physical directions, not mirrored for RTL.
      icon = right ? Icons.rotate_right_rounded : Icons.rotate_left_rounded;
      color = accent;
    }

    final style = theme.textTheme.titleMedium?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
    );

    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: aligned && live ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Text(text, style: style),
            if (degrees != null) ...[
              const SizedBox(width: 6),
              Text(degrees, textDirection: TextDirection.ltr, style: style),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _accentOf(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _CalibrationBanner extends StatelessWidget {
  const _CalibrationBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const warn = Color(0xFFE59E2D);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: warn.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warn.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.screen_rotation_alt_rounded, color: warn),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.qiblaCalibrateNeeded,
                  style: theme.textTheme.labelLarge,
                ),
                Text(
                  AppStrings.qiblaCalibrateHint,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: const Text(AppStrings.qiblaCalibrateAction),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _accentOf(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(body, style: theme.textTheme.bodyMedium),
                if (action != null)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(foregroundColor: accent),
                      child: Text(action!),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineNote extends StatelessWidget {
  const _InlineNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.error),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }
}

class _NoLocationView extends StatelessWidget {
  const _NoLocationView({
    required this.detecting,
    required this.error,
    required this.deniedForever,
    required this.onGps,
    required this.onPickCity,
  });

  final bool detecting;
  final String? error;
  final bool deniedForever;
  final VoidCallback onGps;
  final VoidCallback onPickCity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = _accentOf(context);
    final onAccent = isDark ? AppColors.modernOnPrimary : Colors.white;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.10),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Icon(Icons.explore_rounded, size: 46, color: accent),
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.qiblaNoLocationTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.qiblaNoLocationBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 14),
              _InlineNote(icon: Icons.info_outline_rounded, text: error!),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: detecting
                    ? null
                    : (deniedForever
                        ? () => Geolocator.openAppSettings()
                        : onGps),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: detecting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: onAccent,
                        ),
                      )
                    : Icon(deniedForever
                        ? Icons.settings_rounded
                        : Icons.my_location_rounded),
                label: Text(
                  detecting
                      ? AppStrings.qiblaDetecting
                      : (deniedForever
                          ? AppStrings.qiblaOpenSettings
                          : AppStrings.qiblaUseGps),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: detecting ? null : onPickCity,
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.location_city_rounded),
                label: const Text(AppStrings.qiblaPickCity),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
