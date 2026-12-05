import 'request_attachments.dart';
import 'package:flutter/material.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/detail_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/time/format.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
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
                        (_Kind.leave, Icons.beach_access_outlined, 'Leave'),
                        (_Kind.overtime, Icons.more_time_outlined, 'Overtime'),
                        (
                          _Kind.correction,
                          Icons.edit_calendar_outlined,
                          'Attendance correction'
                        )
                      ])
                        ListTile(
                            leading: Icon(item.$2),
                            title: Text(item.$3),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(sheetContext, item.$1)),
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

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('requests.new'),
        tooltip: 'New request',
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: const Text('Request'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LargeTitle('Requests'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: context.read<RequestsCubit>().load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                      KnectSpacing.xl, KnectSpacing.sm, KnectSpacing.xl, 96),
                  children: [
                    if (canApprove(role)) ...[
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        clipBehavior: Clip.antiAlias,
                        child: BrandLight(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            leading: Icon(Icons.fact_check_outlined,
                                color: theme.colorScheme.primary),
                            title: const Text('Approval inbox',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: const Text('Requests from your team'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () =>
                                pushPage(context, const ApprovalsScreen()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
            SegmentedButton<_Kind>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Kind.leave, label: Text('Leave')),
                ButtonSegment(value: _Kind.overtime, label: Text('Overtime')),
                ButtonSegment(
                    value: _Kind.correction, label: Text('Correction')),
              ],
              selected: {_kind},
              onSelectionChanged: (selection) =>
                  setState(() => _kind = selection.first),
            ),
            const SizedBox(height: 16),
            AsyncView(
              value: state,
              onRetry: context.read<RequestsCubit>().load,
              loading:
                  const SizedBox(height: 320, child: SkeletonList(count: 3)),
              builder: (overview) => switch (_kind) {
                _Kind.leave => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (overview.balances.isNotEmpty) ...[
                        Text('Leave balances',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 12),
                        _Balances(balances: overview.balances),
                        const SizedBox(height: 16),
                      ],
                      _RequestList(
                        requests: overview.leave,
                        empty: 'No leave requests yet',
                      ),
                    ],
                  ),
                _Kind.overtime => _RequestList(
                    requests: overview.overtime,
                    empty: 'No overtime requests yet',
                  ),
                _Kind.correction => _RequestList(
                    requests: overview.corrections,
                    empty: 'No corrections yet',
                  ),
              },
            ),
          ],
        ),
              ),
            ),
          ],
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 108 * MediaQuery.textScalerOf(context).scale(14) / 14,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: balances.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final balance = balances[index];
          return Container(
            width: 160,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  balance.leaveTypeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  leaveDays(balance.available),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  balance.pending > 0
                      ? '${leaveDays(balance.pending)} pending'
                      : 'available ${balance.year}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          );
        },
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
    if (requests.isEmpty) {
      return EmptyView(
        icon: Icons.inbox_outlined,
        title: empty,
        message: 'Requests you submit and their approval status show here.',
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, request) in requests.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: 16),
            ListTile(
              title: Text(_title(context, request)),
              subtitle: Text(
                _subtitle(context, request),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: StatusChip.approval(request.status),
              onTap: () => _showDetail(context, request),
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
