import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/shared/widgets/knect_date_picker.dart';

void main() {
  Future<void> open(
      WidgetTester tester, ValueChanged<DateTimeRange?> receive) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async => receive(
                        await showKnectDateRangePicker(context,
                            initial: DateTimeRange(
                                start: DateTime(2026, 11, 10),
                                end: DateTime(2026, 11, 12)),
                            first: DateTime(2026, 11, 10),
                            last: DateTime(2026, 12, 20))),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder day(String value) => find.byKey(ValueKey('calendar.day.$value'));
  testWidgets('range taps across months apply inclusive endpoints',
      (tester) async {
    DateTimeRange? result;
    await open(tester, (value) => result = value);
    expect(tester.widget<InkWell>(day('2026-11-09')).onTap, isNull);
    await tester.tap(day('2026-11-28'));
    await tester.pump();
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
            .onPressed,
        isNull);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(day('2026-12-05'));
    await tester.pump();
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(
        result,
        DateTimeRange(
            start: DateTime(2026, 11, 28), end: DateTime(2026, 12, 5)));
    expect(tester.takeException(), isNull);
  });
  testWidgets('dragging backwards selects the normalized range',
      (tester) async {
    DateTimeRange? result;
    await open(tester, (value) => result = value);
    final start = tester.getCenter(day('2026-11-20')),
        end = tester.getCenter(day('2026-11-10'));
    await tester.dragFrom(start, end - start);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(
        result,
        DateTimeRange(
            start: DateTime(2026, 11, 10), end: DateTime(2026, 11, 20)));
    expect(tester.takeException(), isNull);
  });
  testWidgets('closing a range does not submit pending dates', (tester) async {
    var called = false;
    DateTimeRange? result;
    await open(tester, (value) {
      called = true;
      result = value;
    });
    await tester.tap(day('2026-11-15'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(called, true);
    expect(result, isNull);
  });
}
