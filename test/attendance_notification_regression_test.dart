import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/async/async_value.dart';
import 'package:knect_mobile/features/approvals/data/approvals_repository.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/requests/data/requests_repository.dart';
import 'package:knect_mobile/features/requests/presentation/requests_screen.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';

class _Approvals implements ApprovalsRepository {
  int calls = 0;
  @override
  Future<Approval> get(String id) async {
    calls++;
    expect(id, 'approval-id');
    return Approval.fromJson({
      'id': id,
      'targetType': 'ATTENDANCE_LOCATION',
      'status': 'APPROVED',
      'requester': {'name': 'QA Employee'},
      'summary': {
        'title': 'Outside location clock-in',
        'subtitle': '2026-11-30',
        'reason': 'Working from home',
      },
      'steps': [
        {'comment': 'Approved by manager'}
      ],
      'createdAt': '2026-11-30T01:00:00Z',
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Attendance implements AttendanceRepository {
  bool pending = true;
  int calls = 0;
  @override
  Future<TodaySchedule> today() async {
    calls++;
    return TodaySchedule.fromJson({
      'date': '2026-11-30',
      'timezone': 'Asia/Jakarta',
      'status': 'NOT_SCHEDULED',
      if (pending)
        'pendingClockIn': {
          'id': 'pending-id',
          'action': 'CLOCK_IN',
          'date': '2026-11-30',
          'occurredAt': '2026-11-30T01:00:00Z',
          'note': 'Working from home',
        },
    });
  }

  @override
  Future<AttendanceRecord?> todayRecord() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('location notification opens authorized approval detail',
      (tester) async {
    final approvals = _Approvals();
    await tester.pumpWidget(RepositoryProvider<ApprovalsRepository>.value(
      value: approvals,
      child: const MaterialApp(
          home: RequestTargetScreen(
              target: RequestTarget(
        type: 'ATTENDANCE_LOCATION',
        id: 'location-id',
        approvalId: 'approval-id',
      ))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Outside location clock-in'), findsOneWidget);
    expect(find.text('Working from home'), findsOneWidget);
    expect(find.text('Approved by manager'), findsOneWidget);
    expect(find.text('Something went wrong. Try again.'), findsNothing);
    expect(approvals.calls, 1);
  });

  test('approval update removes cached pending state and cancels listener',
      () async {
    final repo = _Attendance();
    final updates = StreamController<void>.broadcast();
    final cubit = TodayCubit(repo, updates: updates.stream);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.valueOrPrevious?.schedule.pendingClockIn, isNotNull);
    repo.pending = false;
    updates.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.valueOrPrevious?.schedule.pendingClockIn, isNull);
    expect(repo.calls, 2);
    final closed = cubit.close();
    await Future<void>.delayed(Duration.zero);
    await closed;
    updates.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(repo.calls, 2);
    final done = updates.close();
    await Future<void>.delayed(Duration.zero);
    await done;
  });
}
