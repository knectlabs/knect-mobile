import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/navigation.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../../notifications/presentation/notifications_screen.dart';

/// Inbox tab: notifications, plus requests awaiting the user's decision for
/// managers and HR.
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final approver = canApprove(
      context.select((AuthCubit cubit) => cubit.state.user?.role),
    );

    if (!approver) {
      return Scaffold(
          appBar: AppBar(title: const Text('Inbox')),
          body: const NotificationsList());
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
            title: const Text('Inbox'),
            actions: [
              IconButton(
                  tooltip: 'Approval history',
                  onPressed: () => pushPage(context, const ApprovalsScreen()),
                  icon: const Icon(Icons.history)),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(
                    child: Text('Notifications',
                        textAlign: TextAlign.center, softWrap: true)),
                Tab(
                    child: Text('Need My Approval',
                        textAlign: TextAlign.center, softWrap: true)),
              ],
            )),
        body: const TabBarView(
          children: [NotificationsList(), ApprovalList(pending: true)],
        ),
      ),
    );
  }
}
