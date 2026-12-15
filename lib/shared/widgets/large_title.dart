import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';

/// Top-level page title matching Knect.html `h1` (28px DM Sans bold, -1.15 tracking).
class LargeTitle extends StatelessWidget {
  const LargeTitle(
    this.title, {
    this.action,
    this.trailingText,
    this.subtitle,
    super.key,
  });

  final String title;
  final Widget? action;

  /// Muted text after the title, e.g. a count.
  final String? trailingText;

  /// Optional short subtitle below the title.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayStyle = theme.textTheme.headlineMedium?.copyWith(
      fontFamily: KnectTypography.fontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.15,
      height: 1.2,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: displayStyle,
                      ),
                    ),
                    if (trailingText != null) ...[
                      const SizedBox(width: 10),
                      Text(
                        trailingText!,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}
