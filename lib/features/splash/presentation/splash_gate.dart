import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'animated_splash.dart';

/// Hands off from the native launch screen to an animated Flutter splash,
/// runs [init] while it plays, then reveals the app built by [appBuilder]
/// with a soft fade + zoom.
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.init,
    required this.appBuilder,
  });

  final Future<void> Function() init;
  final WidgetBuilder appBuilder;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with TickerProviderStateMixin {
  static const _introDuration = Duration(milliseconds: 1600);
  static const _loopDuration = Duration(milliseconds: 2600);
  static const _exitDuration = Duration(milliseconds: 550);

  late final AnimationController _intro =
      AnimationController(vsync: this, duration: _introDuration);
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: _loopDuration);
  late final AnimationController _exit =
      AnimationController(vsync: this, duration: _exitDuration);

  bool _initDone = false;
  bool _introDone = false;
  bool _showApp = false;
  bool _splashGone = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The first splash frame matches the native screen, so swap now.
      FlutterNativeSplash.remove();
      _intro.forward().whenComplete(() {
        _introDone = true;
        _maybeFinish();
      });
      _loop.repeat();
    });

    _runInit();
  }

  Future<void> _runInit() async {
    try {
      await widget.init();
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: e,
        stack: st,
        library: 'splash',
        context: ErrorDescription('while initialising the app'),
      ));
    }
    _initDone = true;
    _maybeFinish();
  }

  void _maybeFinish() {
    if (!mounted || !_initDone || !_introDone || _showApp) return;
    setState(() => _showApp = true);
    // Let the app lay out its first frame under the splash, then reveal it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _exit.forward().whenComplete(() {
        if (!mounted) return;
        _loop.stop();
        setState(() => _splashGone = true);
      });
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final palette = brightness == Brightness.dark
        ? SplashPalette.dark
        : SplashPalette.light;
    final exitCurve = CurvedAnimation(parent: _exit, curve: Curves.easeInCubic);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_showApp)
            KeyedSubtree(
              key: const ValueKey('app'),
              child: widget.appBuilder(context),
            ),
          if (!_splashGone)
            IgnorePointer(
              key: const ValueKey('splash'),
              ignoring: _showApp,
              child: AnimatedBuilder(
                animation: exitCurve,
                builder: (context, child) => Opacity(
                  opacity: 1 - exitCurve.value,
                  child: Transform.scale(
                    scale: 1 + 0.08 * exitCurve.value,
                    child: child,
                  ),
                ),
                child: AnimatedSplash(
                  intro: _intro,
                  loop: _loop,
                  palette: palette,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
