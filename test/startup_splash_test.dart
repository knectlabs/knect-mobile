import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/shared/widgets/startup_splash.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';

void main() {
  testWidgets('startup waits for session exactly once', (tester) async {
    final session = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: StartupSplash(
            initialize: () {
              calls++;
              return session.future;
            },
            child: const Text('Ready'))));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Ready'), findsNothing);
    session.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'reduced motion shows final artwork and startup errors cannot trap the app',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StartupSplash(
                initialize: () async => throw StateError('unavailable'),
                child: const Text('Login')))));
    final artwork = tester.widget<SplashArtwork>(find.byType(SplashArtwork));
    expect(artwork.milliseconds, 2000);
    expect(artwork.dark, isTrue);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('ready session is not delayed for the splash animation',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: StartupSplash(
            initialize: () async {}, child: const Text('Ready immediately'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Ready immediately'), findsOneWidget);
    expect(find.byType(SplashArtwork), findsNothing);
  });
  testWidgets('startup timeout releases the screen', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: StartupSplash(
            initialize: () => Completer<void>().future,
            child: const Text('Login'))));
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
