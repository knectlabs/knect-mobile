import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared light treatment links launch and the attendance surface.
class BrandLight extends StatelessWidget {
  const BrandLight({required this.child, this.progress = 1, super.key});
  final Widget child;
  final double progress;
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _LightPainter(
            dark: Theme.of(context).brightness == Brightness.dark,
            progress: progress),
        child: child,
      );
}

class _LightPainter extends CustomPainter {
  const _LightPainter({required this.dark, required this.progress});
  final bool dark;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(-1 + .3 * progress, 1),
            end: Alignment.topRight,
            colors: dark
                ? const [Color(0xFF30264F), Color(0xFF1C1F24)]
                : const [Color(0xFFEAE5FF), Color(0xFFFAFAFD)],
          ).createShader(rect));
    final random = math.Random(17);
    final ink = Paint()
      ..color = const Color(0xFF635BFF).withValues(alpha: dark ? .12 : .07);
    // Fixed seed and bounded count keep the grain stable during the light sweep.
    for (var i = 0; i < 1100; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      if (x / size.width + y / size.height > 1.1) {
        canvas.drawCircle(Offset(x, y), .45, ink);
      }
    }
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) =>
      oldDelegate.dark != dark || oldDelegate.progress != progress;
}

class KnectWordmark extends StatelessWidget {
  const KnectWordmark({this.size = 32, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(text: 'knect', children: [
          TextSpan(
              text: '.',
              style: TextStyle(color: Theme.of(context).colorScheme.primary))
        ]),
        semanticsLabel: 'Knect',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            letterSpacing: -size * .05,
            height: 1.1,
            color: Theme.of(context).colorScheme.onSurface),
      );
}
