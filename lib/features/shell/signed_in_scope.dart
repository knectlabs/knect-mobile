import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/async/async_value.dart';
import '../../core/time/format.dart';
import '../attendance/data/attendance_repository.dart';
import '../employee/data/directory_repository.dart';
import '../employee/data/employee_repository.dart';
import '../notifications/data/notifications_repository.dart';
import '../requests/application/requests_cubit.dart';
import '../requests/data/requests_repository.dart';

/// Today's schedule plus the attendance record, shared by Home and Attendance.
class TodayStatus {
  const TodayStatus(this.schedule, this.record);

  final TodaySchedule schedule;
  final AttendanceRecord? record;

  bool get hasClockIn =>
      record?.clockInAt != null || schedule.pendingClockIn != null;
  bool get hasClockOut =>
      record?.clockOutAt != null || schedule.pendingClockOut != null;
  bool get needsClockIn => schedule.scheduled && !hasClockIn;
  bool get needsClockOut => hasClockIn && !hasClockOut;
  bool get done => hasClockOut;

  /// Whether [now] is inside the window for the pending action. The API
  /// enforces the same windows; this only avoids offering a doomed action.
  WindowState window(DateTime now) {
    final (opens, closes) = needsClockOut
        ? (schedule.clockOutOpensAt, schedule.clockOutClosesAt)
        : (schedule.clockInOpensAt, schedule.clockInClosesAt);
    if (opens != null && now.isBefore(opens)) return WindowState.notOpen;
    if (closes != null && now.isAfter(closes)) return WindowState.closed;
    return WindowState.open;
  }

  /// The clock action available at [now] (null when none) and its label.
  ({ClockAction? action, String label}) next(DateTime now) {
    final tz = schedule.timezone;
    final pending = needsClockOut
        ? ClockAction.clockOut
        : needsClockIn
            ? ClockAction.clockIn
            : null;
    final state = window(now);
    // Clock-out before its window is allowed (recorded as early leave);
    // after either window closes the API only accepts a correction.
    final blocked = state == WindowState.closed ||
        (pending == ClockAction.clockIn && state == WindowState.notOpen);
    final action = blocked ? null : pending;
    final label = switch (action) {
      ClockAction.clockIn => 'Clock in',
      ClockAction.clockOut => 'Clock out',
      null
          when pending == ClockAction.clockIn && state == WindowState.notOpen =>
        'Clock-in opens at ${Clock.hm(schedule.clockInOpensAt!, tz)}',
      null when pending == ClockAction.clockIn =>
        'Clock-in closed · request a correction',
      null when pending == ClockAction.clockOut =>
        'Clock-out closed · request a correction',
      null when done && schedule.pendingClockOut != null =>
        'Clock-out pending approval',
      null => done ? 'Done for today' : 'Nothing to record',
    };
    return (action: action, label: label);
  }
}

class ProfileCubit extends LoadCubit<EmployeeProfile?> {
  ProfileCubit(EmployeeRepository repository) : super(repository.me);
}

class TodayCubit extends LoadCubit<TodayStatus> with WidgetsBindingObserver {
  StreamSubscription<void>? _notificationUpdates;
  late final Timer _availabilityTimer;
  ({ClockAction? action, String label})? _lastAvailability;

  TodayCubit(AttendanceRepository repository, {Stream<void>? updates})
      : super(() async {
          final results = await Future.wait<Object?>([
            repository.today(),
            repository.todayRecord(),
          ]);
          return TodayStatus(
            results[0]! as TodaySchedule,
            results[1] as AttendanceRecord?,
          );
        }) {
    WidgetsBinding.instance.addObserver(this);
    _notificationUpdates = updates?.listen((_) => load());
    _availabilityTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final current = state;
      if (current is! AsyncData<TodayStatus>) return;
      final next = current.value.next(DateTime.now());
      if (next == _lastAvailability) return;
      _lastAvailability = next;
      emit(AsyncData(current.value));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isClosed) unawaited(load());
  }

  @override
  Future<void> close() async {
    _availabilityTimer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    await _notificationUpdates?.cancel();
    return super.close();
  }
}

enum WindowState { notOpen, open, closed }

/// Session-scoped state created when a user signs in and dropped on sign-out.
class SignedInScope extends StatelessWidget {
  const SignedInScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ProfileCubit(context.read<EmployeeRepository>()),
        ),
        BlocProvider(
          create: (context) => TodayCubit(context.read<AttendanceRepository>(),
              updates:
                  context.read<NotificationsRepository>().foregroundUpdates),
        ),
        BlocProvider(
          create: (context) =>
              DirectoryCubit(context.read<DirectoryRepository>()),
        ),
        BlocProvider(
          create: (context) =>
              RequestsCubit(context.read<RequestsRepository>()),
        ),
        BlocProvider(
          create: (context) =>
              UnreadCountCubit(context.read<NotificationsRepository>())
                ..refresh(),
        ),
      ],
      child: child,
    );
  }
}
