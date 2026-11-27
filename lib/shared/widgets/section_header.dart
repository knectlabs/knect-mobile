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
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => Row(children: [
            Expanded(
                child:
                    Text(title, style: Theme.of(context).textTheme.titleLarge)),
            if (onAction != null)
              ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: constraints.maxWidth * .45),
                  child: TextButton(
                      onPressed: onAction,
                      child: Text(actionLabel, textAlign: TextAlign.end))),
          ]));
}
