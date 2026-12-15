import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/navigation.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../../notifications/presentation/notifications_screen.dart';

/// Inbox tab (Screens 19–20): notifications, plus requests awaiting the user's
/// decision for managers and HR (tenant/role guarded via `canApprove`).
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final approver = canApprove(
      context.select((AuthCubit cubit) => cubit.state.user?.role),
    );
    final theme = Theme.of(context);

    if (!approver) {
      return const Scaffold(
        body: KnectPageBackground(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LargeTitle('Inbox'),
                Expanded(child: NotificationsList()),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LargeTitle(
                'Inbox',
                action: KnectRoundButton(
                  tooltip: 'Approval history',
                  onTap: () => pushPage(context, const ApprovalsScreen()),
                  icon: Icon(
                    Icons.history_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 4, 19, 12),
                child: KnectPillTabs(
                  labels: const ['Notifications', 'Need My Approval'],
                  selectedIndex: _tab,
                  onChanged: (idx) => setState(() => _tab = idx),
                ),
              ),
              Expanded(
                child: _tab == 0
                    ? const NotificationsList()
                    : const ApprovalList(pending: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
