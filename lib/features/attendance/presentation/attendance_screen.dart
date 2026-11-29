import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/clock_action_buttons.dart';
import '../../../core/async/async_value.dart';
import '../../../core/geo/distance.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../../shell/signed_in_scope.dart';
import '../data/attendance_repository.dart';
import 'clock_screen.dart';

/// Live Attendance (opened from Home): live clock, today's schedule, clock
/// buttons, and today's log.
class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TodayCubit>().state;
    final today = state.valueOrPrevious;
    final timezone = today?.schedule.timezone ??
        context
            .select((AuthCubit auth) => auth.state.user?.organization.timezone);
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: context.read<TodayCubit>().load,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  // Header extends behind the top of the schedule card.
                  Container(
                    height: 290 + MediaQuery.paddingOf(context).top,
                    decoration: BoxDecoration(color: theme.colorScheme.surface),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            SizedBox(
                              width: 56,
                              child: Navigator.canPop(context)
                                  ? BackButton(
                                      color: theme.colorScheme.onSurface)
                                  : null,
                            ),
                            Expanded(
                              child: Text(
                                'Live Attendance',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 56),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _LiveClock(timezone: timezone),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _ScheduleCard(state: state),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Attendance log',
                          style: theme.textTheme.titleMedium),
                    ),
                    TextButton(
                      key: const Key('attendance.viewLog'),
                      onPressed: () =>
                          pushPage(context, const AttendanceLogScreen()),
                      child: const Text('View log'),
                    ),
                  ],
                ),
              ),
              _TodayLog(record: today?.record),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveClock extends StatefulWidget {
  const _LiveClock({required this.timezone});

  final String? timezone;

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = Clock.toZone(_now, widget.timezone);
    return Column(
      children: [
        Text(
          Clock.hm(_now, widget.timezone),
          style: theme.textTheme.displayMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Clock.date(local),
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.state});

  final AsyncValue<TodayStatus> state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = state.valueOrPrevious;
    Widget body;
    if (today == null) {
      body = state is AsyncError<TodayStatus>
          ? Column(
              children: [
                Text(
                  "Today's schedule could not load.\n"
                  '${failureMessage((state as AsyncError<TodayStatus>).failure)}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: context.read<TodayCubit>().load,
                  child: const Text('Try again'),
                ),
              ],
            )
          : const SizedBox(
              height: 160, child: Center(child: CircularProgressIndicator()));
    } else {
      final schedule = today.schedule;
      final tz = schedule.timezone;
      final next = today.next(DateTime.now());
      final muted = theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      );
      body = Column(
        children: [
          Text('Schedule: ${Clock.date(schedule.date)}', style: muted),
          const SizedBox(height: 12),
          if (schedule.scheduled) ...[
            Text(
              schedule.shiftName ?? 'Shift',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '${Clock.hm(schedule.startsAt!, tz)} - ${Clock.hm(schedule.endsAt!, tz)}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
            if (schedule.office != null)
              Text(
                '${schedule.office!.name} · radius ${formatDistance(schedule.office!.radiusMeters)}',
                style: muted,
              ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Selfie is required to clock in and clock out',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ClockActionButtons(
              keyPrefix: 'attendance',
              canClockIn: next.action == ClockAction.clockIn,
              canClockOut: next.action == ClockAction.clockOut,
              onClockIn: () => openClock(context, ClockAction.clockIn),
              onClockOut: () => openClock(context, ClockAction.clockOut),
            ),
            if (next.action == null) ...[
              const SizedBox(height: 10),
              Text(next.label, style: muted, textAlign: TextAlign.center),
            ],
          ] else ...[
            Text(
              'No shift today',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text('Enjoy your day off.', style: muted),
          ],
        ],
      );
    }
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Padding(padding: const EdgeInsets.all(24), child: body),
    );
  }
}

class _TodayLog extends StatelessWidget {
  const _TodayLog({required this.record});

  final AttendanceRecord? record;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    if (record == null || record.clockInAt == null) {
      return const EmptyView(
        icon: Icons.history_toggle_off,
        title: 'No activity log today',
        message: 'Your clock in/clock out activity will appear here.',
      );
    }
    final tz = record.timezone;
    // Newest first.
    final rows = [
      if (record.clockOutAt != null)
        _LogRow(
          time: Clock.hm(record.clockOutAt!, tz),
          event: 'Clock Out',
          detail: [
            if (record.workMinutes != null)
              '${Clock.duration(record.workMinutes!)} worked',
            if (record.earlyLeaveMinutes > 0)
              'Left ${Clock.duration(record.earlyLeaveMinutes)} early',
            if (record.clockOutLocationValid == false) 'Outside office area',
          ].join(' · '),
          flagged: record.earlyLeaveMinutes > 0 ||
              record.clockOutLocationValid == false,
        ),
      _LogRow(
        time: Clock.hm(record.clockInAt!, tz),
        event: 'Clock In',
        detail: [
          if (record.lateMinutes > 0)
            'Late ${Clock.duration(record.lateMinutes)}',
          if (record.clockInDistanceM != null)
            '${formatDistance(record.clockInDistanceM!)} from office',
        ].join(' · '),
        flagged: record.lateMinutes > 0,
      ),
    ];
    return Column(
      children: [
        for (final row in rows) ...[
          row,
          const Divider(height: 1, indent: 20, endIndent: 20),
        ],
      ],
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.time,
    required this.event,
    required this.detail,
    this.flagged = false,
  });

  final String time;
  final String event;
  final String detail;

  /// Late, early leave, or outside the area: the time is shown in red.
  final bool flagged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              time,
              style: theme.textTheme.titleMedium?.copyWith(
                color: flagged ? theme.colorScheme.error : null,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event, style: theme.textTheme.titleMedium),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* Full log */

class _HistoryCubit extends LoadCubit<List<AttendanceRecord>> {
  _HistoryCubit(AttendanceRepository repository, DateTime month)
      : super(() => repository.history(
            limit: 100,
            from: Clock.iso(DateTime(month.year, month.month)),
            to: Clock.iso(DateTime(month.year, month.month + 1, 0))));
}

class AttendanceLogScreen extends StatefulWidget {
  const AttendanceLogScreen({super.key});
  @override
  State<AttendanceLogScreen> createState() => _AttendanceLogScreenState();
}

class _AttendanceLogScreenState extends State<AttendanceLogScreen> {
  late DateTime _month;
  @override
  void initState() {
    super.initState();
    final timezone =
        context.read<AuthCubit>().state.user?.organization.timezone;
    final today = Clock.today(timezone);
    _month = DateTime(today.year, today.month);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey(_month),
      create: (context) =>
          _HistoryCubit(context.read<AttendanceRepository>(), _month),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<_HistoryCubit>();
          return Scaffold(
            appBar: AppBar(title: const Text('Attendance log')),
            body: Column(children: [
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(children: [
                    IconButton(
                        tooltip: 'Previous month',
                        onPressed: () => setState(() =>
                            _month = DateTime(_month.year, _month.month - 1)),
                        icon: const Icon(Icons.chevron_left)),
                    Expanded(
                        child: Text(
                            '${_month.year}-${_month.month.toString().padLeft(2, '0')}',
                            textAlign: TextAlign.center)),
                    IconButton(
                        tooltip: 'Next month',
                        onPressed: () => setState(() =>
                            _month = DateTime(_month.year, _month.month + 1)),
                        icon: const Icon(Icons.chevron_right)),
                  ])),
              if (cubit.state.valueOrPrevious case final records?)
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(spacing: 16, runSpacing: 8, children: [
                      Text('${records.length} attendance records'),
                      Text(
                          '${records.where((r) => r.lateMinutes > 0).length} late'),
                      Text(
                          '${Clock.duration(records.fold<int>(0, (sum, r) => sum + (r.workMinutes ?? 0)))} worked'),
                    ])),
              Expanded(
                  child: RefreshIndicator(
                onRefresh: cubit.load,
                child: AsyncView(
                  value: cubit.state,
                  onRetry: cubit.load,
                  builder: (records) => records.isEmpty
                      ? ListView(
                          children: const [
                            EmptyView(
                              icon: Icons.event_available_outlined,
                              title: 'No attendance yet',
                              message: 'Your clock-ins will appear here.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: records.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 16),
                          itemBuilder: (_, index) =>
                              _HistoryTile(record: records[index]),
                        ),
                ),
              )),
            ]),
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String time(DateTime? value) =>
        value == null ? '--:--' : Clock.hm(value, record.timezone);
    final (label, tone) = switch (record.status) {
      'PRESENT' => ('Present', StatusTone.success),
      'LATE' => (
          'Late ${Clock.duration(record.lateMinutes)}',
          StatusTone.warning
        ),
      'ABSENT' => ('Absent', StatusTone.danger),
      'LEAVE' => ('Leave', StatusTone.neutral),
      'SICK' => ('Sick', StatusTone.neutral),
      'OFF_DAY' => ('Off day', StatusTone.neutral),
      'HOLIDAY' => ('Holiday', StatusTone.neutral),
      final other => (other, StatusTone.neutral),
    };
    return ListTile(
      onTap: () => pushPage(
          context,
          ClockResultScreen(
              action: record.clockOutAt == null
                  ? ClockAction.clockIn
                  : ClockAction.clockOut,
              record: record)),
      title: Text(Clock.date(record.date)),
      subtitle: Text(
        '${time(record.clockInAt)} – ${time(record.clockOutAt)}'
        '${record.workMinutes == null ? '' : ' · ${Clock.duration(record.workMinutes!)}'}',
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFeatures: const [ui.FontFeature.tabularFigures()],
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          StatusChip(label, tone: tone),
          if (record.isSuspicious)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Under review',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.tertiary),
              ),
            ),
        ],
      ),
    );
  }
}
