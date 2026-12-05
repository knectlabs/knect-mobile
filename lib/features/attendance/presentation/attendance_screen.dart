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
import '../../../shared/widgets/knect_date_picker.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../../shell/signed_in_scope.dart';
import '../data/attendance_repository.dart';
import 'clock_screen.dart';
import '../../notifications/data/notifications_repository.dart';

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
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(children: [
                    ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Row(children: [
                          SizedBox(
                              width: 48,
                              child: Navigator.canPop(context)
                                  ? const BackButton()
                                  : null),
                          Expanded(
                              child: Text('Live Attendance',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontSize: 18))),
                          const SizedBox(width: 48),
                        ])),
                    const SizedBox(height: 24),
                    _LiveClock(timezone: timezone),
                    const SizedBox(height: 32),
                    _ScheduleCard(state: state),
                  ]),
                ),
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
              _TodayLog(today: today),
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
      final record = today.record;
      final colors = theme.colorScheme;
      final muted = theme.textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      );
      final clockInTime =
          record?.clockInAt ?? schedule.pendingClockIn?.occurredAt;
      final clockOutTime =
          record?.clockOutAt ?? schedule.pendingClockOut?.occurredAt;
      body = Column(
        children: [
          Text('Schedule: ${Clock.date(schedule.date)}', style: muted),
          const SizedBox(height: 10),
          if (schedule.scheduled) ...[
            Text(
              schedule.shiftName ?? 'Shift',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${Clock.hm(schedule.startsAt!, tz)} \u2013 ${Clock.hm(schedule.endsAt!, tz)}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
            if (schedule.office != null) ...[
              const SizedBox(height: 8),
              Text(
                '${schedule.office!.name} · radius ${formatDistance(schedule.office!.radiusMeters)}',
                style: muted,
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text('Clock in',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant)),
                            const SizedBox(height: 2),
                            Text(
                              clockInTime == null
                                  ? '--:--'
                                  : Clock.hm(clockInTime, tz),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: clockInTime == null
                                    ? colors.onSurfaceVariant
                                    : colors.onSurface,
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    VerticalDivider(
                        width: 1, thickness: 1, color: colors.outlineVariant),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text('Clock out',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant)),
                            const SizedBox(height: 2),
                            Text(
                              clockOutTime == null
                                  ? '--:--'
                                  : Clock.hm(clockOutTime, tz),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: clockOutTime == null
                                    ? colors.onSurfaceVariant
                                    : colors.onSurface,
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (schedule.faceVerificationRequired || schedule.livenessRequired)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, size: 18, color: colors.primary),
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
            const SizedBox(height: 16),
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
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(20), child: body),
    );
  }
}

class _TodayLog extends StatelessWidget {
  const _TodayLog({required this.today});

  final TodayStatus? today;

  @override
  Widget build(BuildContext context) {
    final record = today?.record;
    final schedule = today?.schedule;
    final pendingIn = schedule?.pendingClockIn;
    final pendingOut = schedule?.pendingClockOut;
    final hasAny =
        record?.clockInAt != null || pendingIn != null || pendingOut != null;
    if (!hasAny) {
      return const EmptyView(
        icon: Icons.history_toggle_off,
        title: 'No activity log today',
        message: 'Your clock in/clock out activity will appear here.',
      );
    }
    final tz = record?.timezone ?? schedule?.timezone ?? 'Asia/Jakarta';
    // Newest first.
    final rows = [
      if (record?.clockOutAt != null)
        _LogRow(
          time: Clock.hm(record!.clockOutAt!, tz),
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
        )
      else if (pendingOut != null)
        _LogRow(
          time: Clock.hm(pendingOut.occurredAt, tz),
          event: 'Clock Out',
          detail: pendingOut.note,
          pending: true,
        ),
      if (record?.clockInAt != null)
        _LogRow(
          time: Clock.hm(record!.clockInAt!, tz),
          event: 'Clock In',
          detail: [
            if (record.lateMinutes > 0)
              'Late ${Clock.duration(record.lateMinutes)}',
            if (record.clockInDistanceM != null)
              '${formatDistance(record.clockInDistanceM!)} from office',
          ].join(' · '),
          flagged: record.lateMinutes > 0,
        )
      else if (pendingIn != null)
        _LogRow(
          time: Clock.hm(pendingIn.occurredAt, tz),
          event: 'Clock In',
          detail: pendingIn.note,
          pending: true,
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
    this.pending = false,
  });

  final String time;
  final String event;
  final String detail;

  /// Late, early leave, or outside the area: the time is shown in red.
  final bool flagged;
  final bool pending;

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
                Row(
                  children: [
                    Flexible(
                        child: Text(event, style: theme.textTheme.titleMedium)),
                    if (pending) ...[
                      const SizedBox(width: 8),
                      const StatusChip('Pending', tone: StatusTone.warning),
                    ],
                  ],
                ),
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
  StreamSubscription<void>? _updates;

  _HistoryCubit(AttendanceRepository repository, DateTimeRange range,
      {Stream<void>? updates})
      : super(() => repository.history(
            limit: 100,
            allPages: true,
            from: Clock.iso(range.start),
            to: Clock.iso(range.end))) {
    _updates = updates?.listen((_) => load());
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    return super.close();
  }
}

class AttendanceLogScreen extends StatefulWidget {
  const AttendanceLogScreen({super.key});
  @override
  State<AttendanceLogScreen> createState() => _AttendanceLogScreenState();
}

class _AttendanceLogScreenState extends State<AttendanceLogScreen> {
  late DateTimeRange _range;
  late DateTime _today;
  @override
  void initState() {
    super.initState();
    final timezone =
        context.read<AuthCubit>().state.user?.organization.timezone;
    final today = Clock.today(timezone);
    _today = DateUtils.dateOnly(today);
    _range = DateTimeRange(
        start: DateTime(today.year, today.month),
        end: DateTime(today.year, today.month + 1, 0));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TodayCubit>().load();
    });
  }

  Future<void> _pickMonth() async {
    final selected = await showKnectMonthPicker(context,
        initial: _range.start,
        first: DateTime(2000),
        last: DateTime(_today.year, 12));
    if (selected != null && mounted) {
      setState(() => _range = DateTimeRange(
          start: selected,
          end: DateTime(selected.year, selected.month + 1, 0)));
    }
  }

  TodayStatus? _maybeToday(BuildContext context) {
    try {
      return context.watch<TodayCubit>().state.valueOrPrevious;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayStatus = _maybeToday(context);
    final pendingItems = [
      if (todayStatus?.schedule.pendingClockOut case final out?)
        (label: 'Clock Out', item: out),
      if (todayStatus?.schedule.pendingClockIn case final ci?)
        (label: 'Clock In', item: ci),
    ];
    final showPending = pendingItems.isNotEmpty &&
        pendingItems.any((entry) {
          final parsed = DateTime.tryParse(entry.item.date);
          return parsed != null &&
              !parsed.isBefore(_range.start) &&
              !parsed.isAfter(_range.end);
        });
    return BlocProvider(
      key: ValueKey(_range),
      create: (context) => _HistoryCubit(
          context.read<AttendanceRepository>(), _range,
          updates: context.read<NotificationsRepository>().foregroundUpdates),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<_HistoryCubit>();
          return Scaffold(
            appBar: AppBar(title: const Text('Attendance log')),
            body: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('attendance.period'),
                      onPressed: _pickMonth,
                      icon: const Icon(Icons.date_range_outlined, size: 20),
                      label: Text(
                          MaterialLocalizations.of(context)
                              .formatMonthYear(_range.start),
                          textAlign: TextAlign.center),
                    )),
              ),
              if (showPending)
                for (final entry in pendingItems)
                  ListTile(
                    leading: const Icon(Icons.schedule_send_outlined),
                    title:
                        Text('${entry.label} · ${Clock.date(entry.item.date)}'),
                    subtitle: Text(
                      '${Clock.hm(entry.item.occurredAt, todayStatus!.schedule.timezone)} · ${entry.item.note}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing:
                        const StatusChip('Pending', tone: StatusTone.warning),
                  ),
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
                onRefresh: () async {
                  await Future.wait(
                      [cubit.load(), context.read<TodayCubit>().load()]);
                },
                child: AsyncView(
                  value: cubit.state,
                  onRetry: () {
                    cubit.load();
                    context.read<TodayCubit>().load();
                  },
                  builder: (records) => records.isEmpty && !showPending
                      ? ListView(
                          children: const [
                            EmptyView(
                              icon: Icons.event_available_outlined,
                              title: 'No attendance yet',
                              message: 'Your clock-ins will appear here.',
                            ),
                          ],
                        )
                      : records.isEmpty
                          ? ListView()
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
