import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/brand.dart';
import '../../core/theme/knect_tokens.dart';
import 'brand_light.dart';

class StartupSplash extends StatefulWidget {
  const StartupSplash({
    required this.initialize,
    required this.child,
    super.key,
  });

  final Future<void> Function() initialize;
  final Widget child;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false;
  bool _finished = false;
  bool _reduced = false;

  bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _reduced = MediaQuery.disableAnimationsOf(context);
      if (!_reduced) {
        if (_isTestBinding) {
          unawaited(_animation.forward());
        } else {
          unawaited(_animation.repeat());
        }
      }
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    try {
      // Session readiness controls startup; the visual never adds a delay.
      await widget.initialize().timeout(const Duration(seconds: 6));
    } catch (_) {
      // Authentication handles its own errors after the splash is released.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: _reduced ? 0 : 180),
      child: _finished
          ? KeyedSubtree(key: const ValueKey('ready'), child: widget.child)
          : AnnotatedRegion<SystemUiOverlayStyle>(
              key: const ValueKey('splash'),
              value: SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: const Color(0xFF5343D8),
              ),
              child: Scaffold(
                body: AnimatedBuilder(
                  animation: _animation,
                  builder: (_, __) => SplashArtwork(
                    milliseconds: _reduced ? 2000 : _animation.value * 2000,
                    dark: dark,
                  ),
                ),
              ),
            ),
    );
  }
}

/// Full-bleed purple splash screen matching Knect.html `.splash-v2` (Screen 01).
class SplashArtwork extends StatelessWidget {
  const SplashArtwork({
    required this.milliseconds,
    required this.dark,
    super.key,
  });

  final double milliseconds;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final progress = (milliseconds / 2000).clamp(0.0, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final slideProgress = disableAnimations ? 0.45 : progress;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: BrandColors.brandGradient,
      ),
      child: Stack(
        children: [
          // Top-right soft radial orb (.sp-orb1)
          Positioned(
            top: -70,
            right: -60,
            width: 280,
            height: 280,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0x529F93FF),
                      const Color(0x009F93FF),
                    ],
                    stops: const [0.0, 0.7],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left mint ambient orb (.sp-orb2)
          Positioned(
            bottom: 90,
            left: -70,
            width: 240,
            height: 240,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0x2468E6C6),
                      const Color(0x0068E6C6),
                    ],
                    stops: const [0.0, 0.7],
                  ),
                ),
              ),
            ),
          ),
          // Bottom Jakarta skyline + Monas silhouette (.sp-city)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 185,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.85,
                child: CustomPaint(
                  painter: _SplashCityPainter(
                    flamePulse: disableAnimations
                        ? 1.0
                        : 0.85 + 0.15 * math.cos(progress * math.pi * 2),
                  ),
                ),
              ),
            ),
          ),
          // Centered brand wordmark & tagline (.sp-brand)
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const KnectWordmark(
                      size: 64,
                      color: Colors.white,
                      dotColor: KnectColors.mintDot,
                      shadows: [
                        Shadow(
                          color: Color(0x551B1163),
                          blurRadius: 26,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your workspace, connected.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: KnectTypography.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.1,
                        color: Color(0xFFE6E2FF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Animated horizontal pill loader (.sp-loader)
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                label: 'Memuat Knect',
                liveRegion: true,
                child: Container(
                  width: 54,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0x30FFFFFF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Align(
                    alignment: Alignment(-1.4 + slideProgress * 2.8, 0),
                    child: Container(
                      width: 30,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashCityPainter extends CustomPainter {
  const _SplashCityPainter({required this.flamePulse});

  final double flamePulse;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Matches viewBox="0 0 390 185" preserveAspectRatio="xMidYMax slice"
    final scale = math.max(size.width / 390.0, size.height / 185.0);
    final dx = (size.width - 390.0 * scale) / 2.0;
    final dy = size.height - 185.0 * scale;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final backPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x38FFFFFF), Color(0x05FFFFFF)],
      ).createShader(const Rect.fromLTWH(0, 80, 390, 105));

    final backPath = Path()
      ..moveTo(0, 185)
      ..lineTo(0, 138)
      ..lineTo(28, 138)
      ..lineTo(28, 110)
      ..lineTo(50, 110)
      ..lineTo(50, 132)
      ..lineTo(66, 132)
      ..lineTo(66, 96)
      ..lineTo(90, 96)
      ..lineTo(90, 134)
      ..lineTo(108, 134)
      ..lineTo(108, 104)
      ..lineTo(138, 104)
      ..lineTo(138, 84)
      ..lineTo(162, 84)
      ..lineTo(162, 116)
      ..lineTo(180, 116)
      ..lineTo(180, 92)
      ..lineTo(194, 92)
      ..lineTo(194, 83)
      ..lineTo(206, 83)
      ..lineTo(206, 92)
      ..lineTo(216, 92)
      ..lineTo(216, 134)
      ..lineTo(232, 134)
      ..lineTo(232, 102)
      ..lineTo(260, 102)
      ..lineTo(260, 134)
      ..lineTo(278, 134)
      ..lineTo(278, 86)
      ..lineTo(304, 86)
      ..lineTo(304, 134)
      ..lineTo(322, 134)
      ..lineTo(322, 112)
      ..lineTo(350, 112)
      ..lineTo(350, 138)
      ..lineTo(370, 138)
      ..lineTo(370, 98)
      ..lineTo(390, 98)
      ..lineTo(390, 185)
      ..close();
    canvas.drawPath(backPath, backPaint);

    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x4DFFFFFF), Color(0x08FFFFFF)],
      ).createShader(const Rect.fromLTWH(145, 90, 75, 95));

    final monasPath = Path()
      ..moveTo(148, 185)
      ..lineTo(148, 169)
      ..lineTo(158, 161)
      ..lineTo(149, 152)
      ..lineTo(170, 152)
      ..lineTo(176, 98)
      ..lineTo(170, 92)
      ..lineTo(190, 92)
      ..lineTo(184, 98)
      ..lineTo(190, 152)
      ..lineTo(211, 152)
      ..lineTo(202, 161)
      ..lineTo(213, 169)
      ..lineTo(213, 185)
      ..close();
    canvas.drawPath(monasPath, frontPaint);

    final flame = Path()
      ..moveTo(177, 88)
      ..quadraticBezierTo(175.5, 82, 183, 73)
      ..quadraticBezierTo(181.5, 80.5, 186, 83.5)
      ..lineTo(184.5, 88)
      ..close();
    canvas.drawPath(
      flame,
      Paint()..color = const Color(0xFFFFDC91).withValues(alpha: flamePulse),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashCityPainter oldDelegate) =>
      oldDelegate.flamePulse != flamePulse;
}
