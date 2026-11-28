import 'package:flutter/material.dart';
import '../../core/theme/knect_tokens.dart';

Future<T?> showKnectBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  Widget? action,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.all(KnectSpacing.lg),
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => KnectBottomSheet(
          title: title,
          action: action,
          contentPadding: contentPadding,
          child: child),
    );

class KnectBottomSheet extends StatelessWidget {
  const KnectBottomSheet(
      {required this.title,
      required this.child,
      this.action,
      this.contentPadding = const EdgeInsets.all(KnectSpacing.lg),
      super.key});
  final String title;
  final Widget child;
  final Widget? action;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .85),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                  padding: const EdgeInsets.only(left: 16, right: 4),
                  child: Row(children: [
                    Expanded(
                        child: Text(title,
                            style: Theme.of(context).textTheme.titleMedium)),
                    IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close)),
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

class StickyBottomAction extends StatelessWidget {
  const StickyBottomAction({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(KnectSpacing.lg),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            border: Border(
                top: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant))),
        child: child,
      ));
}
