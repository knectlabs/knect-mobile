import 'request_attachments.dart';
import 'package:flutter/material.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/detail_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/time/format.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../application/requests_cubit.dart';
import '../data/requests_repository.dart';
import 'request_forms.dart';
import '../../approvals/data/approvals_repository.dart';
import '../../attendance/presentation/attendance_screen.dart';

enum _Kind { leave, overtime, correction }

/// Requests tab: leave balances, own requests, and the approval inbox entry.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({this.target, super.key});

  /// Set when the screen was opened from a notification deep link.
  final RequestTarget? target;

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  _Kind _kind = _Kind.leave;

  @override
  void initState() {
    super.initState();
    final target = widget.target;
    if (target == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) pushPage(context, RequestTargetScreen(target: target));
    });
  }

  Future<void> _new() async {
    final selected = await showKnectBottomSheet<_Kind>(
      context,
      title: 'New request',
      child: Builder(
          builder: (sheetContext) => SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: KnectSpacing.lg),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in const [
                        (_Kind.leave, KnectDuoIconName.treePalm, 'Leave'),
                        (_Kind.overtime, KnectDuoIconName.timer, 'Overtime'),
                        (
                          _Kind.correction,
                          KnectDuoIconName.filePenLine,
                          'Attendance correction'
                        )
                      ])
                        KnectCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          onTap: () => Navigator.pop(sheetContext, item.$1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              KnectDuoIcon(item.$2, size: 34),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.$3,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                    ]),
              ))),
    );
    if (selected == null || !mounted) return;
    setState(() => _kind = selected);
    final page = switch (selected) {
      _Kind.leave => const LeaveFormScreen(),
      _Kind.overtime => const OvertimeFormScreen(),
      _Kind.correction => const CorrectionFormScreen(),
    };
    await pushPage<bool>(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<RequestsCubit>().state;
    final role = context.select((AuthCubit cubit) => cubit.state.user?.role);

    final actionLabel = switch (_kind) {
      _Kind.leave => 'Request leave',
      _Kind.overtime => 'Request overtime',
      _Kind.correction => 'Correct attendance',
    };

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LargeTitle('Requests'),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: context.read<RequestsCubit>().load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      if (canApprove(role)) ...[
                        KnectCard(
                          onTap: () =>
                              pushPage(context, const ApprovalsScreen()),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              const KnectDuoIcon(
                                KnectDuoIconName.clipboardList,
                                size: 34,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Approval inbox',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Requests from your team',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      KnectPillTabs(
                        labels: const ['Leave', 'Overtime', 'Correction'],
                        selectedIndex: _kind.index,
                        onChanged: (idx) =>
                            setState(() => _kind = _Kind.values[idx]),
                      ),
                      const SizedBox(height: 6),
                      AsyncView(
                        value: state,
                        onRetry: context.read<RequestsCubit>().load,
                        loading: const SizedBox(
                          height: 320,
                          child: SkeletonList(count: 3),
                        ),
                        builder: (overview) => switch (_kind) {
                          _Kind.leave => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (overview.balances.isNotEmpty) ...[
                                  const KnectSectionHeader(
                                    title: 'Leave balances',
                                  ),
                                  _Balances(balances: overview.balances),
                                ],
                                const KnectSectionHeader(
                                  title: 'Request history',
                                ),
                                _RequestList(
                                  requests: overview.leave,
                                  empty: 'No leave requests yet',
                                ),
                              ],
                            ),
                          _Kind.overtime => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const KnectSectionHeader(
                                  title: 'Request history',
                                ),
                                _RequestList(
                                  requests: overview.overtime,
                                  empty: 'No overtime requests yet',
                                ),
                              ],
                            ),
                          _Kind.correction => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const KnectSectionHeader(
                                  title: 'Request history',
                                ),
                                _RequestList(
                                  requests: overview.corrections,
                                  empty: 'No corrections yet',
                                ),
                              ],
                            ),
                        },
                      ),
                    ],
                  ),
                ),
              ),
              StickyBottomAction(
                child: FilledButton.icon(
                  key: const Key('requests.new'),
                  onPressed: _new,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loads a request by ID, so a notification can open an item beyond the list's
/// first page and always shows the server's latest approval status.
class RequestTargetScreen extends StatefulWidget {
  const RequestTargetScreen({required this.target, super.key});

  final RequestTarget target;

  @override
  State<RequestTargetScreen> createState() => _RequestTargetScreenState();
}

class _RequestTargetScreenState extends State<RequestTargetScreen> {
  late Future<EmployeeRequest> _request;

  @override
  void initState() {
    super.initState();
    if (widget.target.type != 'ATTENDANCE_LOCATION') {
      _request = context.read<RequestsRepository>().request(widget.target);
    }
  }

  void _retry() => setState(
        () => _request =
            context.read<RequestsRepository>().request(widget.target),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.target.type == 'ATTENDANCE_LOCATION') {
      final id = widget.target.approvalId;
      return id == null || id.isEmpty
          ? const AttendanceLogScreen()
          : _LocationApprovalDetail(approvalId: id);
    }
    final repository = context.read<RequestsRepository>();
    return FutureBuilder<EmployeeRequest>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Request')),
            body: ErrorView(
              message: failureMessage(apiFailureOf(snapshot.error!)),
              onRetry: _retry,
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final request = snapshot.data!;
        return Scaffold(
          appBar: AppBar(title: const Text('Request details')),
          body: _RequestDetail(
            request: request,
            title: _title(context, request),
            subtitle: _subtitle(context, request),
            requests: context.read<RequestsCubit>(),
            repository: repository,
          ),
        );
      },
    );
  }
}

class _LocationApprovalDetail extends StatefulWidget {
  const _LocationApprovalDetail({required this.approvalId});
  final String approvalId;

  @override
  State<_LocationApprovalDetail> createState() =>
      _LocationApprovalDetailState();
}

class _LocationApprovalDetailState extends State<_LocationApprovalDetail> {
  late Future<Approval> _approval;

  @override
  void initState() {
    super.initState();
    _approval = context.read<ApprovalsRepository>().get(widget.approvalId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Attendance request')),
        body: FutureBuilder<Approval>(
          future: _approval,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ErrorView(
                message: failureMessage(apiFailureOf(snapshot.error!)),
                onRetry: () => setState(() => _approval =
                    context.read<ApprovalsRepository>().get(widget.approvalId)),
              );
            }
            final approval = snapshot.data;
            if (approval == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(approval.title ?? 'Outside location attendance',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Align(
                    alignment: Alignment.centerLeft,
                    child: StatusChip.approval(approval.status)),
                const SizedBox(height: 20),
                DetailGroup(children: [
                  if (approval.subtitle case final String subtitle)
                    DetailRow(
                        icon: Icons.schedule_outlined,
                        label: 'When',
                        value: subtitle),
                  if (approval.reason case final String reason)
                    DetailRow(
                        icon: Icons.notes_outlined,
                        label: 'Notes',
                        value: reason),
                  if (approval.comment case final String comment)
                    DetailRow(
                        icon: Icons.comment_outlined,
                        label: 'Approver comment',
                        value: comment),
                ]),
                const SizedBox(height: 20),
                OutlinedButton(
                    onPressed: () =>
                        pushPage(context, const AttendanceLogScreen()),
                    child: const Text('View attendance log')),
              ],
            );
          },
        ),
      );
}

class _Balances extends StatelessWidget {
  const _Balances({required this.balances});

  final List<LeaveBalance> balances;

  static const _tints = [
    KnectTint.purple,
    KnectTint.green,
    KnectTint.blue,
    KnectTint.amber,
  ];

  static KnectDuoIconName _iconFor(LeaveBalance b, int index) {
    final lower = b.leaveTypeName.toLowerCase();
    if (lower.contains('sick') || lower.contains('sakit')) {
      return KnectDuoIconName.heartPulse;
    }
    if (lower.contains('annual') || lower.contains('tahunan')) {
      return KnectDuoIconName.treePalm;
    }
    return index.isEven ? KnectDuoIconName.treePalm : KnectDuoIconName.calendarDays;
  }

  Widget _buildCard(BuildContext context, LeaveBalance balance, int index) {
    final tint = _tints[index % _tints.length];
    final light = Theme.of(context).brightness == Brightness.light;
    final fg = light
        ? tint.foreground
        : Color.lerp(tint.foreground, Colors.white, 0.45)!;
    return KnectCard(
      tint: tint,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          KnectDuoIcon(_iconFor(balance, index), size: 30),
          const SizedBox(height: 10),
          Text(
            balance.leaveTypeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            leaveDays(balance.available),
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.65,
              color: fg,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            balance.pending > 0
                ? '${leaveDays(balance.pending)} pending'
                : 'Available in ${balance.year}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 12,
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (balances.length == 2) {
      return Row(
        children: [
          Expanded(child: _buildCard(context, balances[0], 0)),
          const SizedBox(width: 10),
          Expanded(child: _buildCard(context, balances[1], 1)),
        ],
      );
    }
    return SizedBox(
      height: 146 * MediaQuery.textScalerOf(context).scale(14) / 14,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: balances.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) => SizedBox(
          width: 168,
          child: _buildCard(context, balances[index], index),
        ),
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({required this.requests, required this.empty});

  final List<EmployeeRequest> requests;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (requests.isEmpty) {
      return KnectCard(
        child: EmptyView(
          icon: Icons.inbox_outlined,
          title: empty,
          message: 'Requests you submit and their approval status show here.',
        ),
      );
    }
    return KnectCard(
      child: Column(
        children: [
          for (final (index, request) in requests.indexed) ...[
            if (index > 0) const Divider(indent: 16, endIndent: 16),
            InkWell(
              onTap: () => _showDetail(context, request),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    KnectDuoIcon(
                      switch (request) {
                        LeaveRequest() => KnectDuoIconName.treePalm,
                        OvertimeRequest() => KnectDuoIconName.timer,
                        CorrectionRequest() => KnectDuoIconName.filePenLine,
                      },
                      size: 34,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title(context, request),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _subtitle(context, request),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    StatusChip.approval(request.status),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String? _tz(BuildContext context) =>
    context.read<AuthCubit>().state.user?.organization.timezone;

String _title(BuildContext context, EmployeeRequest request) =>
    switch (request) {
      LeaveRequest r => r.leaveTypeName,
      OvertimeRequest r =>
        '${Clock.duration(r.approvedMinutes ?? r.requestedMinutes)} overtime',
      CorrectionRequest r => 'Correction · ${Clock.shortDate(r.date)}',
    };

String _subtitle(BuildContext context, EmployeeRequest request) {
  final tz = _tz(context);
  return switch (request) {
    LeaveRequest r => r.startDate == r.endDate
        ? '${Clock.date(r.startDate)} · ${leaveDays(r.requestedDays)}'
        : '${Clock.shortDate(r.startDate)} – ${Clock.shortDate(r.endDate)} · ${leaveDays(r.requestedDays)}',
    OvertimeRequest r =>
      '${Clock.date(r.date)} · ${Clock.hm(r.startAt, tz)}–${Clock.hm(r.endAt, tz)}',
    CorrectionRequest r => [
        if (r.clockInAt != null) 'In ${Clock.hm(r.clockInAt!, tz)}',
        if (r.clockOutAt != null) 'Out ${Clock.hm(r.clockOutAt!, tz)}',
      ].join(' · '),
  };
}

Future<void> _showDetail(BuildContext context, EmployeeRequest request) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _RequestDetail(
      request: request,
      title: _title(context, request),
      subtitle: _subtitle(context, request),
      requests: context.read<RequestsCubit>(),
      repository: context.read<RequestsRepository>(),
    ),
  );
}

class _RequestDetail extends StatefulWidget {
  const _RequestDetail({
    required this.request,
    required this.title,
    required this.subtitle,
    required this.requests,
    required this.repository,
  });

  final EmployeeRequest request;
  final String title;
  final String subtitle;
  final RequestsCubit requests;
  final RequestsRepository repository;

  @override
  State<_RequestDetail> createState() => _RequestDetailState();
}

class _RequestDetailState extends State<_RequestDetail> {
  bool _busy = false;

  Future<void> _cancel() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.repository.cancel(widget.request);
      await widget.requests.load();
      navigator.pop();
      messenger
          .showSnackBar(const SnackBar(content: Text('Request cancelled.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, failureMessage(apiFailureOf(error)));
    }
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showKnectDialog(
      context,
      icon: Icons.event_busy_outlined,
      tone: KnectDialogTone.danger,
      title: 'Cancel this request?',
      message:
          'Your approver will no longer see it. You can submit a new one later.',
      primaryLabel: 'Cancel request',
      secondaryLabel: 'Keep request',
    );
    if (confirmed == true && mounted) await _cancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final request = widget.request;
    final kind = switch (request) {
      LeaveRequest _ => 'Time off',
      OvertimeRequest _ => 'Overtime',
      CorrectionRequest _ => 'Attendance correction',
    };
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kind.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: .6,
                          color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Text(widget.title,
                              style: theme.textTheme.titleLarge)),
                      const SizedBox(width: 12),
                      StatusChip.approval(request.status),
                    ],
                  ),
                  const SizedBox(height: 20),
                  DetailGroup(children: [
                    DetailRow(
                        icon: Icons.event_outlined,
                        label: 'When',
                        value: widget.subtitle),
                    DetailRow(
                        icon: Icons.notes_outlined,
                        label: 'Reason',
                        value: request.reason),
                    DetailRow(
                        icon: Icons.schedule_outlined,
                        label: 'Submitted',
                        value: Clock.date(
                            Clock.toZone(request.submittedAt, _tz(context)))),
                  ]),
                  RequestAttachmentList(files: request.attachments),
                ],
              ),
            ),
          ),
          if (request.isPending)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: OutlinedButton(
                key: const Key('request.cancel'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(
                      color: theme.colorScheme.error.withValues(alpha: .4)),
                ),
                onPressed: _busy ? null : _confirmCancel,
                child: Text(_busy ? 'Cancelling…' : 'Cancel request'),
              ),
            ),
        ],
      ),
    );
  }
}
