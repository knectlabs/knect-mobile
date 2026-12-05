import 'package:flutter/material.dart';

/// Editorial left-aligned page title used by top-level tabs, matching Home's
/// Newsreader display hierarchy.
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
      fontFamily: 'Newsreader',
      fontSize: 30,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.4,
      height: 1.15,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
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
