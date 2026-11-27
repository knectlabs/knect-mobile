import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(
      {required this.title,
      this.actionLabel = 'View all',
      this.onAction,
      super.key});
  final String title;
  final String actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        if (onAction != null)
          Flexible(
              flex: 2,
              child: TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel, textAlign: TextAlign.end))),
      ]);
}
