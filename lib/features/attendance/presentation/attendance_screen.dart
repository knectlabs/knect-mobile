import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/geo/distance.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_date_picker.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../shell/signed_in_scope.dart';
import '../data/attendance_repository.dart';
import 'clock_screen.dart';

/// Live Attendance (Screen 07): live clock, KnectSkyHeroCard shift card,
/// office radius card, selfie info notice, and today's activity card.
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
    final schedule = today?.schedule;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: KnectPageBackground(
          child: SafeArea(
            child: RefreshIndicator(
              onRefresh: context.read<TodayCubit>().load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  KnectTopBar(
                    title: 'Live Attendance',
                    showBack: Navigator.canPop(context),
                  ),
                  const SizedBox(height: 6),
                  _LiveClock(timezone: timezone),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: _ScheduleHeroCard(state: state),
                  ),
                  if (schedule?.office != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 19),
                      child: KnectCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            const KnectDuoIcon(
                              KnectDuoIconName.mapPin,
                              size: 34,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    schedule!.office!.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Office radius · ${formatDistance(schedule.office!.radiusMeters)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (schedule != null &&
                      (schedule.faceVerificationRequired ||
                          schedule.livenessRequired)) ...[
                    const SizedBox(height: 12),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 19),
                      child: KnectInfoBanner(
                        message:
                            'Selfie is required to clock in and clock out.',
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 11),
                            child: Text(
                              'Today’s activity',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: _TodayLog(today: today),
                  ),
                ],
              ),
            ),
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
          style: TextStyle(
            fontFamily: KnectTypography.fontFamily,
            fontSize: 46,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.8,
            height: 1.1,
            color: theme.colorScheme.onSurface,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Clock.date(local),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ScheduleHeroCard extends StatelessWidget {
  const _ScheduleHeroCard({required this.state});

  final AsyncValue<TodayStatus> state;

  @override
  Widget build(BuildContext context) {
    final today = state.valueOrPrevious;
    if (today == null) {
      return KnectCard(
        padding: const EdgeInsets.all(20),
        child: state is AsyncError<TodayStatus>
            ? Column(
                children: [
                  Text(
                    "Today's schedule could not load.\n"
                    '${failureMessage((state as AsyncError<TodayStatus>).failure)}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: context.read<TodayCubit>().load,
                    child: const Text('Try again'),
                  ),
                ],
              )
            : const SizedBox(
                height: 140,
                child: Center(child: CircularProgressIndicator()),
              ),
      );
    }

    final schedule = today.schedule;
    final tz = schedule.timezone;
    final next = today.next(DateTime.now());
    final record = today.record;
    final officeName = schedule.office?.name ?? schedule.officeName;
    final clockInTime =
        record?.clockInAt ?? schedule.pendingClockIn?.occurredAt;
    final clockOutTime =
        record?.clockOutAt ?? schedule.pendingClockOut?.occurredAt;
    final canIn = next.action == ClockAction.clockIn;
    final canOut = next.action == ClockAction.clockOut;

    final (summary, dotColor) = schedule.pendingClockIn != null ||
            schedule.pendingClockOut != null
        ? ('Pending approval', const Color(0xFFFFD25A))
        : today.hasClockOut
            ? ('Completed', KnectColors.mintDot)
            : today.hasClockIn
                ? ('Clocked in', KnectColors.mintDot)
                : schedule.scheduled
                    ? ('Not clocked in', const Color(0xCCFFFFFF))
                    : ('Day off', const Color(0xCCFFFFFF));

    final clockInSub =
        record?.clockInAt == null && schedule.pendingClockIn != null
            ? 'Pending'
            : record?.clockInAt != null
                ? (record!.lateMinutes > 0
                    ? 'Late ${Clock.duration(record.lateMinutes)}'
                    : 'On time')
                : null;

    return KnectSkyHeroCard(
      builder: (context, accentColor, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0x2BFFFFFF),
                borderRadius: BorderRadius.circular(KnectRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: KnectTypography.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!schedule.scheduled) ...[
            const Text(
              'No shift today',
              style: TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Enjoy your day off.',
              style: TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 13,
                color: Color(0xE8EEECFF),
              ),
            ),
          ] else ...[
            Text(
              '${Clock.hm(schedule.startsAt!, tz)} \u2013 ${Clock.hm(schedule.endsAt!, tz)}',
              style: const TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.15,
                height: 1.2,
                color: Colors.white,
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              [
                schedule.shiftName ?? 'Regular Shift',
                if (officeName != null) officeName,
              ].join(' · '),
              style: const TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 13,
                color: Color(0xF0EEECFF),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 15),
              padding: const EdgeInsets.only(top: 11),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0x42FFFFFF), width: 1),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Clock in',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFEEECFF),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                clockInTime == null
                                    ? '--:--'
                                    : Clock.hm(clockInTime, tz),
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  fontFeatures: [
                                    ui.FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (clockInSub != null)
                                Text(
                                  clockInSub,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFCCFFEB),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, color: const Color(0x42FFFFFF)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Clock out',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFEEECFF),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              clockOutTime == null
                                  ? '--:--'
                                  : Clock.hm(clockOutTime, tz),
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFeatures: [
                                  ui.FontFeature.tabularFigures(),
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
            Row(
              children: [
                if (canIn || (!canOut && today.needsClockIn))
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('attendance.clockIn'),
                      onPressed: canIn
                          ? () => openClock(context, ClockAction.clockIn)
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        backgroundColor: Colors.white,
                        foregroundColor: accentColor,
                        disabledBackgroundColor: const Color(0x38FFFFFF),
                        disabledForegroundColor: const Color(0xCCFFFFFF),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(KnectRadius.heroButton),
                        ),
                      ),
                      icon: const Icon(Icons.login_rounded, size: 19),
                      label: const Text('Clock in'),
                    ),
                  )
                else
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('attendance.clockOut'),
                      onPressed: canOut
                          ? () => openClock(context, ClockAction.clockOut)
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        backgroundColor: Colors.white,
                        foregroundColor: accentColor,
                        disabledBackgroundColor: const Color(0x38FFFFFF),
                        disabledForegroundColor: const Color(0xCCFFFFFF),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(KnectRadius.heroButton),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 19),
                      label: const Text('Clock out'),
                    ),
                  ),
              ],
            ),
            if (next.action == null) ...[
              const SizedBox(height: 8),
              Text(
                next.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xE0EEECFF),
                ),
              ),
            ],
          ],
        ],
      ),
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
      return const KnectCard(
        child: EmptyView(
          icon: Icons.history_toggle_off,
          title: 'No activity log today',
          message: 'Your clock in/clock out activity will appear here.',
        ),
      );
    }
    final tz = record?.timezone ?? schedule?.timezone ?? 'Asia/Jakarta';
    final rows = [
      if (record?.clockOutAt != null)
        _LogRow(
          duoIcon: KnectDuoIconName.logOut,
          time: Clock.hm(record!.clockOutAt!, tz),
          event: 'Clock out',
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
          duoIcon: KnectDuoIconName.logOut,
          time: Clock.hm(pendingOut.occurredAt, tz),
          event: 'Clock out',
          detail: pendingOut.note,
          pending: true,
        ),
      if (record?.clockInAt != null)
        _LogRow(
          duoIcon: KnectDuoIconName.logIn,
          time: Clock.hm(record!.clockInAt!, tz),
          event: 'Clock in',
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
          duoIcon: KnectDuoIconName.logIn,
          time: Clock.hm(pendingIn.occurredAt, tz),
          event: 'Clock in',
          detail: pendingIn.note,
          pending: true,
        ),
    ];
    return KnectCard(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.duoIcon,
    required this.time,
    required this.event,
    required this.detail,
    this.flagged = false,
    this.pending = false,
  });

  final KnectDuoIconName duoIcon;
  final String time;
  final String event;
  final String detail;
  final bool flagged;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KnectDuoIcon(duoIcon, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(event, style: theme.textTheme.titleSmall),
                    ),
                    if (pending) ...[
                      const SizedBox(width: 8),
                      const StatusChip('Pending', tone: StatusTone.warning),
                    ],
                  ],
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            time,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: flagged ? theme.colorScheme.error : null,
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/* Full attendance log (Screen 08) */

class _HistoryCubit extends LoadCubit<List<AttendanceRecord>> {
  StreamSubscription<void>? _updates;

  _HistoryCubit(
    AttendanceRepository repository,
    DateTimeRange range, {
    Stream<void>? updates,
  }) : super(() => repository.history(
              limit: 100,
              allPages: true,
              from: Clock.iso(range.start),
              to: Clock.iso(range.end),
            )) {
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
      end: DateTime(today.year, today.month + 1, 0),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TodayCubit>().load();
    });
  }

  void _stepMonth(int delta) {
    final nextStart = DateTime(_range.start.year, _range.start.month + delta);
    final minDate = DateTime(2000, 1);
    final maxDate = DateTime(_today.year, 12);
    if (nextStart.isBefore(minDate) || nextStart.isAfter(maxDate)) return;
    setState(() {
      _range = DateTimeRange(
        start: nextStart,
        end: DateTime(nextStart.year, nextStart.month + 1, 0),
      );
    });
  }

  Future<void> _pickMonth() async {
    final selected = await showKnectMonthPicker(
      context,
      initial: _range.start,
      first: DateTime(2000),
      last: DateTime(_today.year, 12),
    );
    if (selected != null && mounted) {
      setState(() => _range = DateTimeRange(
            start: selected,
            end: DateTime(selected.year, selected.month + 1, 0),
          ));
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
    final theme = Theme.of(context);
    final todayStatus = _maybeToday(context);
    final pendingItems = [
      if (todayStatus?.schedule.pendingClockOut case final out?)
        (label: 'Clock out', item: out),
      if (todayStatus?.schedule.pendingClockIn case final ci?)
        (label: 'Clock in', item: ci),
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
        context.read<AttendanceRepository>(),
        _range,
        updates: context.read<NotificationsRepository>().foregroundUpdates,
      ),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<_HistoryCubit>();
          final records = cubit.state.valueOrPrevious;
          return Scaffold(
            body: KnectPageBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    const KnectTopBar(title: 'Attendance log'),
                    // Month navigation header matching Knect.html
                    Padding(
                      padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
                      child: Row(
                        children: [
                          KnectRoundButton(
                            tooltip: 'Previous month',
                            onTap: () => _stepMonth(-1),
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              size: 20,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: TextButton(
                                key: const Key('attendance.period'),
                                onPressed: _pickMonth,
                                child: Text(
                                  MaterialLocalizations.of(context)
                                      .formatMonthYear(_range.start),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          KnectRoundButton(
                            tooltip: 'Next month',
                            onTap: () => _stepMonth(1),
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Stats summary card
                    if (records != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
                        child: KnectCard(
                          padding: const EdgeInsets.all(17),
                          child: Row(
                            children: [
                              _StatColumn(
                                value: '${records.length}',
                                label: records.isEmpty
                                    ? '0 attendance records'
                                    : 'Records',
                              ),
                              _StatColumn(
                                value:
                                    '${records.where((r) => r.lateMinutes > 0).length}',
                                label: 'Late',
                              ),
                              _StatColumn(
                                value: Clock.duration(
                                  records.fold<int>(
                                    0,
                                    (sum, r) => sum + (r.workMinutes ?? 0),
                                  ),
                                ),
                                label: 'Worked',
                              ),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          await Future.wait([
                            cubit.load(),
                            context.read<TodayCubit>().load(),
                          ]);
                        },
                        child: AsyncView(
                          value: cubit.state,
                          onRetry: () {
                            cubit.load();
                            context.read<TodayCubit>().load();
                          },
                          builder: (records) => records.isEmpty && !showPending
                              ? ListView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 19,
                                  ),
                                  children: const [
                                    KnectCard(
                                      child: EmptyView(
                                        icon: Icons.event_available_outlined,
                                        title: 'No attendance yet',
                                        message:
                                            'Your clock-ins will appear here.',
                                      ),
                                    ),
                                  ],
                                )
                              : ListView(
                                  padding:
                                      const EdgeInsets.fromLTRB(19, 0, 19, 28),
                                  children: [
                                    if (showPending)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: KnectCard(
                                          child: Column(
                                            children: [
                                              for (var i = 0;
                                                  i < pendingItems.length;
                                                  i++) ...[
                                                if (i > 0)
                                                  const Divider(
                                                    indent: 16,
                                                    endIndent: 16,
                                                  ),
                                                ListTile(
                                                  leading: const KnectDuoIcon(
                                                    KnectDuoIconName.clock,
                                                    size: 32,
                                                  ),
                                                  title: Text(
                                                    '${pendingItems[i].label} · ${Clock.date(pendingItems[i].item.date)}',
                                                    style: theme
                                                        .textTheme.titleSmall,
                                                  ),
                                                  subtitle: Text(
                                                    '${Clock.hm(pendingItems[i].item.occurredAt, todayStatus!.schedule.timezone)} · ${pendingItems[i].item.note}',
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  trailing: const StatusChip(
                                                    'Pending',
                                                    tone: StatusTone.warning,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    if (records.isNotEmpty)
                                      KnectCard(
                                        child: Column(
                                          children: [
                                            for (var i = 0;
                                                i < records.length;
                                                i++) ...[
                                              if (i > 0)
                                                const Divider(
                                                  indent: 16,
                                                  endIndent: 16,
                                                ),
                                              _HistoryTile(record: records[i]),
                                            ],
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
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
    return InkWell(
      onTap: () => pushPage(
        context,
        ClockResultScreen(
          action: record.clockOutAt == null
              ? ClockAction.clockIn
              : ClockAction.clockOut,
          record: record,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Clock.date(record.date),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${time(record.clockInAt)} – ${time(record.clockOutAt)}'
                    '${record.workMinutes == null ? '' : ' · ${Clock.duration(record.workMinutes!)}'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusChip(label, tone: tone),
                if (record.isSuspicious)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Under review',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
