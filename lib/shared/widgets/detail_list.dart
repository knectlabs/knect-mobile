import 'package:flutter/material.dart';

import 'knect_duo_icon.dart';
import 'knect_surface.dart';

/// One labelled value in a [DetailGroup], matching Knect.html `.row`.
class DetailRow extends StatelessWidget {
  const DetailRow({
    required this.label,
    required this.value,
    this.icon,
    this.duoIcon,
    this.trailing,
    this.emptyText = 'Not set',
    super.key,
  });

  final String label;
  final String? value;
  final IconData? icon;
  final KnectDuoIconName? duoIcon;
  final Widget? trailing;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final empty = value == null || value!.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (duoIcon != null) ...[
            KnectDuoIcon(duoIcon!, size: 34),
            const SizedBox(width: 12),
          ] else if (icon != null) ...[
            Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empty ? emptyText : value!,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: empty
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// A rounded white card holding [DetailRow]s with 1px `#ebedf5` dividers.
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
            padding: const EdgeInsets.only(top: 6, bottom: 11),
            child: Text(title!, style: theme.textTheme.titleMedium),
          ),
        KnectCard(
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(indent: 16, endIndent: 16),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
