import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/shared/widgets/knect_date_picker.dart';

void main() {
  testWidgets('period picker selects month and year without a day range',
      (tester) async {
    DateTime? result;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await showKnectMonthPicker(context,
                          initial: DateTime(2026, 11),
                          first: DateTime(2025),
                          last: DateTime(2027, 12));
                    },
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Select period'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous year'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar.month.2025-6')));
    await tester.pump();
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(result, DateTime(2025, 6));
    expect(tester.takeException(), isNull);
  });
}
