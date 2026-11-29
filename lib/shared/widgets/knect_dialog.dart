import 'package:flutter/material.dart';

enum KnectDialogTone { info, success, warning, danger }

Future<bool?> showKnectDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String primaryLabel,
  String? secondaryLabel,
  IconData? icon,
  KnectDialogTone tone = KnectDialogTone.info,
  bool barrierDismissible = true,
}) =>
    showDialog<bool>(
        context: context,
        barrierDismissible: barrierDismissible,
        builder: (_) => KnectDialog(
            title: title,
            message: message,
            primaryLabel: primaryLabel,
            secondaryLabel: secondaryLabel,
            icon: icon,
            tone: tone));

class KnectDialog extends StatelessWidget {
  const KnectDialog(
      {required this.title,
      required this.message,
      required this.primaryLabel,
      this.secondaryLabel,
      this.icon,
      this.tone = KnectDialogTone.info,
      super.key});
  final String title;
  final String message;
  final String primaryLabel;
  final String? secondaryLabel;
  final IconData? icon;
  final KnectDialogTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final danger = tone == KnectDialogTone.danger;
    return Dialog(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (icon != null) ...[
                            Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(icon,
                                    size: 24,
                                    color: danger
                                        ? colors.error
                                        : colors.onSurfaceVariant)),
                            const SizedBox(width: 12)
                          ],
                          Expanded(
                              child: Text(title,
                                  style: theme.textTheme.titleLarge)),
                        ]),
                    const SizedBox(height: 12),
                    Text(message,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: colors.onSurfaceVariant)),
                    const SizedBox(height: 24),
                    OverflowBar(
                        alignment: MainAxisAlignment.end,
                        spacing: 12,
                        overflowSpacing: 12,
                        children: [
                          if (secondaryLabel != null)
                            TextButton(
                                key: const Key('dialog.secondary'),
                                onPressed: () => Navigator.pop(context, false),
                                child: Text(secondaryLabel!)),
                          FilledButton(
                              key: const Key('dialog.primary'),
                              style: danger
                                  ? FilledButton.styleFrom(
                                      backgroundColor: colors.error,
                                      foregroundColor: colors.onError)
                                  : null,
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(primaryLabel)),
                        ]),
                  ]),
            )));
  }
}
