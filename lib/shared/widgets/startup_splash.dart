import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/brand/brand.dart';

class StartupSplash extends StatefulWidget {
  const StartupSplash(
      {required this.initialize, required this.child, super.key});
  final Future<void> Function() initialize;
  final Widget child;
  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation =
      AnimationController(vsync: this, duration: const Duration(seconds: 2));
  bool _started = false;
  bool _finished = false;
  bool _reduced = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _reduced = MediaQuery.disableAnimationsOf(context);
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    final visual = _reduced
        ? Future<void>.delayed(const Duration(milliseconds: 550))
        : _animation.forward().orCancel;
    try {
      await Future.wait<void>([widget.initialize(), visual])
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      // Startup failures must not leave an authentication screen covered.
    }
    if (mounted) setState(() => _finished = true);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) return widget.child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark ? const Color(0xFF0F0B1E) : const Color(0xFFF8F7FC);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: background),
      child: Scaffold(
          backgroundColor: background,
          body: SafeArea(child:
              Center(child: LayoutBuilder(builder: (context, constraints) {
            final size = math.min(280.0,
                math.min(constraints.maxWidth, constraints.maxHeight) * .85);
            return Semantics(
                label: 'Knect',
                image: true,
                child: ExcludeSemantics(
                    child: SizedBox(
                  width: size,
                  height: size,
                  child: AnimatedBuilder(
                      animation: _animation,
                      builder: (_, __) => SplashArtwork(
                          milliseconds:
                              _reduced ? 2000 : _animation.value * 2000,
                          dark: dark)),
                )));
          })))),
    );
  }
}

class SplashArtwork extends StatelessWidget {
  const SplashArtwork(
      {required this.milliseconds, required this.dark, super.key});
  final double milliseconds;
  final bool dark;
  double _norm(double start, double end) =>
      ((milliseconds - start) / (end - start)).clamp(0.0, 1.0);
  double _out(double value, int power) =>
      1 - math.pow(1 - value, power).toDouble();
  double _back(double value, double amount) =>
      1 +
      (amount + 1) * math.pow(value - 1, 3) +
      amount * math.pow(value - 1, 2);
  Widget _svg(String name, {Color? color}) =>
      SvgPicture.asset('assets/splash/$name.svg',
          fit: BoxFit.fill,
          colorFilter:
              color == null ? null : ColorFilter.mode(color, BlendMode.srcIn),
          errorBuilder: (_, __, ___) =>
              Image.asset(Brand.iconAsset, fit: BoxFit.contain));
  Widget _transform(Widget child,
          {double dx = 0,
          double dy = 0,
          double scale = 1,
          double opacity = 1,
          Offset pivot = Offset.zero}) =>
      Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform(
              transform: Matrix4.identity()
                ..translateByDouble(dx + pivot.dx, dy + pivot.dy, 0, 1)
                ..scaleByDouble(scale, scale, 1, 1)
                ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1),
              child: child));
  @override
  Widget build(BuildContext context) {
    final shift = _norm(580, 1050);
    final easedShift = shift < .5
        ? 8 * math.pow(shift, 4)
        : 1 - math.pow(-2 * shift + 2, 4) / 2;
    final stem = _out(_norm(0, 360), 3);
    final lower = _out(_norm(100, 480), 4);
    final upper = _out(_norm(160, 540), 4);
    final dot = _norm(300, 650);
    final color = dark ? const Color(0xFFF8F7FC) : const Color(0xFF19152B);
    return FittedBox(
        child: SizedBox(
            width: 1080,
            height: 1080,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                  left: 442 - 276 * easedShift.toDouble(),
                  top: 420,
                  width: 196,
                  height: 240,
                  child: Transform.rotate(
                      angle: -1.8 * math.sin(shift * math.pi) * math.pi / 180,
                      child: Stack(children: [
                        ClipRect(
                            clipper: _StemClip(stem),
                            child: _transform(_svg('stem'),
                                dy: (1 - stem) * 44, opacity: _norm(0, 120))),
                        _transform(_svg('lower'),
                            dx: (1 - lower) * -42,
                            dy: (1 - lower) * -28,
                            scale: .65 + .35 * lower,
                            opacity: _norm(100, 210),
                            pivot: const Offset(54, 130)),
                        _transform(_svg('upper'),
                            dx: (1 - upper) * -38,
                            dy: (1 - upper) * 30,
                            scale: .68 + .32 * upper,
                            opacity: _norm(160, 270),
                            pivot: const Offset(54, 130)),
                        _transform(_svg('dot'),
                            dy: (1 - _out(dot, 3)) * 16,
                            scale: dot <= 0 ? 0 : .35 + .65 * _back(dot, 1.55),
                            opacity: _norm(300, 390),
                            pivot: const Offset(106, 44)),
                      ]))),
              for (final (index, name, x, width) in [
                (0, 'n', 384.0, 132.0),
                (1, 'e', 532.0, 142.0),
                (2, 'c', 688.0, 132.0),
                (3, 't', 832.0, 82.0)
              ])
                Positioned(
                    left: x,
                    top: 446,
                    width: width,
                    height: 200,
                    child: ClipRect(child: Builder(builder: (_) {
                      final start = 850.0 + index * 95;
                      final raw = _norm(start, start + 615);
                      final slide = _out(raw, 4);
                      return _transform(_svg(name, color: color),
                          dx: (1 - slide) * -38,
                          dy: (1 - slide) * 14,
                          scale: .92 + .08 * _back(raw, 1.15),
                          opacity: _norm(start, start + 140),
                          pivot: Offset(width / 2, 120));
                    }))),
            ])));
  }
}

class _StemClip extends CustomClipper<Rect> {
  const _StemClip(this.progress);
  final double progress;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height * (1 - progress), size.width, size.height);
  @override
  bool shouldReclip(_StemClip oldClipper) => oldClipper.progress != progress;
}
