import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';

/// Circle with up to two initials matching Knect.html `.avatar`.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    required this.name,
    this.radius = 20,
    this.onBrand = false,
    this.tint,
    this.foregroundOverride,
    this.backgroundOverride,
    super.key,
  });

  final String name;
  final double radius;

  /// White translucent circle with accent initials when placed on a SkyHeroCard.
  final bool onBrand;
  final KnectTint? tint;
  final Color? foregroundOverride;
  final Color? backgroundOverride;

  static String initialsOf(String name) => name
      .split(RegExp(r'[\s@.]'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final bg = backgroundOverride ??
        (onBrand
            ? const Color(0xEBFFFFFF)
            : tint != null
                ? (light
                    ? tint!.background
                    : tint!.foreground.withValues(alpha: 0.24))
                : (light
                    ? KnectColors.avatarBg
                    : Theme.of(context).colorScheme.primaryContainer));
    final fg = foregroundOverride ??
        (onBrand
            ? KnectColors.primary
            : tint != null
                ? (light
                    ? tint!.foreground
                    : Color.lerp(tint!.foreground, Colors.white, 0.45)!)
                : (light
                    ? KnectColors.avatarFg
                    : Theme.of(context).colorScheme.onPrimaryContainer));

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        boxShadow: onBrand
            ? const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontFamily: KnectTypography.fontFamily,
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.72,
          height: 1.0,
        ),
      ),
    );
  }
}
