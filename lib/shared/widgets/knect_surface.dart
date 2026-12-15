import 'package:flutter/material.dart';

import '../../core/theme/knect_tokens.dart';

/// Page background matching Knect.html:
/// `#f6f7fc` base + top lavender fade (`#efefff` -> transparent over 225px).
class KnectPageBackground extends StatelessWidget {
  const KnectPageBackground({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 225,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? const [Color(0x285545DB), Color(0x005545DB)]
                        : const [KnectColors.topLavender, Color(0x00EFEFFF)],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// White card matching Knect.html `.card` (radius 21px + soft shadow).
class KnectCard extends StatelessWidget {
  const KnectCard({
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.tint,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final KnectTint? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    final bg = tint != null
        ? (light
            ? tint!.background
            : tint!.foreground.withValues(alpha: 0.16))
        : theme.colorScheme.surfaceContainerLowest;
    final radius = BorderRadius.circular(KnectRadius.card);
    Widget content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;
    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: content,
        ),
      );
    }
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: light
            ? null
            : Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: light ? KnectColors.cardShadow : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

/// Status or category pill matching Knect.html `.chip`.
class KnectChip extends StatelessWidget {
  const KnectChip({
    required this.label,
    this.tint = KnectTint.purple,
    this.icon,
    super.key,
  });

  final String label;
  final KnectTint tint;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final bg = light
        ? tint.background
        : tint.foreground.withValues(alpha: 0.22);
    final fg = light ? tint.foreground : Color.lerp(tint.foreground, Colors.white, 0.45)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(KnectRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            icon!,
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 40x40 circular white button matching Knect.html `.round`.
class KnectRoundButton extends StatelessWidget {
  const KnectRoundButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.badgeCount = 0,
    super.key,
  });

  final Widget icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    Widget button = Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: light
                ? null
                : Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: light
                ? const [
                    BoxShadow(
                      color: Color(0x0A161F40),
                      blurRadius: 6,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: icon,
        ),
      ),
    );
    if (badgeCount > 0) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            right: -1,
            top: -2,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: KnectColors.badgeRed,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.colorScheme.surfaceContainerLowest,
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Top bar matching Knect.html `.top` (40x40 back button, centered bold 18px title, optional trailing).
class KnectTopBar extends StatelessWidget {
  const KnectTopBar({
    required this.title,
    this.onBack,
    this.trailing,
    this.showBack = true,
    super.key,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(19, 12, 19, 14),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            if (showBack)
              KnectRoundButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: onBack ?? () => Navigator.maybePop(context),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface,
                ),
              )
            else
              const SizedBox(width: 40),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (trailing != null)
              trailing!
            else
              const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

/// Pill segmented tab control matching Knect.html `.tabs` (`#e6e8f3` track, white active pill `#5545db`).
class KnectPillTabs extends StatelessWidget {
  const KnectPillTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: light ? KnectColors.tabsTrack : theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(KnectRadius.control),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? theme.colorScheme.surfaceContainerLowest
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(KnectRadius.tabItem),
                    boxShadow: i == selectedIndex && light
                        ? const [
                            BoxShadow(
                              color: Color(0x1221254B),
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: KnectTypography.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: i == selectedIndex
                          ? theme.colorScheme.primary
                          : (light
                              ? KnectColors.tabsInactiveText
                              : theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Section header matching Knect.html `.section` (17px bold h3 + optional 13px bold purple action link).
class KnectSectionHeader extends StatelessWidget {
  const KnectSectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: const Size(44, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tinted info callout matching Knect.html `info(s, c)`.
class KnectInfoBanner extends StatelessWidget {
  const KnectInfoBanner({
    required this.message,
    this.tint = KnectTint.purple,
    this.icon = Icons.info_outline_rounded,
    super.key,
  });

  final String message;
  final KnectTint tint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final bg = light
        ? tint.background
        : tint.foreground.withValues(alpha: 0.18);
    final fg = light
        ? tint.foreground
        : Color.lerp(tint.foreground, Colors.white, 0.45)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(KnectRadius.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
