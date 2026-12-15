import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';

/// Knect wordmark matching Knect.html `.logo` (30px DM Sans bold, -2.4 tracking)
/// and `.sp-logo` (64px DM Sans bold, -4.5 tracking, mint dot on dark hero).
class KnectWordmark extends StatelessWidget {
  const KnectWordmark({
    this.size = 30,
    this.color,
    this.dotColor,
    this.shadows,
    super.key,
  });

  final double size;
  final Color? color;
  final Color? dotColor;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final baseColor = color ?? colors.onSurface;
    final accentDot = dotColor ?? colors.primary;
    // Matches -2.4px at 30px and -4.5px at 64px (~ -0.075 * size)
    final tracking = size >= 56 ? -4.5 : -size * 0.08;
    return Text.rich(
      TextSpan(
        text: 'knect',
        children: [
          TextSpan(
            text: '.',
            style: TextStyle(color: accentDot),
          ),
        ],
      ),
      semanticsLabel: 'Knect',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: KnectTypography.fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: tracking,
        height: 1.0,
        color: baseColor,
        shadows: shadows,
      ),
    );
  }
}
