import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';

/// Exact 2-state Time-of-Day sky constants from Knect.html.
///
/// Morning (05:00–17:59): `nightMix = 0.0`
/// Night   (18:00–04:59): `nightMix = 1.0`
abstract final class KnectSkyPalette {
  static const morningA = Color.fromRGBO(30, 102, 226, 1);
  static const morningB = Color.fromRGBO(54, 144, 246, 1);
  static const morningC = Color.fromRGBO(106, 194, 255, 1);
  static const morningBtn = Color.fromRGBO(28, 94, 206, 1);
  static const morningShadow = Color.fromRGBO(38, 122, 236, 0.25);

  static const nightA = Color.fromRGBO(68, 53, 194, 1);
  static const nightB = Color.fromRGBO(100, 84, 233, 1);
  static const nightC = Color.fromRGBO(133, 118, 251, 1);
  static const nightBtn = Color.fromRGBO(85, 69, 219, 1);
  static const nightShadow = Color.fromRGBO(68, 53, 194, 0.25);

  static bool isNightHour(int hour) => hour >= 18 || hour < 5;

  static double nightMixForHour(int hour) => isNightHour(hour) ? 1.0 : 0.0;

  static Color accentForMix(double mix) =>
      Color.lerp(morningBtn, nightBtn, mix.clamp(0.0, 1.0))!;

  static List<Color> gradientColorsForMix(double mix) {
    final t = mix.clamp(0.0, 1.0);
    return [
      Color.lerp(morningA, nightA, t)!,
      Color.lerp(morningB, nightB, t)!,
      Color.lerp(morningC, nightC, t)!,
    ];
  }

  static Color shadowForMix(double mix) =>
      Color.lerp(morningShadow, nightShadow, mix.clamp(0.0, 1.0))!;

  static String greetingForHour(int hour) {
    if (hour >= 5 && hour < 12) return 'Good morning,';
    if (hour >= 12 && hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }
}

/// Animated Sky Hero Card matching Knect.html `SKY_MORNING`, `SKY_NIGHT`,
/// and `skyScene` (sun + halos, drifting clouds, crescent moon, twinkling
/// stars, Jakarta skyline + Monas + flame, left scrim).
///
/// Automatically tracks local time and transitions smoothly at 60fps
/// (`Curves.easeInOutCubic`, 1100ms) across 05:00 / 18:00 boundaries.
class KnectSkyHeroCard extends StatefulWidget {
  const KnectSkyHeroCard({
    required this.builder,
    this.borderRadius,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.showShadow = true,
    this.overrideHour,
    this.onTap,
    super.key,
  });

  /// Builds foreground content with the current dynamic [accentColor]
  /// (`rgb(28,94,206)` morning -> `rgb(85,69,219)` night) for white CTA buttons
  /// and avatars, plus current [nightMix] (0.0 morning, 1.0 night).
  final Widget Function(BuildContext context, Color accentColor, double nightMix)
      builder;

  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool showShadow;

  /// Optional hour override (0-23) for deterministic tests or previews.
  final int? overrideHour;
  final VoidCallback? onTap;

  @override
  State<KnectSkyHeroCard> createState() => _KnectSkyHeroCardState();
}

class _KnectSkyHeroCardState extends State<KnectSkyHeroCard>
    with TickerProviderStateMixin {
  late final AnimationController _transitionController;
  late final AnimationController _ambientController;
  late double _fromMix;
  late double _toMix;
  Timer? _clockTimer;

  bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  double _currentTargetMix() {
    final hour = widget.overrideHour ?? DateTime.now().hour;
    return KnectSkyPalette.nightMixForHour(hour);
  }

  @override
  void initState() {
    super.initState();
    _fromMix = _currentTargetMix();
    _toMix = _fromMix;
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: 1.0,
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (!_isTestBinding) {
      _clockTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _syncToClock(),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!disableAnimations && !_isTestBinding) {
      if (!_ambientController.isAnimating) {
        _ambientController.repeat();
      }
    } else if (_ambientController.isAnimating) {
      _ambientController.stop();
    }
  }

  @override
  void didUpdateWidget(covariant KnectSkyHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overrideHour != widget.overrideHour) {
      _syncToClock();
    }
  }

  void _syncToClock() {
    if (!mounted) return;
    final target = _currentTargetMix();
    if ((target - _toMix).abs() > 0.01) {
      _fromMix = _currentMix;
      _toMix = target;
      if (MediaQuery.disableAnimationsOf(context)) {
        _transitionController.value = 1.0;
        setState(() {});
      } else {
        _transitionController.forward(from: 0.0);
      }
    }
  }

  double get _currentMix {
    final eased = Curves.easeInOutCubic.transform(_transitionController.value);
    return _fromMix + (_toMix - _fromMix) * eased;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _transitionController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? BorderRadius.circular(KnectRadius.card);
    return AnimatedBuilder(
      animation: Listenable.merge([_transitionController, _ambientController]),
      builder: (context, _) {
        final mix = _currentMix;
        final accent = KnectSkyPalette.accentForMix(mix);
        final gradientColors = KnectSkyPalette.gradientColorsForMix(mix);
        final shadowColor = KnectSkyPalette.shadowForMix(mix);

        Widget card = Container(
          margin: widget.margin,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              // 115deg matching CSS linear-gradient(115deg, a 0%, b 58%, c 100%)
              begin: const Alignment(-0.88, -0.52),
              end: const Alignment(0.92, 0.56),
              colors: gradientColors,
              stops: const [0.0, 0.58, 1.0],
            ),
            boxShadow: widget.showShadow
                ? [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Right-aligned animated sky & Monas skyline scene
              Positioned(
                right: 0,
                top: 0,
                width: 216,
                height: 156,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SkyScenePainter(
                      nightMix: mix,
                      ambientPhase: _ambientController.value,
                    ),
                  ),
                ),
              ),
              // Subtle left readability scrim (.sky-scrim)
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0x16000000),
                          Color(0x06000000),
                          Colors.transparent,
                        ],
                        stops: [0.0, 0.42, 0.75],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: widget.padding,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white),
                  child: widget.builder(context, accent, mix),
                ),
              ),
            ],
          ),
        );

        if (widget.onTap != null) {
          card = GestureDetector(
            onTap: widget.onTap,
            child: card,
          );
        }
        return card;
      },
    );
  }
}

class _SkyScenePainter extends CustomPainter {
  const _SkyScenePainter({
    required this.nightMix,
    required this.ambientPhase,
  });

  final double nightMix;
  final double ambientPhase;

  @override
  void paint(Canvas canvas, Size size) {
    // Matches SVG viewBox="150 0 202 156" rendered at 216x156
    canvas.save();
    final sx = size.width / 202.0;
    final sy = size.height / 156.0;
    canvas.scale(sx, sy);
    canvas.translate(-150.0, 0.0);

    final t = nightMix.clamp(0.0, 1.0);
    final sunVis = math.max(0.0, 1.0 - t * 1.65);
    final sunX = 290.0 + (312.0 - 290.0) * t;
    final sunY = 34.0 + (112.0 - 34.0) * t;

    final moonVis = math.max(0.0, (t - 0.35) / 0.65);
    final moonX = 282.0 + (298.0 - 282.0) * t;
    final moonY = 82.0 + (32.0 - 82.0) * t;

    final starsVis = moonVis;
    final cloudsVis = 0.82 + (0.08 - 0.82) * t;

    final tau = ambientPhase * math.pi * 2;

    // 1. Twinkling stars (night) — integer harmonics ensure C∞ seamless loop
    if (starsVis > 0.01) {
      final tw1 = 0.61 + 0.39 * math.cos(tau * 6);
      final tw2 = 0.61 + 0.39 * math.cos(tau * 5 + 1.1);
      final tw3 = 0.61 + 0.39 * math.cos(tau * 7 + 0.5);

      _drawFourPointStar(
        canvas,
        const Offset(236, 29.8),
        5.8,
        Colors.white.withValues(alpha: starsVis * tw1),
      );
      _drawFourPointStar(
        canvas,
        const Offset(316, 44.4),
        4.4,
        Colors.white.withValues(alpha: starsVis * tw2),
      );

      const starXs = [174.0, 198.0, 218.0, 258.0, 284.0, 304.0, 334.0, 244.0];
      final tws = [tw1, tw2, tw3];
      for (var j = 0; j < starXs.length; j++) {
        final cy = 13.0 + ((j * 23) % 46);
        final r = j.isOdd ? 1.25 : 0.95;
        final tw = tws[j % 3];
        canvas.drawCircle(
          Offset(starXs[j], cy),
          r,
          Paint()..color = Colors.white.withValues(alpha: 0.82 * starsVis * tw),
        );
      }
    }

    // 2. Sun with soft blurred halos (morning)
    if (sunVis > 0.01) {
      canvas.save();
      canvas.translate(sunX, sunY);
      canvas.drawCircle(
        Offset.zero,
        48,
        Paint()
          ..color = const Color(0xFFFFF0AA).withValues(alpha: 0.28 * sunVis)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.drawCircle(
        Offset.zero,
        28,
        Paint()
          ..color = const Color(0xFFFFF4BD).withValues(alpha: 0.40 * sunVis)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(
        Offset.zero,
        14,
        Paint()..color = const Color(0xFFFFFBD8).withValues(alpha: sunVis),
      );
      canvas.restore();
    }

    // 3. Crescent moon with soft glow (night)
    if (moonVis > 0.01) {
      canvas.save();
      canvas.translate(moonX, moonY);
      canvas.drawCircle(
        Offset.zero,
        24,
        Paint()
          ..color = const Color(0xFFFFF4BD).withValues(alpha: 0.18 * moonVis)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      // Exact crescent moon shape matching M-8-14 a15 15 0 1 0 19 19 q-21 3-19-19
      final fullMoon = Path()
        ..addOval(Rect.fromCircle(center: const Offset(-1, 1), radius: 15));
      final cutout = Path()
        ..addOval(Rect.fromCircle(center: const Offset(7, -6), radius: 13.5));
      final crescent = Path.combine(PathOperation.difference, fullMoon, cutout);
      canvas.drawPath(
        crescent,
        Paint()..color = const Color(0xFFFFF4BD).withValues(alpha: moonVis),
      );
      canvas.restore();
    }

    // 4. Drifting clouds (stronger in morning, faint at night)
    // Strictly integer harmonics of tau (0..2π) prevent wrap-around snap/glitch.
    if (cloudsVis > 0.01) {
      final driftA = -7.0 + 7.0 * math.cos(tau);
      final driftB = 7.0 - 7.0 * math.cos(tau * 2 + 1.1);

      canvas.save();
      canvas.translate(driftA, 0);
      _drawCloud(
        canvas,
        origin: const Offset(192, 50),
        scale: 1.0,
        color: Colors.white.withValues(alpha: 0.30 * cloudsVis),
      );
      canvas.restore();

      canvas.save();
      canvas.translate(driftB, 0);
      _drawCloud(
        canvas,
        origin: const Offset(276, 64),
        scale: 0.9,
        color: Colors.white.withValues(alpha: 0.24 * cloudsVis),
      );
      canvas.restore();
    }

    // 5. Jakarta skyline + Monas silhouette + flame (translate(182, 12))
    canvas.save();
    canvas.translate(182, 12);

    final backPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x4DFFFFFF), Color(0x00FFFFFF)],
      ).createShader(const Rect.fromLTWH(0, 50, 175, 70));

    final backCity = Path()
      ..moveTo(10, 117)
      ..lineTo(10, 96)
      ..lineTo(26, 96)
      ..lineTo(26, 78)
      ..lineTo(39, 78)
      ..lineTo(39, 91)
      ..lineTo(48, 91)
      ..lineTo(48, 66)
      ..lineTo(62, 60)
      ..lineTo(62, 101)
      ..lineTo(75, 101)
      ..lineTo(75, 87)
      ..lineTo(97, 87)
      ..lineTo(97, 72)
      ..lineTo(111, 72)
      ..lineTo(111, 91)
      ..lineTo(121, 91)
      ..lineTo(121, 60)
      ..lineTo(127, 60)
      ..lineTo(127, 54)
      ..lineTo(135, 54)
      ..lineTo(135, 60)
      ..lineTo(140, 60)
      ..lineTo(140, 88)
      ..lineTo(148, 88)
      ..lineTo(148, 71)
      ..lineTo(165, 71)
      ..lineTo(165, 119)
      ..close();
    canvas.drawPath(backCity, backPaint);

    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x66FFFFFF), Color(0x08FFFFFF)],
      ).createShader(const Rect.fromLTWH(55, 50, 115, 70));

    // Monas tower + foreground buildings
    final monas = Path()
      ..moveTo(59, 117)
      ..lineTo(59, 107)
      ..lineTo(66, 102)
      ..lineTo(60, 96)
      ..lineTo(74, 96)
      ..lineTo(78, 60)
      ..lineTo(74, 56)
      ..lineTo(88, 56)
      ..lineTo(84, 60)
      ..lineTo(88, 96)
      ..lineTo(102, 96)
      ..lineTo(96, 102)
      ..lineTo(104, 107)
      ..lineTo(104, 117)
      ..close();
    canvas.drawPath(monas, frontPaint);

    final frontRight = Path()
      ..moveTo(113, 117)
      ..lineTo(113, 85)
      ..lineTo(131, 78)
      ..lineTo(131, 101)
      ..lineTo(141, 101)
      ..lineTo(141, 69)
      ..lineTo(164, 58)
      ..lineTo(164, 117)
      ..close();
    canvas.drawPath(frontRight, frontPaint);

    // Monas flame with gentle breathing glow (integer harmonic for seamless loop)
    final flameAlpha = 0.85 + 0.15 * math.cos(tau * 8);
    final flame = Path()
      ..moveTo(78, 54)
      ..quadraticBezierTo(77, 50, 82, 44)
      ..quadraticBezierTo(81, 49, 84, 51)
      ..lineTo(83, 54)
      ..close();
    canvas.drawPath(
      flame,
      Paint()..color = const Color(0xFFFFDC91).withValues(alpha: flameAlpha),
    );

    canvas.restore();
    canvas.restore();
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    final r = radius;
    final ir = radius * 0.24;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + ir, center.dy - ir)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx + ir, center.dy + ir)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - ir, center.dy + ir)
      ..lineTo(center.dx - r, center.dy)
      ..lineTo(center.dx - ir, center.dy - ir)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawCloud(
    Canvas canvas, {
    required Offset origin,
    required double scale,
    required Color color,
  }) {
    final paint = Paint()..color = color;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale, scale);
    // Pill base + 3 puffs matching Knect.html cloud silhouette
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -13, 52, 13),
          const Radius.circular(6.5),
        ),
      )
      ..addOval(Rect.fromCircle(center: const Offset(10, -12), radius: 8.5))
      ..addOval(Rect.fromCircle(center: const Offset(23, -15), radius: 11))
      ..addOval(Rect.fromCircle(center: const Offset(36, -10), radius: 7.5));
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyScenePainter oldDelegate) =>
      oldDelegate.nightMix != nightMix ||
      oldDelegate.ambientPhase != ambientPhase;
}

/// Static purple hero card with crescent moon + stars + Monas skyline,
/// used on Payslips list & detail (21–22) matching Knect.html `.hero` + `sky`.
class KnectPayslipHeroCard extends StatelessWidget {
  const KnectPayslipHeroCard({
    required this.child,
    this.onTap,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(KnectRadius.card),
        gradient: const LinearGradient(
          begin: Alignment(-0.88, -0.52),
          end: Alignment(0.92, 0.56),
          colors: [Color(0xFF4435C2), Color(0xFF6454E9), Color(0xFF8576FB)],
          stops: [0.0, 0.65, 1.0],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x234435C2),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            right: 0,
            top: 0,
            width: 195,
            height: 145,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SkyScenePainter(nightMix: 1.0, ambientPhase: 0.0),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: child,
            ),
          ),
        ],
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}
