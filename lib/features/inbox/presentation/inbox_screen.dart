import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/section_header.dart';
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
    final theme = Theme.of(context);

    if (!approver) {
      return const Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                  padding: EdgeInsets.all(16),
                  child: SectionHeader(title: 'Inbox')),
              Expanded(child: NotificationsList()),
            ],
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(
                      title: 'Inbox',
                      actionLabel: 'Approval history',
                      onAction: () =>
                          pushPage(context, const ApprovalsScreen()))),
              ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                child: TabBar(
                  labelStyle: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(
                        child: Text('Notifications',
                            textAlign: TextAlign.center, softWrap: true)),
                    Tab(
                        child: Text('Need My Approval',
                            textAlign: TextAlign.center, softWrap: true)),
                  ],
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [NotificationsList(), ApprovalList(pending: true)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
