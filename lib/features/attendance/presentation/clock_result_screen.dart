part of 'clock_screen.dart';

/// Confirmation after a successful or pending-approval clock action (Screen 09).
class ClockResultScreen extends StatelessWidget {
  const ClockResultScreen({
    required this.action,
    required this.record,
    super.key,
  })  : pendingSubmission = null,
        schedule = null,
        pendingNote = null,
        pendingDistanceMeters = null;

  const ClockResultScreen.pending({
    required this.action,
    required TodaySchedule this.schedule,
    required ClockSubmission submission,
    String? note,
    double? distanceMeters,
    super.key,
  })  : record = null,
        pendingSubmission = submission,
        pendingNote = note,
        pendingDistanceMeters = distanceMeters;

  final ClockAction action;
  final AttendanceRecord? record;
  final ClockSubmission? pendingSubmission;
  final TodaySchedule? schedule;
  final String? pendingNote;
  final double? pendingDistanceMeters;

  void _backToHome(BuildContext context) {
    final rootNav = Navigator.of(context, rootNavigator: true);
    try {
      final today = context.read<TodayCubit>();
      if (!today.isClosed) unawaited(today.load());
    } catch (_) {
      // Standalone widget tests may mount ClockResultScreen without TodayCubit.
    }
    final goRouter = GoRouter.maybeOf(context);
    if (goRouter != null) {
      rootNav.popUntil((route) => route.isFirst);
      goRouter.go(AppRoutes.home);
    } else if (rootNav.canPop()) {
      rootNav.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final clockIn = action == ClockAction.clockIn;
    final isPending = pendingSubmission != null;

    if (isPending) {
      final tz = schedule!.timezone;
      final at = pendingSubmission!.pendingOccurredAt ?? DateTime.now();
      final office = schedule!.office;
      final note = pendingSubmission!.pendingNote ?? pendingNote;
      final outside = office != null &&
          pendingDistanceMeters != null &&
          pendingDistanceMeters! > office.radiusMeters;
      return Scaffold(
        body: KnectPageBackground(
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 64, 19, 24),
                    children: [
                      const Center(
                        child: KnectDuoIcon(KnectDuoIconName.clock, size: 70),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        clockIn ? 'Clock in pending' : 'Clock out pending',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${Clock.hm(at, tz)}  ·  ${Clock.date(Clock.toZone(at, tz))}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Center(
                        child: StatusChip('Pending', tone: StatusTone.warning),
                      ),
                      const SizedBox(height: 28),
                      DetailGroup(
                        children: [
                          if (office != null)
                            DetailRow(
                              duoIcon: outside
                                  ? KnectDuoIconName.mapPinOff
                                  : KnectDuoIconName.mapPin,
                              label: outside ? 'Outside office area' : 'Office',
                              value: pendingDistanceMeters == null
                                  ? office.name
                                  : '${office.name} · ${formatDistance(pendingDistanceMeters!)}',
                            ),
                          if (note != null && note.isNotEmpty)
                            DetailRow(
                              duoIcon: KnectDuoIconName.fileText,
                              label: 'Notes',
                              value: note,
                            ),
                          const DetailRow(
                            duoIcon: KnectDuoIconName.clipboardList,
                            label: 'Status',
                            value: 'Sent to your manager / HR for approval',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StickyBottomAction(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: () => _backToHome(context),
                        child: const Text('Back to home'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () =>
                            pushPage(context, const AttendanceLogScreen()),
                        child: const Text('View attendance log'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final record = this.record!;
    final at = clockIn ? record.clockInAt : record.clockOutAt;
    final distance =
        clockIn ? record.clockInDistanceM : record.clockOutDistanceM;
    final outside = clockIn
        ? record.clockInLocationValid == false
        : record.clockOutLocationValid == false;

    final (tone, statusLabel) = clockIn
        ? record.lateMinutes > 0
            ? (StatusTone.warning, 'Late ${Clock.duration(record.lateMinutes)}')
            : (StatusTone.success, 'On time')
        : record.earlyLeaveMinutes > 0
            ? (
                StatusTone.warning,
                'Left ${Clock.duration(record.earlyLeaveMinutes)} early'
              )
            : (StatusTone.success, 'Shift complete');

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(19, 76, 19, 24),
                  children: [
                    const Center(
                      child: KnectDuoIcon(KnectDuoIconName.check, size: 70),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      clockIn ? 'You are clocked in' : 'You are clocked out',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      at == null
                          ? Clock.date(record.date)
                          : '${Clock.hm(at, record.timezone)}  ·  '
                              '${Clock.date(Clock.toZone(at, record.timezone))}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(child: StatusChip(statusLabel, tone: tone)),
                    const SizedBox(height: 28),
                    DetailGroup(
                      children: [
                        if (record.officeName != null)
                          DetailRow(
                            duoIcon: outside
                                ? KnectDuoIconName.mapPinOff
                                : KnectDuoIconName.mapPin,
                            label: outside
                                ? 'Outside office area'
                                : (distance == null
                                    ? 'Office'
                                    : '${formatDistance(distance)} from office'),
                            value: record.officeName!,
                          ),
                        if (!clockIn && record.workMinutes != null)
                          DetailRow(
                            duoIcon: KnectDuoIconName.timer,
                            label: 'Worked today',
                            value: Clock.duration(record.workMinutes!),
                          ),
                        for (final anomaly in record.anomalies)
                          DetailRow(
                            duoIcon: KnectDuoIconName.flag,
                            label: 'Flagged for review',
                            value: anomaly.description ?? anomaly.type,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              StickyBottomAction(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () => _backToHome(context),
                      child: const Text('Back to home'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () =>
                          pushPage(context, const AttendanceLogScreen()),
                      child: const Text('View attendance log'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
