import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../core/async/async_value.dart';
import '../../../core/geo/distance.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/time/format.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/detail_list.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/attendance_map.dart';
import '../../auth/application/auth_cubit.dart';
import '../../profile/presentation/profile_photo_screen.dart';
import '../../shell/signed_in_scope.dart';
import '../data/attendance_repository.dart';
import '../data/liveness_camera.dart';
import '../domain/liveness.dart';
import 'attendance_screen.dart';

part 'clock_location_screen.dart';
part 'clock_selfie_screen.dart';
part 'clock_liveness_screen.dart';
part 'clock_result_screen.dart';

bool _openingClock = false;

/// Opens the clock flow after refreshing today's schedule so any updated
/// office coordinates/geofence take effect immediately, and refreshes today's
/// status when it completes. Guards against double-taps while loading so
/// duplicate [ClockLocationScreen] routes are never stacked.
Future<void> openClock(BuildContext context, ClockAction action) async {
  if (_openingClock) return;
  _openingClock = true;
  try {
    final today = context.read<TodayCubit>();
    if (!today.isClosed) {
      await today.load();
    }
    if (!context.mounted) return;
    final schedule = today.state.valueOrPrevious?.schedule;
    if (schedule == null) return;
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) => ClockLocationScreen(action: action, schedule: schedule),
      ),
    );
    if (!today.isClosed) await today.load();
  } finally {
    _openingClock = false;
  }
}

String _verb(ClockAction action) =>
    action == ClockAction.clockIn ? 'Clock in' : 'Clock out';

class EarlyClockOutNotice extends StatelessWidget {
  const EarlyClockOutNotice(
      {required this.endsAt,
      required this.now,
      required this.timezone,
      super.key});

  final DateTime? endsAt;
  final DateTime now;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final end = endsAt;
    if (end == null || !now.isBefore(end)) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final minutes = (end.difference(now).inSeconds / 60).ceil();
    return Container(
      key: const Key('clock.earlyOutNotice'),
      margin: const EdgeInsets.only(bottom: KnectSpacing.xxl),
      padding: const EdgeInsets.all(KnectSpacing.lg),
      decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(KnectRadius.field)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.schedule, color: colors.onSecondaryContainer),
        const SizedBox(width: KnectSpacing.md),
        Expanded(
            child: Text(
                'Your shift ends at ${Clock.hm(end, timezone)}. You can clock out now; it will be recorded as early leave ($minutes min).',
                style: TextStyle(color: colors.onSecondaryContainer))),
      ]),
    );
  }
}

/* Shared chrome */

PreferredSizeWidget _stepAppBar(
  ClockAction action,
  int step, {
  int totalSteps = 2,
  List<Widget>? actions,
}) {
  return AppBar(
    centerTitle: true,
    title: Column(
      children: [
        Text(
          _verb(action),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        Text(
          'Step $step of $totalSteps',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    ),
    actions: actions,
  );
}

/// Shift and date on the brand band under the app bar.
class _ScheduleBand extends StatelessWidget {
  const _ScheduleBand({required this.schedule});

  final TodaySchedule schedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tz = schedule.timezone;
    final times = schedule.startsAt == null || schedule.endsAt == null
        ? ''
        : ' (${Clock.hm(schedule.startsAt!, tz)} - ${Clock.hm(schedule.endsAt!, tz)})';
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  schedule.shiftName ?? 'Shift',
                  schedule.office?.name ?? schedule.officeName
                ].whereType<String>().join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                    '${Clock.shortDate(schedule.date)} ${schedule.date.substring(0, 4)}$times',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                    ),
                  )),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomAction extends StatelessWidget {
  const _BottomAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SizedBox(width: double.infinity, child: child),
      );
}
