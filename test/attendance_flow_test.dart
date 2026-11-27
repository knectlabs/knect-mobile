import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';

void main() {
  final office = AttendanceOffice.fromJson({
    'name': 'Office',
    'latitude': -6.2,
    'longitude': 106.8,
    'radiusMeters': 100
  });
  testWidgets('outside attendance requires notes for manager approval',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
            body: ClockOutsideLocationSheet(
                action: ClockAction.clockIn,
                distance: 300,
                office: office,
                policy: 'ALLOW_WITH_APPROVAL'))));
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Continue Clock In'))
            .onPressed,
        isNull);
    await tester.enterText(
        find.byKey(const Key('clock.outsideNote')), 'Client meeting');
    await tester.pump();
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Continue Clock In'))
            .onPressed,
        isNotNull);
    expect(find.textContaining('manager approval'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('blocked outside attendance only allows location recheck',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body: ClockOutsideLocationSheet(
                action: ClockAction.clockOut,
                distance: 300,
                office: office,
                policy: 'BLOCK'))));
    expect(find.text('Continue Clock Out'), findsNothing);
    expect(find.text('Recheck location'), findsOneWidget);
    expect(find.byKey(const Key('clock.outsideNote')), findsNothing);
  });
  testWidgets('clock result identifies success and exposes attendance history',
      (tester) async {
    final record = AttendanceRecord.fromJson({
      'id': 'record',
      'employee': {'id': 'employee'},
      'date': '2026-11-27',
      'timezone': 'Asia/Jakarta',
      'status': 'PRESENT',
      'clockInAt': '2026-11-27T01:00:00Z',
      'anomalies': []
    });
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: ClockResultScreen(action: ClockAction.clockIn, record: record)));
    expect(find.text('You are clocked in'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
    expect(find.text('View attendance log'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
