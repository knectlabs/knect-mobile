import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/notifications/presentation/foreground_banner.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
        'banner supports 320dp, large text and accessible navigation in ${dark ? 'dark' : 'light'} theme',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ForegroundNotificationOverlayController();
      await tester.pumpWidget(MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            accessibleNavigation: true,
          ),
          child: child!,
        ),
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () => controller.show(
                          Overlay.of(context),
                          ForegroundBannerItem(
                            dedupeKey: 'accessible',
                            title: 'Leave request approved',
                            body:
                                'Your request has been reviewed by your manager.',
                            onTap: () {},
                          )),
                      child: const Text('Show'),
                    ))),
      ));
      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('Leave request approved'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final close = find.byKey(const Key('foregroundBanner.close'));
      expect(tester.getSize(close).width, greaterThanOrEqualTo(48));
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.text('Leave request approved'), findsNothing);
      controller.clearAll();
    });
  }

  testWidgets(
      'ForegroundNotificationOverlayController renders banner at top, deduplicates, and clears on logout',
      (tester) async {
    final controller = ForegroundNotificationOverlayController(
      displayDuration: const Duration(seconds: 10),
    );
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  final overlay = Overlay.of(context, rootOverlay: true);
                  controller.show(
                    overlay,
                    ForegroundBannerItem(
                      dedupeKey: 'n-1',
                      title: 'Leave Approved',
                      body: 'Your annual leave was approved.',
                      onTap: () => tapped++,
                    ),
                  );
                  // Duplicate with same key should be ignored.
                  controller.show(
                    overlay,
                    ForegroundBannerItem(
                      dedupeKey: 'n-1',
                      title: 'Leave Approved Duplicate',
                      body: 'Should not appear',
                      onTap: () => tapped++,
                    ),
                  );
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump();

    expect(find.text('Leave Approved'), findsOneWidget);
    expect(find.text('Leave Approved Duplicate'), findsNothing);

    // Banner must be near the top of the screen, not the bottom.
    final top = tester.getTopLeft(find.text('Leave Approved')).dy;
    expect(top, lessThan(200));

    await tester.tap(find.text('Leave Approved'));
    await tester.pump();
    expect(tapped, 1);
    expect(find.text('Leave Approved'), findsNothing);

    // Re-trigger with new key and clearAll() (e.g. logout).
    await tester.tap(find.text('Trigger'));
    await tester.pump();
    controller.clearAll();
    await tester.pump();
    expect(find.text('Leave Approved'), findsNothing);
  });
}
