import 'package:flutter/material.dart';

/// One labelled value in a [DetailGroup]: muted label above, value below.
class DetailRow extends StatelessWidget {
  const DetailRow(
      {required this.label,
      required this.value,
      this.icon,
      this.trailing,
      this.emptyText = 'Not set',
      super.key});

  final String label;
  final String? value;
  final IconData? icon;
  final Widget? trailing;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final empty = value == null || value!.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon,
                  size: 20, color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(empty ? emptyText : value!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color:
                            empty ? theme.colorScheme.onSurfaceVariant : null)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// A rounded surface holding [DetailRow]s with hairline dividers and an
/// optional uppercase section label.
class DetailGroup extends StatelessWidget {
  const DetailGroup({required this.children, this.title, super.key});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(title!,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        Card(
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              children[i],
            ],
          ]),
        ),
      ],
    );
  }
}
