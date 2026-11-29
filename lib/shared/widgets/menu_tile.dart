import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';
import 'knect_feature_icon.dart';

/// Row inside a [MenuGroup]: tinted icon, label, optional subtitle, chevron.
class MenuTile extends StatelessWidget {
  const MenuTile(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.subtitle,
      this.trailing,
      this.showChevron = true,
      this.destructive = false,
      super.key});
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  /// Renders the row in the error colour (e.g. Sign out).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = destructive ? colors.error : colors.primary;
    return ListTile(
      minTileHeight: 60,
      leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: destructive
                  ? colors.errorContainer.withValues(alpha: .6)
                  : colors.primaryContainer,
              borderRadius: BorderRadius.circular(KnectRadius.control)),
          child: destructive
              ? Icon(icon, size: 20, color: tint)
              : KnectFeatureIcon(icon: icon, size: 22, color: tint)),
      title: Text(label,
          style: TextStyle(
              color: destructive ? colors.error : colors.onSurface,
              fontWeight: FontWeight.w500)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ??
          (showChevron && !destructive
              ? Icon(Icons.chevron_right, color: colors.onSurfaceVariant)
              : null),
      onTap: onTap,
    );
  }
}

/// Groups [MenuTile]s on one rounded surface with inset dividers and an
/// optional section label above it.
class MenuGroup extends StatelessWidget {
  const MenuGroup({required this.children, this.title, super.key});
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
              if (i > 0) const Divider(indent: 72),
              children[i],
            ],
          ]),
        ),
      ],
    );
  }
}
