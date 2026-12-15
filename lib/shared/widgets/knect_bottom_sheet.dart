import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';
import 'knect_surface.dart';

Future<T?> showKnectBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  Widget? action,
  String? subtitle,
  EdgeInsetsGeometry contentPadding =
      const EdgeInsets.fromLTRB(KnectSpacing.xl, 0, KnectSpacing.xl, 26),
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: const Color(0x70111737),
      builder: (_) => KnectBottomSheet(
        title: title,
        subtitle: subtitle,
        action: action,
        contentPadding: contentPadding,
        child: child,
      ),
    );

/// Modal sheet body matching Knect.html `.sheet` (bg #f6f7fc, radius 28px,
/// h2 21px bold title + 40x40 white circular close button).
class KnectBottomSheet extends StatelessWidget {
  const KnectBottomSheet({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    this.contentPadding =
        const EdgeInsets.fromLTRB(KnectSpacing.xl, 0, KnectSpacing.xl, 26),
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .92,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 14),
                child: Row(
                  crossAxisAlignment: subtitle == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: subtitle == null ? 0 : 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.headlineSmall,
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                subtitle!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    KnectRoundButton(
                      tooltip: 'Close',
                      onTap: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: contentPadding,
                  child: child,
                ),
              ),
              if (action != null) StickyBottomAction(child: action!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-pinned primary action area matching Knect.html `.foot`.
class StickyBottomAction extends StatelessWidget {
  const StickyBottomAction({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: colors.outlineVariant, width: 1),
        ),
        boxShadow: light ? KnectColors.navShadow : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 14, 19, 16),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
