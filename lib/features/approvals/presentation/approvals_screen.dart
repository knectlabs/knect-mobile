import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../../requests/presentation/request_attachments.dart';
import '../data/approvals_repository.dart';

class _InboxCubit extends LoadCubit<List<Approval>> {
  _InboxCubit(ApprovalsRepository repository, {required bool pending})
      : super(() => repository.inbox(pending: pending));
}

/// Approval history for managers and HR (Screens 37–39): pending decisions
/// and decided ones with pill tab switcher.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'Approvals'),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
                child: KnectPillTabs(
                  labels: const ['Pending', 'Decided'],
                  selectedIndex: _tab,
                  onChanged: (idx) => setState(() => _tab = idx),
                ),
              ),
              Expanded(
                child: _tab == 0
                    ? const ApprovalList(
                        key: ValueKey('approvals.pending'),
                        pending: true,
                      )
                    : const ApprovalList(
                        key: ValueKey('approvals.decided'),
                        pending: false,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Approvals assigned to the signed-in user (pending or decided).
class ApprovalList extends StatelessWidget {
  const ApprovalList({required this.pending, super.key});

  final bool pending;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          _InboxCubit(context.read<ApprovalsRepository>(), pending: pending),
      child: _Inbox(pending: pending),
    );
  }
}

class _Inbox extends StatelessWidget {
  const _Inbox({required this.pending});

  final bool pending;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<_InboxCubit>();
    final tz = context.select(
      (AuthCubit auth) => auth.state.user?.organization.timezone,
    );
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: AsyncView(
        value: cubit.state,
        onRetry: cubit.load,
        builder: (approvals) => approvals.isEmpty
            ? ListView(
                padding: const EdgeInsets.symmetric(horizontal: 19),
                children: [
                  KnectCard(
                    child: EmptyView(
                      icon: Icons.task_alt,
                      title: pending ? 'All caught up' : 'No decisions yet',
                      message: pending
                          ? 'New requests from your team will appear here.'
                          : 'Requests you approve or reject are listed here.',
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(19, 2, 19, 28),
                children: [
                  KnectCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < approvals.length; i++) ...[
                          if (i > 0) const Divider(indent: 16, endIndent: 16),
                          _ApprovalTile(
                            approval: approvals[i],
                            timezone: tz,
                            index: i,
                            pending: pending,
                            trailing: pending
                                ? null
                                : StatusChip.approval(approvals[i].status),
                            onTap: pending
                                ? () => _decide(context, approvals[i])
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _decide(BuildContext context, Approval approval) async {
    final cubit = context.read<_InboxCubit>();
    final decided = await showKnectBottomSheet<bool>(
      context,
      title: 'Review request',
      child: ApprovalDecisionForm(
        approval: approval,
        repository: context.read<ApprovalsRepository>(),
      ),
    );
    if (decided == true) await cubit.load();
  }
}

class ApprovalDecisionForm extends StatefulWidget {
  const ApprovalDecisionForm({
    required this.approval,
    required this.repository,
    super.key,
  });

  final Approval approval;
  final ApprovalsRepository repository;

  @override
  State<ApprovalDecisionForm> createState() => _ApprovalDecisionFormState();
}

class _ApprovalDecisionFormState extends State<ApprovalDecisionForm> {
  final _comment = TextEditingController();
  final _minutes = TextEditingController();
  bool? _busyApprove;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _submit(bool approve) async {
    final comment = _comment.text.trim();
    if (!approve && comment.isEmpty) {
      setState(() => _error = 'Add a comment so the employee knows why.');
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busyApprove = approve;
      _error = null;
    });
    try {
      await widget.repository.decide(
        widget.approval.id,
        approve: approve,
        comment: comment,
        approvedMinutes: approve ? int.tryParse(_minutes.text) : null,
      );
      navigator.pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(approve ? 'Request approved.' : 'Request rejected.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _busyApprove = null;
          _error = failureMessage(apiFailureOf(error));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final approval = widget.approval;
    final busy = _busyApprove != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Requester header row matching Knect.html Screen 38
            Row(
              children: [
                InitialsAvatar(
                  name: approval.requesterName,
                  radius: 20,
                  tint: KnectTint.rose,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        approval.requesterName,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          approval.title ?? approval.typeLabel,
                          if (approval.subtitle != null) approval.subtitle!,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip.approval(approval.status),
              ],
            ),
            const SizedBox(height: 16),
            if (approval.reason != null) ...[
              Text('Reason', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                approval.reason!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (approval.steps.length > 1) ...[
              Text(
                'Approval stages · ${approval.currentStep} of ${approval.steps.length}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              KnectCard(
                child: Column(
                  children: [
                    for (var i = 0; i < approval.steps.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      Builder(
                        builder: (context) {
                          final step = approval.steps[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                InitialsAvatar(
                                  name: '${step.stepOrder}',
                                  radius: 18,
                                  tint: step.isCurrent
                                      ? KnectTint.purple
                                      : KnectTint.slate,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        step.actorLabel,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      if (step.label != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          step.label!,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip.approval(step.status),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            RequestAttachmentList(files: approval.attachments),
            if (approval.isOvertime) ...[
              Text(
                'Approved minutes (optional)',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 7),
              TextField(
                controller: _minutes,
                enabled: !busy,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'Leave empty to approve the requested time.',
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              'Comment · required to reject',
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 7),
            TextField(
              key: const Key('approval.comment'),
              controller: _comment,
              enabled: !busy,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Add a note for the employee',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('approval.reject'),
                    onPressed: busy ? null : () => _submit(false),
                    child:
                        Text(_busyApprove == false ? 'Rejecting…' : 'Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('approval.approve'),
                    onPressed: busy ? null : () => _submit(true),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _busyApprove == true ? 'Approving…' : 'Approve',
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

class _ApprovalTile extends StatelessWidget {
  const _ApprovalTile({
    required this.approval,
    required this.timezone,
    required this.index,
    required this.pending,
    this.trailing,
    this.onTap,
  });

  final Approval approval;
  final String? timezone;
  final int index;
  final bool pending;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final duoIcon = switch (approval.targetType) {
      'LEAVE_REQUEST' => KnectDuoIconName.treePalm,
      'OVERTIME_REQUEST' => KnectDuoIconName.timer,
      _ => KnectDuoIconName.filePenLine,
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            if (pending)
              KnectDuoIcon(duoIcon, size: 34)
            else
              InitialsAvatar(
                name: approval.requesterName,
                radius: 20,
                tint: KnectTint.byIndex(index),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    approval.requesterName,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      approval.title ?? approval.typeLabel,
                      if (approval.subtitle != null) approval.subtitle!,
                    ].join(' · '),
                    style: muted,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      '${approval.typeLabel} · ${Clock.shortDate(Clock.toZone(approval.createdAt, timezone))}',
                      if (approval.steps.length > 1)
                        'Step ${approval.currentStep} of ${approval.steps.length}',
                    ].join(' · '),
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
          ],
        ),
      ),
    );
  }
}
