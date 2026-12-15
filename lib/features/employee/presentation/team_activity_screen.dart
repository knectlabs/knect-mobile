import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/profile_photo_avatar.dart';
import '../../../shared/widgets/state_views.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../auth/application/auth_cubit.dart';
import '../data/directory_repository.dart';

/// Today's attendance of the manager's direct reports (Screen 36).
class TeamActivityScreen extends StatelessWidget {
  const TeamActivityScreen({required this.reports, super.key});

  final List<Colleague> reports;

  @override
  Widget build(BuildContext context) {
    final timezone =
        context.read<AuthCubit>().state.user?.organization.timezone;
    final today = Clock.iso(Clock.today(timezone));
    return BlocProvider(
      create: (context) => LoadCubit<List<AttendanceRecord>>(
        () => context.read<AttendanceRepository>().team(today),
      ),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<LoadCubit<List<AttendanceRecord>>>();
          return Scaffold(
            body: KnectPageBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    const KnectTopBar(title: 'Team activity'),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: cubit.load,
                        child: AsyncView(
                          value: cubit.state,
                          onRetry: cubit.load,
                          builder: (records) {
                            if (reports.isEmpty) {
                              return ListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 19,
                                ),
                                children: const [
                                  KnectCard(
                                    child: EmptyView(
                                      icon: Icons.groups_outlined,
                                      title: 'No direct reports',
                                      message:
                                          'Team attendance for your direct reports appears here.',
                                    ),
                                  ),
                                ],
                              );
                            }
                            final byEmployee = {
                              for (final r in records) r.employeeId: r,
                            };
                            final clockedInCount = reports
                                .where(
                                  (p) =>
                                      !p.onLeaveToday &&
                                      byEmployee[p.id]?.clockInAt != null,
                                )
                                .length;
                            final onLeaveCount =
                                reports.where((p) => p.onLeaveToday).length;
                            final notInCount = reports.length -
                                clockedInCount -
                                onLeaveCount;

                            return ListView(
                              padding: const EdgeInsets.fromLTRB(19, 0, 19, 28),
                              children: [
                                KnectSectionHeader(title: Clock.date(today)),
                                KnectCard(
                                  padding: const EdgeInsets.all(17),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: [
                                      _TeamStat(
                                        value: '$clockedInCount',
                                        label: 'Clocked in',
                                      ),
                                      _TeamStat(
                                        value: '$onLeaveCount',
                                        label: 'On leave',
                                      ),
                                      _TeamStat(
                                        value: '$notInCount',
                                        label: 'Not in',
                                      ),
                                    ],
                                  ),
                                ),
                                KnectCard(
                                  child: Column(
                                    children: [
                                      for (var i = 0; i < reports.length; i++) ...[
                                        if (i > 0)
                                          const Divider(
                                            indent: 16,
                                            endIndent: 16,
                                          ),
                                        _ReportTile(
                                          person: reports[i],
                                          record: byEmployee[reports[i].id],
                                          index: i,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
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

class _TeamStat extends StatelessWidget {
  const _TeamStat({required this.value, required this.label});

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
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.person,
    required this.record,
    required this.index,
  });

  final Colleague person;
  final AttendanceRecord? record;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final record = this.record;
    final (label, tone) = person.onLeaveToday
        ? ('On leave', StatusTone.neutral)
        : record?.clockInAt == null
            ? ('Not clocked in', StatusTone.neutral)
            : record!.lateMinutes > 0
                ? (
                    'Late ${Clock.duration(record.lateMinutes)}',
                    StatusTone.warning
                  )
                : ('On time', StatusTone.success);
    String time(DateTime? value) =>
        value == null ? '--:--' : Clock.hm(value, record?.timezone);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        children: [
          person.profilePhotoUrl != null && person.profilePhotoUrl!.isNotEmpty
              ? ProfilePhotoAvatar(
                  name: person.fullName,
                  photoUrl: person.profilePhotoUrl,
                  radius: 20,
                )
              : InitialsAvatar(
                  name: person.fullName,
                  radius: 20,
                  tint: KnectTint.byIndex(index),
                ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.fullName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(
                  record == null
                      ? person.subtitle
                      : 'In ${time(record.clockInAt)}'
                          '${record.clockOutAt == null ? '' : ' · Out ${time(record.clockOutAt)}'}'
                          '${record.isSuspicious ? ' · Flagged' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusChip(label, tone: tone),
        ],
      ),
    );
  }
}
