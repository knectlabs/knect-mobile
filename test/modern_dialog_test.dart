import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/shared/widgets/knect_dialog.dart';
import 'package:knect_mobile/shared/widgets/knect_bottom_sheet.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
        'confirmation works on narrow screen with large text dark=$dark',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      bool? result;
      await tester.pumpWidget(MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async {
                        result = await showKnectDialog(context,
                            title: 'Cancel request?',
                            message:
                                'This pending request will be cancelled. Your attendance record stays unchanged.',
                            primaryLabel: 'Cancel request',
                            secondaryLabel: 'Keep request',
                            tone: KnectDialogTone.danger,
                            icon: Icons.info_outline);
                      },
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('dialog.secondary')));
      await tester.tap(find.byKey(const Key('dialog.secondary')));
      await tester.pumpAndSettle();
      expect(result, false);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('dialog.primary')));
      await tester.tap(find.byKey(const Key('dialog.primary')));
      await tester.pumpAndSettle();
      expect(result, true);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('sheet preserves access to action with keyboard open',
      (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showKnectBottomSheet(context,
                        title: 'Reject request',
                        action: FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Confirm rejection')),
                        child: const TextField(
                            maxLines: 3,
                            decoration: InputDecoration(labelText: 'Reason'))),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm rejection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
