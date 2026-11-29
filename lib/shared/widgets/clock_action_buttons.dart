import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ClockActionButtons extends StatelessWidget {
  const ClockActionButtons({
    required this.keyPrefix,
    required this.canClockIn,
    required this.canClockOut,
    required this.onClockIn,
    required this.onClockOut,
    super.key,
  });

  final String keyPrefix;
  final bool canClockIn;
  final bool canClockOut;
  final VoidCallback onClockIn;
  final VoidCallback onClockOut;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // The action the employee can take now is the filled primary button; the
    // other one stays visible but quiet so the pair keeps its layout.
    Widget button(bool clockIn) {
      final enabled = clockIn ? canClockIn : canClockOut;
      final key = Key('$keyPrefix.${clockIn ? 'clockIn' : 'clockOut'}');
      final label = Text(clockIn ? 'Clock In' : 'Clock Out');
      Widget icon(Color color) => SvgPicture.asset(
            'assets/icons/${clockIn ? 'clock_in' : 'clock_out'}.svg',
            width: 20,
            height: 20,
            excludeFromSemantics: true,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          );
      const size = Size(0, 52);
      const padding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);
      if (enabled) {
        return FilledButton.icon(
          key: key,
          onPressed: clockIn ? onClockIn : onClockOut,
          style: FilledButton.styleFrom(minimumSize: size, padding: padding),
          icon: icon(colors.onPrimary),
          label: label,
        );
      }
      return OutlinedButton.icon(
        key: key,
        onPressed: null,
        style: OutlinedButton.styleFrom(
          minimumSize: size,
          padding: padding,
          disabledForegroundColor: colors.onSurfaceVariant,
          backgroundColor: colors.surfaceContainer,
          side: BorderSide.none,
        ),
        icon: icon(colors.onSurfaceVariant.withValues(alpha: .7)),
        label: label,
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(16) > 20) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              button(true),
              const SizedBox(height: 8),
              button(false),
            ]);
      }
      return Row(children: [
        Expanded(child: button(true)),
        const SizedBox(width: 12),
        Expanded(child: button(false)),
      ]);
    });
  }
}
