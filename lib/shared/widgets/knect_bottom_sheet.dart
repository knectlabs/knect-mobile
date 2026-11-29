import 'package:flutter/material.dart';
import '../../core/theme/knect_tokens.dart';

Future<T?> showKnectBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  Widget? action,
  String? subtitle,
  EdgeInsetsGeometry contentPadding =
      const EdgeInsets.fromLTRB(KnectSpacing.xl, 0, KnectSpacing.xl, 24),
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => KnectBottomSheet(
          title: title,
          subtitle: subtitle,
          action: action,
          contentPadding: contentPadding,
          child: child),
    );

/// Modal sheet body: drag handle (from theme), title row with a close
/// button, scrollable content and an optional pinned action.
class KnectBottomSheet extends StatelessWidget {
  const KnectBottomSheet(
      {required this.title,
      required this.child,
      this.subtitle,
      this.action,
      this.contentPadding =
          const EdgeInsets.fromLTRB(KnectSpacing.xl, 0, KnectSpacing.xl, 24),
      super.key});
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
              maxHeight: MediaQuery.sizeOf(context).height * .88),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 12),
                child: Row(
                    crossAxisAlignment: subtitle == null
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: subtitle == null ? 0 : 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: theme.textTheme.titleLarge
                                      ?.copyWith(fontSize: 19)),
                              if (subtitle != null) ...[
                                const SizedBox(height: 4),
                                Text(subtitle!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant)),
                              ],
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                          tooltip: 'Close',
                          style: IconButton.styleFrom(
                              foregroundColor:
                                  theme.colorScheme.onSurfaceVariant,
                              minimumSize: const Size(44, 44)),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 22)),
                    ])),
            Flexible(
                child: SingleChildScrollView(
                    padding: contentPadding, child: child)),
            if (action != null) StickyBottomAction(child: action!),
          ]),
        ),
      ),
    );
  }
}

/// Bottom-pinned primary action area. Uses a soft top shadow instead of a
/// hard divider.
class StickyBottomAction extends StatelessWidget {
  const StickyBottomAction({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
                alpha: colors.brightness == Brightness.light ? .06 : .3),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              KnectSpacing.xl, 12, KnectSpacing.xl, 12),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
