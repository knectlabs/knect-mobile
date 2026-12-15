import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/async/async_value.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/profile_photo_avatar.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/state_views.dart';
import '../../announcements/application/announcements_cubit.dart';
import '../../announcements/data/announcements_repository.dart';
import '../../announcements/presentation/announcement_detail_screen.dart';
import '../../announcements/presentation/announcements_screen.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../attendance/presentation/clock_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../../documents/presentation/my_documents_screen.dart';
import '../../employee/data/directory_repository.dart';
import '../../employee/presentation/team_activity_screen.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../payroll/presentation/payslips_screen.dart';
import '../../performance/presentation/my_goals_screen.dart';
import '../../performance/presentation/my_reviews_screen.dart';
import '../../reimbursement/presentation/reimbursements_screen.dart';
import '../../requests/application/requests_cubit.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/presentation/request_forms.dart';
import '../../requests/presentation/requests_screen.dart';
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
    final greeting = KnectSkyPalette.greetingForHour(hour);

    // First 7 shortcuts + All Apps in slot 8; full list opens in All Apps sheet.
    final apps = <_App>[
      _App(KnectDuoIconName.treePalm, 'Time Off',
          () => pushPage(context, const LeaveFormScreen())),
      _App(KnectDuoIconName.scanFace, 'Live Attendance',
          () => pushPage(context, const AttendanceScreen())),
      _App(KnectDuoIconName.timer, 'Overtime',
          () => pushPage(context, const OvertimeFormScreen())),
      _App(KnectDuoIconName.filePenLine, 'Correction',
          () => pushPage(context, const CorrectionFormScreen())),
      _App(KnectDuoIconName.history, 'Attendance Log',
          () => pushPage(context, const AttendanceLogScreen())),
      _App(KnectDuoIconName.clipboardList, 'My Requests',
          () => context.go(AppRoutes.requests)),
      _App(KnectDuoIconName.wallet, 'Payslip',
          () => pushPage(context, const PayslipsScreen())),
      _App(KnectDuoIconName.receiptText, 'Reimbursement',
          () => pushPage(context, const ReimbursementsScreen())),
      _App(KnectDuoIconName.target, 'My Goals',
          () => pushPage(context, const MyGoalsScreen())),
      _App(KnectDuoIconName.messageSquareText, 'My Reviews',
          () => pushPage(context, const MyReviewsScreen())),
      _App(KnectDuoIconName.folder, 'Documents',
          () => pushPage(context, const MyDocumentsScreen())),
      _App(KnectDuoIconName.megaphone, 'News',
          () => pushPage(context, const AnnouncementsScreen())),
      if (canApprove(user?.role))
        _App(KnectDuoIconName.clipboardList, 'Approvals',
            () => pushPage(context, const ApprovalsScreen())),
    ];

    return BlocProvider(
      create: (context) => AnnouncementsCubit(
        context.read<AnnouncementsRepository>(),
        pageSize: 3,
      ),
      child: Builder(
        builder: (context) {
          return Scaffold(
            body: KnectPageBackground(
              child: SafeArea(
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
                    padding: const EdgeInsets.fromLTRB(19, 14, 19, 28),
                    children: [
                      // Top bar: knect. wordmark + avatar (notifications live in Inbox tab)
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            const Expanded(child: KnectWordmark(size: 30)),
                            GestureDetector(
                              onTap: () => context.go(AppRoutes.account),
                              child: Tooltip(
                                message: 'Account',
                                child: ProfilePhotoAvatar(
                                  name: name,
                                  photoUrl: profile?.profilePhotoUrl,
                                  radius: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Greeting + Name + Date
                      Text(
                        greeting,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final dateWidget = Text(
                            Clock.date(
                              Clock.today(user?.organization.timezone),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          );
                          final nameWidget = profile == null &&
                                  profileState is AsyncLoading
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 4),
                                  child: SkeletonBox(width: 180, height: 28),
                                )
                              : Text(
                                  name,
                                  key: const Key('home.name'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.headlineMedium,
                                );
                          if (constraints.maxWidth < 300 ||
                              MediaQuery.textScalerOf(context).scale(14) > 18) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                nameWidget,
                                const SizedBox(height: 4),
                                dateWidget,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(child: nameWidget),
                              const SizedBox(width: 10),
                              dateWidget,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      // Animated Sky Hero Card (Shift & Attendance)
                      const _ShiftCard(),
                      // Manager direct reports (if any)
                      _DirectReports(myEmployeeId: profile?.id),
                      // Services 4-col grid
                      _AppGrid(apps: apps),
                      // Recent requests
                      const _RecentRequests(),
                      // Announcements preview
                      const _AnnouncementsPreview(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/* Shift schedule (KnectSkyHeroCard) */

class _ShiftCard extends StatelessWidget {
  const _ShiftCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = context.watch<TodayCubit>().state;
    final today = state.valueOrPrevious;

    if (today == null) {
      if (state is AsyncError<TodayStatus>) {
        return KnectCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                "Today's schedule could not load.\n${failureMessage(state.failure)}",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: context.read<TodayCubit>().load,
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }
      return const KnectCard(
        padding: EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonBox(height: 22, width: 110),
            SizedBox(height: 10),
            SkeletonBox(height: 30, width: 176),
            SizedBox(height: 8),
            SkeletonBox(height: 14, width: 200),
            SizedBox(height: 16),
            SkeletonBox(height: 52),
            SizedBox(height: 14),
            SkeletonBox(height: 46),
          ],
        ),
      );
    }

    final schedule = today.schedule;
    final tz = schedule.timezone;
    final next = today.next(DateTime.now());
    final record = today.record;
    final officeName = schedule.office?.name ?? schedule.officeName;
    final overnight = schedule.startsAt != null &&
        schedule.endsAt != null &&
        Clock.toZone(schedule.endsAt!, tz).day !=
            Clock.toZone(schedule.startsAt!, tz).day;

    final (summary, dotColor) = today.schedule.pendingClockIn != null ||
            today.schedule.pendingClockOut != null
        ? ('Pending approval', const Color(0xFFFFD25A))
        : today.hasClockOut
            ? ('Completed', KnectColors.mintDot)
            : today.hasClockIn
                ? ('Clocked in', KnectColors.mintDot)
                : today.schedule.scheduled
                    ? ('Not clocked in', const Color(0xCCFFFFFF))
                    : ('Day off', const Color(0xCCFFFFFF));

    final clockInPending =
        record?.clockInAt == null && schedule.pendingClockIn != null;
    final clockOutPending =
        record?.clockOutAt == null && schedule.pendingClockOut != null;
    final clockInTime =
        record?.clockInAt ?? schedule.pendingClockIn?.occurredAt;
    final clockOutTime =
        record?.clockOutAt ?? schedule.pendingClockOut?.occurredAt;

    final clockInSub = clockInPending
        ? 'Pending'
        : record?.clockInAt != null
            ? (record!.lateMinutes > 0
                ? 'Late ${Clock.duration(record.lateMinutes)}'
                : 'On time')
            : null;

    final clockOutSub = clockOutPending
        ? 'Pending'
        : record?.clockOutAt != null && record?.workMinutes != null
            ? Clock.duration(record!.workMinutes!)
            : null;

    final utc = 'UTC+${Clock.offsetOf(tz).inHours}';
    final statusMsg = record?.clockOutAt != null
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cached-data refresh failure banner with working Retry
        if (state is AsyncError<TodayStatus>)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 6),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(KnectRadius.field),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Could not refresh attendance. Showing last loaded data.',
                      key: const Key('home.attendanceRefreshError'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const Key('home.retryAttendance'),
                        onPressed: context.read<TodayCubit>().load,
                        child: const Text('Retry'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        KnectSkyHeroCard(
          builder: (context, accentColor, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tappable header -> Live Attendance
              GestureDetector(
                key: const Key('home.liveAttendance'),
                behavior: HitTestBehavior.opaque,
                onTap: () => pushPage(context, const AttendanceScreen()),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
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
                    const SizedBox(height: 8),
                    if (!schedule.scheduled) ...[
                      const Text(
                        'No shift today',
                        style: TextStyle(
                          fontFamily: KnectTypography.fontFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Enjoy your day off · Tap to view attendance',
                        style: TextStyle(
                          fontFamily: KnectTypography.fontFamily,
                          fontSize: 13,
                          color: Color(0xE8EEECFF),
                        ),
                      ),
                    ] else ...[
                      Text(
                        '${Clock.hm(schedule.startsAt!, tz)} \u2013 ${Clock.hm(schedule.endsAt!, tz)}${overnight ? ' (+1d)' : ''}',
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
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              [
                                schedule.shiftName ?? 'Regular Shift',
                                if (officeName != null) officeName,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: KnectTypography.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xF0EEECFF),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (schedule.scheduled) ...[
                // Split divider (.split)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 15),
                  padding: const EdgeInsets.only(top: 11),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0x42FFFFFF), width: 1),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final inTile = _HeroSplitTime(
                        label: 'Clock in',
                        time: clockInTime == null
                            ? '--:--'
                            : Clock.hm(clockInTime, tz),
                        badge: clockInSub,
                      );
                      final outTile = _HeroSplitTime(
                        label: 'Clock out',
                        time: clockOutTime == null
                            ? '--:--'
                            : Clock.hm(clockOutTime, tz),
                        badge: clockOutSub,
                      );
                      if (constraints.maxWidth < 240 ||
                          MediaQuery.textScalerOf(context).scale(14) > 20) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            inTile,
                            const SizedBox(height: 10),
                            outTile,
                          ],
                        );
                      }
                      return IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: inTile),
                            Container(
                              width: 1,
                              color: const Color(0x42FFFFFF),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 18),
                                child: outTile,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                // White CTA button with dynamic sky accentColor
                _ClockHeroButton(
                  next: next.action,
                  needsClockIn: today.needsClockIn,
                  accentColor: accentColor,
                ),
                if (next.action == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    statusMsg,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: KnectTypography.fontFamily,
                      fontSize: 12,
                      color: Color(0xE0EEECFF),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroSplitTime extends StatelessWidget {
  const _HeroSplitTime({
    required this.label,
    required this.time,
    this.badge,
  });

  final String label;
  final String time;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: KnectTypography.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: Color(0xFFEEECFF),
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              time,
              style: const TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
            if (badge != null)
              Text(
                badge!,
                style: const TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFCCFFEB),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ClockHeroButton extends StatelessWidget {
  const _ClockHeroButton({
    required this.next,
    required this.needsClockIn,
    required this.accentColor,
  });

  final ClockAction? next;
  final bool needsClockIn;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final clockIn = needsClockIn;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(KnectRadius.heroButton),
        boxShadow: next != null
            ? const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: FilledButton.icon(
        key: Key(clockIn ? 'home.clockIn' : 'home.clockOut'),
        onPressed: next == null ? null : () => openClock(context, next!),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          backgroundColor: Colors.white,
          foregroundColor: accentColor,
          disabledBackgroundColor: const Color(0x38FFFFFF),
          disabledForegroundColor: const Color(0xCCFFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.heroButton),
          ),
          textStyle: const TextStyle(
            fontFamily: KnectTypography.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: Icon(
          clockIn ? Icons.login_rounded : Icons.logout_rounded,
          size: 19,
        ),
        label: Text(clockIn ? 'Clock in' : 'Clock out'),
      ),
    );
  }
}

/* Services grid */

class _App {
  const _App(this.icon, this.label, this.onTap);

  final KnectDuoIconName icon;
  final String label;
  final VoidCallback onTap;
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final KnectDuoIconName icon;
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
          const SizedBox(height: 4),
          SizedBox(
            width: 46,
            height: 46,
            child: Center(child: KnectDuoIcon(icon, size: 42)),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
              color: theme.colorScheme.onSurface,
            ),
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
    final overflow = apps.length > 8;
    final visible = overflow ? apps.take(7).toList() : apps;
    final textScale = MediaQuery.textScalerOf(context).scale(14);
    final cols = textScale > 21 ? 2 : 4;
    final tileExtent = (60 + 36 * textScale / 14).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KnectSectionHeader(
          title: 'Services',
          actionLabel: 'View all',
          onAction: () => _showAllApps(context, apps),
        ),
        GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 2),
          mainAxisSpacing: 8,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisExtent: tileExtent,
          children: [
            for (final app in visible)
              KeyedSubtree(
                key: Key('home.app.${app.label}'),
                child: _AppTile(
                  icon: app.icon,
                  label: app.label,
                  onTap: app.onTap,
                ),
              ),
            if (overflow)
              KeyedSubtree(
                key: const Key('home.app.All Apps'),
                child: _AppTile(
                  icon: KnectDuoIconName.layoutGrid,
                  label: 'All Apps',
                  onTap: () => _showAllApps(context, apps),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _showAllApps(BuildContext context, List<_App> apps) {
    final textScale = MediaQuery.textScalerOf(context).scale(14);
    final cols = textScale > 21 ? 2 : 4;
    final tileExtent = (60 + 36 * textScale / 14).ceilToDouble();
    showKnectBottomSheet<void>(
      context,
      title: 'All apps',
      child: Builder(
        builder: (sheetContext) => GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          mainAxisSpacing: 8,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisExtent: tileExtent,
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
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/* Announcements preview */

class _AnnouncementsPreview extends StatelessWidget {
  const _AnnouncementsPreview();

  static const _previewIcons = [
    KnectDuoIconName.megaphone,
    KnectDuoIconName.calendarDays,
    KnectDuoIconName.receiptText,
    KnectDuoIconName.target,
  ];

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
              onRetry: context.read<AnnouncementsCubit>().load,
            )
          : const Padding(
              padding: EdgeInsets.all(16),
              child: SkeletonBox(height: 80),
            );
    } else if (announcements.isEmpty) {
      content = const EmptyView(
        icon: Icons.campaign_outlined,
        title: 'No announcements',
        message: 'Company updates will appear here.',
      );
    } else {
      final latest = announcements.take(3).toList();
      content = Column(
        children: [
          for (var i = 0; i < latest.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            _PreviewRow(
              announcement: latest[i],
              tz: tz,
              duoIcon: _previewIcons[i % _previewIcons.length],
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KnectSectionHeader(
          title: 'Announcements',
          actionLabel: 'View all',
          onAction: () => pushPage(context, const AnnouncementsScreen()),
        ),
        KeyedSubtree(
          key: const Key('home.announcements.viewAll'),
          child: KnectCard(child: SizedBox(width: double.infinity, child: content)),
        ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.announcement,
    required this.tz,
    required this.duoIcon,
  });

  final Announcement announcement;
  final String? tz;
  final KnectDuoIconName duoIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final author = announcement.authorName;
    final date = Clock.shortDate(Clock.toZone(announcement.displayDate, tz));
    final subtitle =
        author != null && author.isNotEmpty ? '$author  ·  $date' : date;
    return InkWell(
      key: Key('home.announcement.${announcement.id}'),
      onTap: () => pushPage(
        context,
        AnnouncementDetailScreen(announcement: announcement),
      ),
      child: Padding(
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
                  Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/* Direct reports (Manager) */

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'My direct reports',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton(
                key: const Key('home.viewActivity'),
                onPressed: () =>
                    pushPage(context, TeamActivityScreen(reports: reports)),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  minimumSize: const Size(44, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('View activity'),
              ),
            ],
          ),
        ),
        KnectCard(
          padding: const EdgeInsets.all(17),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (var i = 0; i < reports.take(shown).length; i++)
                Tooltip(
                  message: reports[i].fullName,
                  child: reports[i].profilePhotoUrl != null &&
                          reports[i].profilePhotoUrl!.isNotEmpty
                      ? ProfilePhotoAvatar(
                          name: reports[i].fullName,
                          photoUrl: reports[i].profilePhotoUrl,
                          radius: 20,
                        )
                      : InitialsAvatar(
                          name: reports[i].fullName,
                          radius: 20,
                          tint: KnectTint.byIndex(i),
                        ),
                ),
              if (reports.length > shown)
                CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    '+${reports.length - shown}',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/* Recent requests */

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
              onRetry: context.read<RequestsCubit>().load,
            )
          : const Padding(
              padding: EdgeInsets.all(16),
              child: SkeletonBox(height: 64),
            );
    } else {
      final requests = <EmployeeRequest>[
        ...overview.leave,
        ...overview.overtime,
        ...overview.corrections,
      ]..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
      content = requests.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const KnectDuoIcon(KnectDuoIconName.clipboardList, size: 36),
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
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < requests.take(2).length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  Builder(
                    builder: (context) {
                      final request = requests[i];
                      final (title, subtitle, duoIcon, type) = switch (request) {
                        LeaveRequest r => (
                            r.leaveTypeName,
                            '${Clock.shortDate(r.startDate)} \u2013 ${Clock.shortDate(r.endDate)}  ·  ${r.requestedDays} ${r.requestedDays == 1 ? 'day' : 'days'}',
                            KnectDuoIconName.treePalm,
                            'LEAVE_REQUEST'
                          ),
                        OvertimeRequest r => (
                            'Overtime',
                            '${Clock.shortDate(r.date)}  ·  ${Clock.duration(r.requestedMinutes)}',
                            KnectDuoIconName.timer,
                            'OVERTIME_REQUEST'
                          ),
                        CorrectionRequest r => (
                            'Attendance correction',
                            Clock.shortDate(r.date),
                            KnectDuoIconName.filePenLine,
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
                              approvalId: request.approvalId,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 15,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final compact = constraints.maxWidth >= 280 &&
                                  MediaQuery.textScalerOf(context).scale(14) <=
                                      18;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  KnectDuoIcon(duoIcon, size: 34),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          subtitle,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        if (!compact) ...[
                                          const SizedBox(height: 8),
                                          StatusChip.approval(request.status),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (compact) ...[
                                    const SizedBox(width: 10),
                                    StatusChip.approval(request.status),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KnectSectionHeader(
          title: 'Recent requests',
          actionLabel: 'View all',
          onAction: () => context.go(AppRoutes.requests),
        ),
        KnectCard(child: SizedBox(width: double.infinity, child: content)),
      ],
    );
  }
}
