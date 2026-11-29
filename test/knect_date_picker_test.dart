import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/shared/widgets/knect_date_picker.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    for (final brightness in Brightness.values) {
      testWidgets('shared date sheet at $width / $brightness', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        DateTime? selected;
        await tester.pumpWidget(MaterialApp(
          theme:
              brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                        onPressed: () async {
                          selected = await showKnectDatePicker(
                            context,
                            initial: DateTime(2026, 10, 1),
                            first: DateTime(2026, 11, 10, 15),
                            last: DateTime(2026, 11, 20, 9),
                          );
                        },
                        child: const Text('Open date'),
                      ))),
        ));
        await tester.tap(find.text('Open date'));
        await tester.pumpAndSettle();
        expect(find.text('Select date'), findsOneWidget);
        expect(find.byType(DatePickerDialog), findsNothing);
        final calendar =
            tester.widget<CalendarDatePicker>(find.byType(CalendarDatePicker));
        expect(calendar.initialDate, DateTime(2026, 11, 10));
        expect(calendar.firstDate, DateTime(2026, 11, 10));
        expect(calendar.lastDate, DateTime(2026, 11, 20));
        await tester.tap(find.text('15'));
        await tester.pumpAndSettle();
        expect(selected, isNull);
        expect(find.byType(CalendarDatePicker), findsOneWidget);
        await tester.tap(find.text('Submit'));
        await tester.pumpAndSettle();
        expect(selected, DateTime(2026, 11, 15));
        expect(find.byType(CalendarDatePicker), findsNothing);
        await tester.tap(find.text('Open date'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(selected, isNull);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
