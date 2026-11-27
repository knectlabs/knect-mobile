import 'package:flutter/material.dart';
import 'knect_feature_icon.dart';

class MenuTile extends StatelessWidget {
  const MenuTile(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.subtitle,
      this.trailing,
      super.key});
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        leading: SizedBox(
            width: 24, height: 24, child: KnectFeatureIcon(icon: icon)),
        title: Text(label),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}
