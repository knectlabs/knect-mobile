import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';

void main() {
  final start = DateTime.utc(2026, 11, 28, 2);
  final end = DateTime.utc(2026, 11, 28, 10);
  final schedule = TodaySchedule.fromJson({
    'date': '2026-11-28',
    'timezone': 'Asia/Jakarta',
    'status': 'SCHEDULED',
    'startsAt': start.toIso8601String(),
    'endsAt': end.toIso8601String(),
    'clockInOpensAt':
        start.subtract(const Duration(hours: 1)).toIso8601String(),
    'clockInClosesAt': start.add(const Duration(hours: 2)).toIso8601String(),
    'clockOutOpensAt': end.subtract(const Duration(hours: 1)).toIso8601String(),
    'clockOutClosesAt': end.add(const Duration(hours: 4)).toIso8601String(),
  });
  final record = AttendanceRecord.fromJson({
    'id': 'record',
    'employee': {'id': 'employee'},
    'date': '2026-11-28',
    'timezone': 'Asia/Jakarta',
    'status': 'PRESENT',
    'clockInAt': start.toIso8601String(),
    'anomalies': <Object>[],
  });
  test('early clock-in is allowed inside configured window', () {
    expect(
        TodayStatus(schedule, null)
            .next(start.subtract(const Duration(minutes: 30)))
            .action,
        ClockAction.clockIn);
  });
  test('clock-in outside window has an explanation and no action', () {
    final today = TodayStatus(schedule, null);
    expect(today.next(start.subtract(const Duration(hours: 2))).label,
        contains('opens at'));
    expect(today.next(start.subtract(const Duration(hours: 2))).action, isNull);
    expect(today.next(start.add(const Duration(hours: 3))).label,
        contains('closed'));
  });
  test('early clock-out is allowed before clock-out opening time', () {
    expect(
        TodayStatus(schedule, record)
            .next(start.add(const Duration(hours: 1)))
            .action,
        ClockAction.clockOut);
  });
  test('clock-out needs a clock-in and stays closed after cutoff', () {
    expect(TodayStatus(schedule, null).next(start).action, ClockAction.clockIn);
    expect(
        TodayStatus(schedule, record)
            .next(end.add(const Duration(hours: 5)))
            .action,
        isNull);
  });
  test('pending clock-in disables clock-in and enables clock-out (Opsi A)', () {
    final withPendingIn = TodaySchedule.fromJson({
      'date': '2026-11-28',
      'timezone': 'Asia/Jakarta',
      'status': 'SCHEDULED',
      'startsAt': start.toIso8601String(),
      'endsAt': end.toIso8601String(),
      'clockInOpensAt':
          start.subtract(const Duration(hours: 1)).toIso8601String(),
      'clockInClosesAt': start.add(const Duration(hours: 2)).toIso8601String(),
      'clockOutOpensAt': end.subtract(const Duration(hours: 1)).toIso8601String(),
      'clockOutClosesAt': end.add(const Duration(hours: 4)).toIso8601String(),
      'pendingClockIn': {
        'id': 'req-in',
        'action': 'CLOCK_IN',
        'date': '2026-11-28',
        'occurredAt': start.toIso8601String(),
        'note': 'Client site',
        'approvalId': 'apr-in',
      },
    });
    final todayPendingIn = TodayStatus(withPendingIn, null);
    expect(todayPendingIn.needsClockIn, isFalse);
    expect(todayPendingIn.needsClockOut, isTrue);
    expect(todayPendingIn.next(start.add(const Duration(hours: 1))).action,
        ClockAction.clockOut);

    final withBothPending = TodaySchedule.fromJson({
      'date': '2026-11-28',
      'timezone': 'Asia/Jakarta',
      'status': 'SCHEDULED',
      'startsAt': start.toIso8601String(),
      'endsAt': end.toIso8601String(),
      'clockOutClosesAt': end.add(const Duration(hours: 4)).toIso8601String(),
      'pendingClockIn': {
        'id': 'req-in',
        'action': 'CLOCK_IN',
        'date': '2026-11-28',
        'occurredAt': start.toIso8601String(),
        'note': 'Client site',
      },
      'pendingClockOut': {
        'id': 'req-out',
        'action': 'CLOCK_OUT',
        'date': '2026-11-28',
        'occurredAt': end.toIso8601String(),
        'note': 'Heading home',
      },
    });
    final todayDone = TodayStatus(withBothPending, null);
    expect(todayDone.needsClockIn, isFalse);
    expect(todayDone.needsClockOut, isFalse);
    expect(todayDone.done, isTrue);
    expect(todayDone.next(end).action, isNull);
    expect(todayDone.next(end).label, 'Clock-out pending approval');
  });
  for (final early in [true, false]) {
    testWidgets(
        'early-out warning visible=$early without blocking confirmation',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var confirmed = false;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
              body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              EarlyClockOutNotice(
                  endsAt: end,
                  now: early ? end.subtract(const Duration(minutes: 30)) : end,
                  timezone: 'Asia/Jakarta'),
              FilledButton(
                  onPressed: () => confirmed = true,
                  child: const Text('Continue')),
            ]),
          ))));
      expect(find.byKey(const Key('clock.earlyOutNotice')),
          early ? findsOneWidget : findsNothing);
      if (early) {
        expect(find.textContaining('early leave (30 min)'), findsOneWidget);
      }
      await tester.tap(find.text('Continue'));
      expect(confirmed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
