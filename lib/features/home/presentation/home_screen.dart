import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/presentation/requests_screen.dart';
import '../../../shared/widgets/knect_feature_icon.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../core/async/async_value.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/profile_photo_avatar.dart';
import '../../../shared/widgets/navigation.dart';
import '../../announcements/application/announcements_cubit.dart';
import '../../announcements/data/announcements_repository.dart';
import '../../announcements/presentation/announcement_detail_screen.dart';
import '../../announcements/presentation/announcements_screen.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../attendance/presentation/clock_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../../employee/data/directory_repository.dart';
import '../../employee/presentation/team_activity_screen.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../payroll/presentation/payslips_screen.dart';
import '../../performance/presentation/my_goals_screen.dart';
import '../../performance/presentation/my_reviews_screen.dart';
import '../../reimbursement/presentation/reimbursements_screen.dart';
import '../../requests/application/requests_cubit.dart';
import '../../requests/presentation/request_forms.dart';
import '../../shell/signed_in_scope.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    final profileState = context.watch<ProfileCubit>().state;
    final profile = profileState.valueOrPrevious;
    final name = profile?.fullName ?? user?.email.split('@').first ?? 'Welcome';
    final hour = Clock.toZone(DateTime.now(), user?.organization.timezone).hour;
    final greeting = hour < 11
        ? 'Good morning,'
        : hour < 15
            ? 'Good afternoon,'
            : hour < 19
                ? 'Good evening,'
                : 'Good night,';

    // Default visible order (first seven are the direct shortcuts; the rest
    // live in All Apps once the eight-slot limit is exceeded).
    final apps = <_App>[
      _App(Icons.beach_access_outlined, 'Time Off',
          () => pushPage(context, const LeaveFormScreen())),
      _App(Icons.location_on_outlined, 'Live Attendance',
          () => pushPage(context, const AttendanceScreen())),
      _App(Icons.more_time_outlined, 'Overtime',
          () => pushPage(context, const OvertimeFormScreen())),
      _App(Icons.edit_calendar_outlined, 'Correction',
          () => pushPage(context, const CorrectionFormScreen())),
      _App(Icons.history_outlined, 'Attendance Log',
          () => pushPage(context, const AttendanceLogScreen())),
      _App(Icons.assignment_outlined, 'My Requests',
          () => context.go(AppRoutes.requests)),
      _App(Icons.receipt_long_outlined, 'Payslip',
          () => pushPage(context, const PayslipsScreen())),
      _App(Icons.account_balance_wallet_outlined, 'Reimbursement',
          () => pushPage(context, const ReimbursementsScreen())),
      _App(Icons.flag_outlined, 'My Goals',
          () => pushPage(context, const MyGoalsScreen())),
      _App(Icons.rate_review_outlined, 'My Reviews',
          () => pushPage(context, const MyReviewsScreen())),
      if (canApprove(user?.role))
        _App(Icons.fact_check_outlined, 'Approvals',
            () => pushPage(context, const ApprovalsScreen())),
    ];

    return BlocProvider(
      create: (context) => AnnouncementsCubit(
          context.read<AnnouncementsRepository>(),
          pageSize: 3),
      child: Builder(
        builder: (context) {
          final unread = context.watch<UnreadCountCubit>().state;
          return Scaffold(
            body: SafeArea(
              child: RefreshIndicator(
                onRefresh: () => Future.wait([
                  context.read<AuthCubit>().refreshProfile(),
                  context.read<ProfileCubit>().load(),
                  context.read<TodayCubit>().load(),
                  context.read<RequestsCubit>().load(),
                  context.read<DirectoryCubit>().load(),
                  context.read<UnreadCountCubit>().refresh(),
                  context.read<AnnouncementsCubit>().load(),
                ]),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                      child: Row(children: [
                        const Expanded(child: KnectWordmark(size: 26)),
                        IconButton(
                          key: const Key('home.notifications'),
                          tooltip: 'Notifications',
                          onPressed: () {
                            context.read<UnreadCountCubit>().refresh();
                            context.go(AppRoutes.inbox);
                          },
                          icon: Badge(
                              isLabelVisible: unread > 0,
                              label: Text(unread > 99 ? '99+' : '$unread'),
                              child: const Icon(Icons.notifications_none)),
                        ),
                        IconButton(
                            tooltip: 'Account',
                            onPressed: () => context.go(AppRoutes.account),
                            icon: ProfilePhotoAvatar(
                                name: name,
                                photoUrl: profile?.profilePhotoUrl,
                                radius: 18)),
                      ]),
                    ),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(greeting,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant)),
                              const SizedBox(height: 4),
                              if (profile == null &&
                                  profileState is AsyncLoading)
                                const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: SkeletonBox(width: 180, height: 28))
                              else
                                Text(name,
                                    key: const Key('home.name'),
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                            fontFamily: 'Newsreader',
                                            fontSize: 28,
                                            height: 1.15,
                                            fontWeight: FontWeight.w500)),
                              const SizedBox(height: 6),
                              Text(
                                  Clock.date(
                                      Clock.today(user?.organization.timezone)),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant)),
                            ])),
                    const Padding(
                        padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
                        child: _ShiftCard()),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _AppGrid(apps: apps)),
                    const SizedBox(height: 12),
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: _RecentRequests()),
                    const SizedBox(height: 20),
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: _AnnouncementsPreview()),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _DirectReports(myEmployeeId: profile?.id)),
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

/* Shift schedule */

class _ShiftCard extends StatelessWidget {
  const _ShiftCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = context.watch<TodayCubit>().state;
    final today = state.valueOrPrevious;

    Widget body;
    final (summary, summaryTone) = today == null
        ? (null, StatusTone.neutral)
        : today.schedule.pendingClockIn != null ||
                today.schedule.pendingClockOut != null
            ? ('Pending approval', StatusTone.warning)
            : today.hasClockOut
                ? ('Completed', StatusTone.success)
                : today.hasClockIn
                    ? ('Clocked in', StatusTone.success)
                    : today.schedule.scheduled
                        ? ('Not clocked in', StatusTone.neutral)
                        : ('Day off', StatusTone.neutral);
    if (today == null) {
      body = state is AsyncError<TodayStatus>
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    "Today's schedule could not load.\n${failureMessage(state.failure)}",
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: context.read<TodayCubit>().load,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                      alignment: Alignment.center,
                      child: SkeletonBox(height: 30, width: 176)),
                  SizedBox(height: 8),
                  Align(
                      alignment: Alignment.center,
                      child: SkeletonBox(height: 14, width: 200)),
                  SizedBox(height: 16),
                  SkeletonBox(height: 68),
                  SizedBox(height: 14),
                  SkeletonBox(height: 50),
                ],
              ));
    } else {
      final schedule = today.schedule;
      final tz = schedule.timezone;
      final next = today.next(DateTime.now());
      final record = today.record;
      final utc = 'UTC+${Clock.offsetOf(tz).inHours}';
      final overnight = schedule.startsAt != null &&
          schedule.endsAt != null &&
          Clock.toZone(schedule.endsAt!, tz).day !=
              Clock.toZone(schedule.startsAt!, tz).day;
      final status = record?.clockOutAt != null
          ? 'You clocked out at ${Clock.hm(record!.clockOutAt!, tz)} ($utc)'
          : schedule.pendingClockOut != null
              ? 'Clocked out at ${Clock.hm(schedule.pendingClockOut!.occurredAt, tz)} ($utc) · Pending approval'
              : record?.clockInAt != null
                  ? 'You have clocked in at ${Clock.hm(record!.clockInAt!, tz)} ($utc)'
                  : schedule.pendingClockIn != null
                      ? 'Clocked in at ${Clock.hm(schedule.pendingClockIn!.occurredAt, tz)} ($utc) · Waiting manager approval'
                      : next.action == null
                          ? next.label
                          : 'You have not clocked in yet';

      final officeName = schedule.office?.name ?? schedule.officeName;
      final clockInPending =
          record?.clockInAt == null && schedule.pendingClockIn != null;
      final clockOutPending =
          record?.clockOutAt == null && schedule.pendingClockOut != null;
      final clockInTime =
          record?.clockInAt ?? schedule.pendingClockIn?.occurredAt;
      final clockOutTime =
          record?.clockOutAt ?? schedule.pendingClockOut?.occurredAt;

      final (clockInSub, clockInTone) = clockInPending
          ? ('Pending', StatusTone.warning)
          : record?.clockInAt != null
              ? record!.lateMinutes > 0
                  ? (
                      'Late ${Clock.duration(record.lateMinutes)}',
                      StatusTone.warning
                    )
                  : ('On time', StatusTone.success)
              : (null, StatusTone.neutral);

      final (clockOutSub, clockOutTone) = clockOutPending
          ? ('Pending', StatusTone.warning)
          : record?.clockOutAt != null && record?.workMinutes != null
              ? (Clock.duration(record!.workMinutes!), StatusTone.neutral)
              : (null, StatusTone.neutral);

      body = Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!schedule.scheduled) ...[
            Text('No shift today',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                )),
            const SizedBox(height: 6),
            Text(
              'Enjoy your day off. Tap Attendance today to view history.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ] else ...[
            Text(
                '${Clock.hm(schedule.startsAt!, tz)} \u2013 ${Clock.hm(schedule.endsAt!, tz)}${overnight ? ' (+1d)' : ''}',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 26,
                    height: 1.2,
                    letterSpacing: -0.6,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [ui.FontFeature.tabularFigures()])),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _MetaTag(
                    icon: Icons.schedule_outlined,
                    label: schedule.shiftName ?? 'Shift'),
                if (officeName != null) ...[
                  Text('·',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant)),
                  _MetaTag(icon: Icons.location_on_outlined, label: officeName),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(KnectRadius.control),
                border: Border.all(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _AttendanceTime(
                        label: 'Clock in',
                        time: clockInTime,
                        sublabel: clockInSub,
                        subtone: clockInTone,
                        timezone: tz,
                      ),
                    ),
                    VerticalDivider(
                        width: 1, thickness: 1, color: colors.outlineVariant),
                    Expanded(
                      child: _AttendanceTime(
                        label: 'Clock out',
                        time: clockOutTime,
                        sublabel: clockOutSub,
                        subtone: clockOutTone,
                        timezone: tz,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _ClockButtons(next: next.action, needsClockIn: today.needsClockIn),
            if (next.action == null) ...[
              const SizedBox(height: 10),
              Text(
                status,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ],
        ]),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KnectRadius.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
            child: LayoutBuilder(builder: (context, constraints) {
              final heading = TextButton(
                key: const Key('home.liveAttendance'),
                style: TextButton.styleFrom(
                    foregroundColor: colors.onSurfaceVariant,
                    textStyle: theme.textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 44)),
                onPressed: () => pushPage(context, const AttendanceScreen()),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(child: Text('Attendance today')),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right, size: 16),
                ]),
              );
              final badge = summary == null
                  ? const SizedBox.shrink()
                  : _AttendanceStatusPill(summary, tone: summaryTone);
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading,
                      if (summary != null)
                        Padding(
                            padding: const EdgeInsets.only(left: 8, bottom: 8),
                            child: badge)
                    ]);
              }
              return Row(children: [
                Expanded(
                    child:
                        Align(alignment: Alignment.centerLeft, child: heading)),
                badge
              ]);
            }),
          ),
          if (state is AsyncError<TodayStatus> && today != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(KnectRadius.control),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Could not refresh attendance. Showing last loaded data.',
                          key: const Key('home.attendanceRefreshError'),
                          style: theme.textTheme.bodySmall),
                      Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            key: const Key('home.retryAttendance'),
                            onPressed: context.read<TodayCubit>().load,
                            child: const Text('Retry'),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          body,
        ],
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _AttendanceStatusPill extends StatelessWidget {
  const _AttendanceStatusPill(this.label, {required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (bg, fg, dot) = switch (tone) {
      StatusTone.success => (
          dark ? const Color(0xFF133524) : const Color(0xFFDCFCE7),
          dark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
          dark ? const Color(0xFF22C55E) : const Color(0xFF16A34A),
        ),
      StatusTone.warning => (
          dark ? const Color(0xFF3B2A10) : const Color(0xFFFEF3C7),
          dark ? const Color(0xFFFDE68A) : const Color(0xFF854D0E),
          dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
        ),
      StatusTone.danger => (
          colors.errorContainer,
          colors.onErrorContainer,
          colors.error,
        ),
      StatusTone.neutral => (
          dark ? const Color(0xFF262238) : const Color(0xFFF2F0FA),
          dark ? const Color(0xFFD4D0E5) : const Color(0xFF4B4563),
          colors.primary,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(KnectRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockButtons extends StatelessWidget {
  const _ClockButtons({required this.next, required this.needsClockIn});
  final ClockAction? next;
  final bool needsClockIn;

  @override
  Widget build(BuildContext context) {
    final clockIn = needsClockIn;
    return FilledButton.icon(
      key: Key(clockIn ? 'home.clockIn' : 'home.clockOut'),
      onPressed: next == null ? null : () => openClock(context, next!),
      style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KnectRadius.control))),
      icon:
          Icon(clockIn ? Icons.login_rounded : Icons.logout_rounded, size: 19),
      label: Text(clockIn ? 'Clock In' : 'Clock Out'),
    );
  }
}

/* Apps */

class _App {
  const _App(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _AppTile extends StatelessWidget {
  const _AppTile(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: KnectFeatureIcon(
                icon: icon, size: 24, color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _AppGrid extends StatelessWidget {
  const _AppGrid({required this.apps});

  final List<_App> apps;

  @override
  Widget build(BuildContext context) {
    // Show at most 8 slots. If everything fits, show it all; otherwise show the
    // first 7 real shortcuts and make slot 8 "All Apps" (opens a bottom sheet
    // with the full grid).
    final overflow = apps.length > 8;
    final visible = overflow ? apps.take(7).toList() : apps;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _HomeSectionHeader(
          title: 'Services', onAction: () => _showAllApps(context, apps)),
      GridView.count(
        crossAxisCount: MediaQuery.textScalerOf(context).scale(14) > 21 ? 2 : 4,
        shrinkWrap: true,
        padding: const EdgeInsets.only(top: 6),
        physics: const NeverScrollableScrollPhysics(),
        mainAxisExtent:
            (64 + 44 * MediaQuery.textScalerOf(context).scale(14) / 14)
                .ceilToDouble(),
        children: [
          for (final app in visible)
            KeyedSubtree(
                key: Key('home.app.${app.label}'),
                child: _AppTile(
                    icon: app.icon, label: app.label, onTap: app.onTap)),
          if (overflow)
            KeyedSubtree(
                key: const Key('home.app.All Apps'),
                child: _AppTile(
                    icon: Icons.apps_outlined,
                    label: 'All Apps',
                    onTap: () => _showAllApps(context, apps))),
        ],
      ),
    ]);
  }

  void _showAllApps(BuildContext context, List<_App> apps) {
    showKnectBottomSheet<void>(context,
        title: 'All apps',
        child: Builder(
          builder: (sheetContext) => GridView.count(
            crossAxisCount:
                MediaQuery.textScalerOf(context).scale(14) > 21 ? 2 : 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisExtent:
                (64 + 44 * MediaQuery.textScalerOf(context).scale(14) / 14)
                    .ceilToDouble(),
            children: [
              for (final app in apps)
                KeyedSubtree(
                  key: Key('home.allApps.${app.label}'),
                  child: _AppTile(
                      icon: app.icon,
                      label: app.label,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        app.onTap();
                      }),
                )
            ],
          ),
        ));
  }
}

/* Announcements */

/// Home preview of the latest published announcements: a section header with a
/// "View all" action and the latest two to three items, each a compact row with
/// subtle dividers. Backed by the Home-scoped [AnnouncementsCubit].
class _AnnouncementsPreview extends StatelessWidget {
  const _AnnouncementsPreview();

  @override
  Widget build(BuildContext context) {
    final tz = context.select(
      (AuthCubit auth) => auth.state.user?.organization.timezone,
    );
    final state = context.watch<AnnouncementsCubit>().state;
    final announcements = state.valueOrPrevious;

    Widget content;
    if (announcements == null) {
      content = state is AsyncError<List<Announcement>>
          ? ErrorView(
              message: failureMessage(state.failure),
              onRetry: context.read<AnnouncementsCubit>().load)
          : const Padding(
              padding: EdgeInsets.all(16), child: SkeletonBox(height: 80));
    } else if (announcements.isEmpty) {
      content = const EmptyView(
          icon: Icons.campaign_outlined,
          title: 'No announcements',
          message: 'Company updates will appear here.');
    } else {
      final latest = announcements.take(3).toList();
      content = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < latest.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _PreviewRow(announcement: latest[i], tz: tz),
            ],
          ]));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _HomeSectionHeader(
          title: 'Announcements',
          actionKey: const Key('home.announcements.viewAll'),
          onAction: () => pushPage(context, const AnnouncementsScreen())),
      Card(
          margin: EdgeInsets.zero,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: double.infinity, child: content)),
    ]);
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.announcement, required this.tz});

  final Announcement announcement;
  final String? tz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final author = announcement.authorName;
    final date = Clock.shortDate(Clock.toZone(announcement.displayDate, tz));
    final subtitle =
        author != null && author.isNotEmpty ? '$author · $date' : date;
    return InkWell(
      key: Key('home.announcement.${announcement.id}'),
      onTap: () => pushPage(
        context,
        AnnouncementDetailScreen(announcement: announcement),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InitialsAvatar(name: author ?? 'Announcement', radius: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (announcement.bodyText.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      announcement.bodyText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* Direct reports */

class _DirectReports extends StatelessWidget {
  const _DirectReports({required this.myEmployeeId});

  final String? myEmployeeId;

  @override
  Widget build(BuildContext context) {
    final me = myEmployeeId;
    final people = context.watch<DirectoryCubit>().state.valueOrPrevious;
    if (me == null || people == null) return const SizedBox.shrink();
    final List<Colleague> reports =
        people.where((person) => person.managerId == me).toList();
    if (reports.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    const shown = 5;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My direct reports',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    key: const Key('home.viewActivity'),
                    onPressed: () =>
                        pushPage(context, TeamActivityScreen(reports: reports)),
                    child: const Text('View activity'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final person in reports.take(shown))
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Tooltip(
                        message: person.fullName,
                        child: ProfilePhotoAvatar(
                            name: person.fullName,
                            photoUrl: person.profilePhotoUrl,
                            radius: 24),
                      ),
                    ),
                  if (reports.length > shown)
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        '+${reports.length - shown}',
                        style: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceTime extends StatelessWidget {
  const _AttendanceTime({
    required this.label,
    required this.time,
    required this.sublabel,
    required this.subtone,
    required this.timezone,
  });

  final String label;
  final DateTime? time;
  final String? sublabel;
  final StatusTone subtone;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final subColor = switch (subtone) {
      StatusTone.success =>
        dark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
      StatusTone.warning =>
        dark ? const Color(0xFFFDE68A) : const Color(0xFF854D0E),
      StatusTone.danger => colors.error,
      StatusTone.neutral => colors.onSurfaceVariant,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                time == null ? '--:--' : Clock.hm(time!, timezone),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color:
                      time == null ? colors.onSurfaceVariant : colors.onSurface,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
              if (sublabel != null)
                Text(
                  sublabel!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: subColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentRequests extends StatelessWidget {
  const _RecentRequests();
  @override
  Widget build(BuildContext context) {
    final state = context.watch<RequestsCubit>().state;
    final overview = state.valueOrPrevious;
    final theme = Theme.of(context);
    Widget content;
    if (overview == null) {
      content = state is AsyncError<RequestsOverview>
          ? ErrorView(
              message: failureMessage(state.failure),
              onRetry: context.read<RequestsCubit>().load)
          : const Padding(
              padding: EdgeInsets.all(16), child: SkeletonBox(height: 64));
    } else {
      final requests = <EmployeeRequest>[
        ...overview.leave,
        ...overview.overtime,
        ...overview.corrections
      ]..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
      content = requests.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.inbox_outlined,
                      size: 22,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('No requests yet',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'Your submitted requests will appear here.',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Column(children: [
              for (var i = 0; i < requests.take(2).length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Builder(builder: (context) {
                  final request = requests[i];
                  final (title, subtitle, icon, type) = switch (request) {
                    LeaveRequest r => (
                        r.leaveTypeName,
                        '${Clock.shortDate(r.startDate)} \u2013 ${Clock.shortDate(r.endDate)}',
                        Icons.event_outlined,
                        'LEAVE_REQUEST'
                      ),
                    OvertimeRequest r => (
                        'Overtime',
                        '${Clock.shortDate(r.date)} \u2013 ${Clock.duration(r.requestedMinutes)}',
                        Icons.more_time_outlined,
                        'OVERTIME_REQUEST'
                      ),
                    CorrectionRequest r => (
                        'Attendance correction',
                        Clock.shortDate(r.date),
                        Icons.edit_calendar_outlined,
                        'ATTENDANCE_CORRECTION'
                      ),
                  };
                  return InkWell(
                      key: Key('home.request.${request.id}'),
                      onTap: () => pushPage(
                          context,
                          RequestTargetScreen(
                              target: RequestTarget(
                                  type: type,
                                  id: request.id,
                                  approvalId: request.approvalId))),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: LayoutBuilder(builder: (context, constraints) {
                          final compact = constraints.maxWidth >= 300 &&
                              MediaQuery.textScalerOf(context).scale(14) <= 18;
                          return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(icon,
                                    size: 22, color: theme.colorScheme.primary),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(title,
                                          style: theme.textTheme.titleSmall),
                                      const SizedBox(height: 4),
                                      Text(subtitle,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color: theme.colorScheme
                                                      .onSurfaceVariant)),
                                      if (!compact) ...[
                                        const SizedBox(height: 8),
                                        StatusChip.approval(request.status)
                                      ],
                                    ])),
                                if (compact) ...[
                                  const SizedBox(width: 12),
                                  StatusChip.approval(request.status)
                                ],
                              ]);
                        }),
                      ));
                }),
              ]
            ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _HomeSectionHeader(
          title: 'Recent requests',
          onAction: () => context.go(AppRoutes.requests)),
      Card(
          margin: EdgeInsets.zero,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: double.infinity, child: content)),
    ]);
  }
}

class _HomeSectionHeader extends StatelessWidget {
  const _HomeSectionHeader(
      {required this.title, required this.onAction, this.actionKey});
  final String title;
  final VoidCallback onAction;
  final Key? actionKey;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700))),
        TextButton(
            key: actionKey,
            onPressed: onAction,
            style: TextButton.styleFrom(
                textStyle: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.only(left: 12)),
            child: const Text('View all')),
      ]);
}
