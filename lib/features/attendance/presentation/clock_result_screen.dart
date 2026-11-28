part of 'clock_screen.dart';

/// Confirmation after a successful clock action.
class ClockResultScreen extends StatelessWidget {
  const ClockResultScreen(
      {required this.action, required this.record, super.key});

  final ClockAction action;
  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final clockIn = action == ClockAction.clockIn;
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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              CircleAvatar(
                radius: 40,
                backgroundColor: colors.primaryContainer,
                child: Icon(Icons.check_rounded,
                    size: 44, color: colors.onPrimaryContainer),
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
              const SizedBox(height: 28),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (record.officeName != null)
                      ListTile(
                        leading: const Icon(Icons.place_outlined),
                        title: Text(record.officeName!),
                        subtitle: distance == null
                            ? null
                            : Text(
                                outside
                                    ? '${formatDistance(distance)} away · outside the office area'
                                    : '${formatDistance(distance)} from the office',
                              ),
                      ),
                    if (!clockIn && record.workMinutes != null)
                      ListTile(
                        leading: const Icon(Icons.timelapse_outlined),
                        title: Text(Clock.duration(record.workMinutes!)),
                        subtitle: const Text('Worked today'),
                      ),
                    for (final anomaly in record.anomalies)
                      ListTile(
                        leading:
                            Icon(Icons.flag_outlined, color: colors.tertiary),
                        title: const Text('Flagged for review'),
                        subtitle: Text(anomaly.description ?? anomaly.type),
                      ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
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
        ),
      ),
    );
  }
}
