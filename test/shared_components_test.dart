import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/shared/widgets/knect_bottom_sheet.dart';
import 'package:knect_mobile/shared/widgets/menu_tile.dart';
import 'package:knect_mobile/shared/widgets/section_header.dart';
import 'package:knect_mobile/shared/widgets/skeleton_box.dart';
import 'package:knect_mobile/shared/widgets/state_views.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    for (final dark in [false, true]) {
      testWidgets('shared components at $width, dark=$dark and enlarged text',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 844);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var taps = 0;
        await tester.pumpWidget(MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: Scaffold(
                body: Builder(
                    builder: (context) => ListView(children: [
                          SectionHeader(
                              title: 'Announcements', onAction: () => taps++),
                          MenuTile(
                              icon: Icons.history_outlined,
                              label: 'Attendance log',
                              onTap: () => taps++),
                          Wrap(spacing: 8, children: [
                            for (final status in [
                              'PENDING',
                              'APPROVED',
                              'REJECTED',
                              'CANCELLED'
                            ])
                              StatusChip.approval(status)
                          ]),
                          const SkeletonBox(height: 48),
                          const EmptyView(
                              icon: Icons.inbox_outlined,
                              title: 'No activity',
                              message: 'Your activity will appear here.'),
                          FilledButton(
                              onPressed: () => showKnectBottomSheet<void>(
                                  context,
                                  title: 'All menus',
                                  child: const Text('Choose a menu'),
                                  action: FilledButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Done'))),
                              child: const Text('Open sheet')),
                        ])))));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View all'));
        await tester.tap(find.text('Attendance log'));
        expect(taps, 2);
        await tester.ensureVisible(find.text('Open sheet'));
        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();
        expect(find.text('All menus'), findsOneWidget);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('All menus'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
