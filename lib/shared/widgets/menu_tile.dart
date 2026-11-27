import 'package:flutter/material.dart';
import 'knect_feature_icon.dart';

class MenuTile extends StatelessWidget {
  const MenuTile(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.subtitle,
      this.trailing,
      this.showChevron = true,
      super.key});
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  @override
  Widget build(BuildContext context) => ListTile(
        tileColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8)),
            child: KnectFeatureIcon(icon: icon)),
        title: Text(label),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing:
            trailing ?? (showChevron ? const Icon(Icons.chevron_right) : null),
        onTap: onTap,
      );
}
