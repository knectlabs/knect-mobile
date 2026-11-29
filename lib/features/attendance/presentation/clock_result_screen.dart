part of 'clock_screen.dart';

/// Confirmation after a successful or pending-approval clock action.
class ClockResultScreen extends StatelessWidget {
  const ClockResultScreen(
      {required this.action, required this.record, super.key})
      : pendingSubmission = null,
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
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        const SizedBox(height: 16),
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color:
                                colors.tertiaryContainer.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: colors.tertiary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.schedule_send_outlined,
                                  size: 32, color: colors.onTertiary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          clockIn ? 'Clock in pending' : 'Clock out pending',
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${Clock.hm(at, tz)} · ${Clock.date(Clock.toZone(at, tz))}',
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 14),
                        const StatusChip('Pending', tone: StatusTone.warning),
                        const SizedBox(height: 24),
                        DetailGroup(children: [
                          if (office != null)
                            DetailRow(
                              icon: Icons.place_outlined,
                              label: outside ? 'Outside office area' : 'Office',
                              value: pendingDistanceMeters == null
                                  ? office.name
                                  : '${office.name} · ${formatDistance(pendingDistanceMeters!)}',
                            ),
                          if (note != null && note.isNotEmpty)
                            DetailRow(
                              icon: Icons.notes_outlined,
                              label: 'Notes',
                              value: note,
                            ),
                          const DetailRow(
                            icon: Icons.how_to_reg_outlined,
                            label: 'Status',
                            value: 'Sent to your manager / HR for approval',
                          ),
                        ]),
                      ],
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Back to home'),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              pushPage(context, const AttendanceLogScreen()),
                          child: const Text('View attendance log'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 16),
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            shape: BoxShape.circle),
                        child: Center(
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                                color: colors.primary, shape: BoxShape.circle),
                            child: Icon(Icons.check_rounded,
                                size: 34, color: colors.onPrimary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        clockIn ? 'You are clocked in' : 'You are clocked out',
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        at == null
                            ? Clock.date(record.date)
                            // Calendar date of the action itself; an overnight shift's
                            // business date can be the day before.
                            : '${Clock.hm(at, record.timezone)} · '
                                '${Clock.date(Clock.toZone(at, record.timezone))}',
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      StatusChip(statusLabel, tone: tone),
                      const SizedBox(height: 24),
                      DetailGroup(children: [
                        if (record.officeName != null)
                          DetailRow(
                            icon: Icons.place_outlined,
                            label: outside ? 'Outside office area' : 'Office',
                            value: distance == null
                                ? record.officeName!
                                : '${record.officeName!} · ${formatDistance(distance)}',
                          ),
                        if (!clockIn && record.workMinutes != null)
                          DetailRow(
                            icon: Icons.timelapse_outlined,
                            label: 'Worked today',
                            value: Clock.duration(record.workMinutes!),
                          ),
                        for (final anomaly in record.anomalies)
                          DetailRow(
                            icon: Icons.flag_outlined,
                            label: 'Flagged for review',
                            value: anomaly.description ?? anomaly.type,
                          ),
                      ]),
                    ],
                  ),
                  Column(
                    children: [
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Back to home'),
                        ),
                      ),
                      TextButton(
                          onPressed: () =>
                              pushPage(context, const AttendanceLogScreen()),
                          child: const Text('View attendance log')),
                    ],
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
