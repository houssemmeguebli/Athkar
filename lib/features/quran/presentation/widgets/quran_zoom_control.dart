import 'package:flutter/material.dart';

/// Small floating pill with zoom out / zoom in buttons for the Quran readers.
class QuranZoomControl extends StatelessWidget {
  const QuranZoomControl({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.accent,
    required this.surfaceColor,
    this.canZoomIn = true,
    this.canZoomOut = true,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final Color accent;
  final Color surfaceColor;
  final bool canZoomIn;
  final bool canZoomOut;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, bool enabled, VoidCallback cb) {
      return IconButton(
        tooltip: tooltip,
        onPressed: enabled ? cb : null,
        icon: Icon(icon, size: 20),
        color: accent,
        disabledColor: accent.withValues(alpha: 0.3),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 34),
      );
    }

    return Material(
      color: surfaceColor.withValues(alpha: 0.88),
      elevation: 2,
      shape: StadiumBorder(
        side: BorderSide(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.zoom_out_rounded, 'تصغير الخط', canZoomOut, onZoomOut),
          Container(
            width: 1,
            height: 18,
            color: accent.withValues(alpha: 0.35),
          ),
          button(Icons.zoom_in_rounded, 'تكبير الخط', canZoomIn, onZoomIn),
        ],
      ),
    );
  }
}

/// Detects a two-finger pinch without entering the gesture arena, so page
/// swipes and ayah taps underneath keep working. Reports the pinch as a
/// ratio of the current finger distance to the distance when it started.
class QuranPinchListener extends StatefulWidget {
  const QuranPinchListener({
    super.key,
    required this.child,
    required this.onPinchStart,
    required this.onPinchUpdate,
    this.onPinchEnd,
  });

  final Widget child;
  final VoidCallback onPinchStart;
  final ValueChanged<double> onPinchUpdate;
  final VoidCallback? onPinchEnd;

  @override
  State<QuranPinchListener> createState() => _QuranPinchListenerState();
}

class _QuranPinchListenerState extends State<QuranPinchListener> {
  final Map<int, Offset> _pointers = {};
  double? _startDistance;

  double _distance() {
    final p = _pointers.values.take(2).toList();
    return (p[0] - p[1]).distance;
  }

  void _down(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _startDistance = _distance();
      widget.onPinchStart();
    }
  }

  void _move(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    final start = _startDistance;
    if (_pointers.length >= 2 && start != null && start > 0) {
      widget.onPinchUpdate(_distance() / start);
    }
  }

  void _up(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_startDistance != null && _pointers.length < 2) {
      _startDistance = null;
      widget.onPinchEnd?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: widget.child,
    );
  }
}
