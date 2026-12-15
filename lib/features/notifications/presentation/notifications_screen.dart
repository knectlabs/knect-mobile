import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../announcements/presentation/announcement_detail_screen.dart';
import '../../approvals/presentation/approvals_screen.dart';
import '../../auth/application/auth_cubit.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/presentation/requests_screen.dart';
import '../data/notifications_repository.dart';

class _NotificationsCubit extends LoadCubit<List<AppNotification>> {
  _NotificationsCubit(this._repository, this._unread)
      : super(_repository.list) {
    _foregroundSub = _repository.foregroundUpdates.listen((_) => load());
  }

  final NotificationsRepository _repository;
  final UnreadCountCubit _unread;
  StreamSubscription<void>? _foregroundSub;
  int _page = 1;
  bool hasMore = false;
  bool loadingMore = false;

  @override
  Future<void> close() async {
    await _foregroundSub?.cancel();
    return super.close();
  }

  @override
  Future<void> load() async {
    _page = 1;
    try {
      final res = await _repository.listPage(page: 1, limit: 25);
      hasMore = res.hasMore;
      emit(AsyncData(res.items));
    } catch (_) {
      return super.load();
    }
  }

  Future<bool> loadMore() async {
    if (!hasMore || loadingMore) return true;
    final current = state.valueOrPrevious;
    if (current == null) return true;
    loadingMore = true;
    try {
      final res = await _repository.listPage(page: _page + 1, limit: 25);
      _page += 1;
      hasMore = res.hasMore;
      final existingIds = current.map((e) => e.id).toSet();
      final merged = [
        ...current,
        ...res.items.where((item) => !existingIds.contains(item.id)),
      ];
      emit(AsyncData(merged));
      return true;
    } catch (_) {
      return false;
    } finally {
      loadingMore = false;
    }
  }

  Future<void> markRead(AppNotification notification) async {
    if (!notification.unread) return;
    try {
      await _repository.markRead(notification.id);
    } catch (_) {}
    await Future.wait([load(), _unread.refresh()]);
  }

  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead();
    } catch (_) {}
    await Future.wait([load(), _unread.refresh()]);
  }

  /// Calls the delete endpoint without mutating local state yet so
  /// [Dismissible.confirmDismiss] can finish its animation cleanly before
  /// [removeLocal] removes the widget from the tree.
  Future<bool> dismissRemote(AppNotification notification) async {
    try {
      await _repository.dismiss(notification.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  void removeLocal(AppNotification notification) {
    final current = state.valueOrPrevious;
    if (current != null && !isClosed) {
      emit(
        AsyncData(
          current.where((item) => item.id != notification.id).toList(),
        ),
      );
    }
    unawaited(_unread.refresh());
  }

  Future<bool> restore(String id) async {
    try {
      await _repository.restore(id);
      await Future.wait([load(), _unread.refresh()]);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Notification list (Inbox tab): approval outcomes and requests awaiting a
/// decision.
class NotificationsList extends StatelessWidget {
  const NotificationsList({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => _NotificationsCubit(
        context.read<NotificationsRepository>(),
        context.read<UnreadCountCubit>(),
      ),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<_NotificationsCubit>();
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: AsyncView(
              value: cubit.state,
              onRetry: cubit.load,
              builder: (notifications) => notifications.isEmpty
                  ? ListView(
                      children: const [
                        EmptyView(
                          icon: Icons.notifications_none,
                          title: 'No notifications',
                          message:
                              'Updates on your requests and approvals appear here.',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(19, 0, 19, 28),
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: notifications.any((item) => item.unread)
                                  ? cubit.markAllRead
                                  : null,
                              child: const Text('Mark all as read'),
                            ),
                          ],
                        ),
                        KnectCard(
                          child: Column(
                            children: [
                              for (var i = 0; i < notifications.length; i++) ...[
                                if (i > 0)
                                  const Divider(indent: 16, endIndent: 16),
                                Builder(
                                  builder: (context) {
                                    final item = notifications[i];
                                    final colors = Theme.of(context).colorScheme;
                                    return Dismissible(
                                      key: ValueKey('notification-${item.id}'),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        color: colors.error,
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                        ),
                                        child: Icon(
                                          Icons.delete_outline,
                                          color: colors.onError,
                                        ),
                                      ),
                                      confirmDismiss: (_) async {
                                        final ok =
                                            await cubit.dismissRemote(item);
                                        if (!ok && context.mounted) {
                                          _showDeleteError(context);
                                        }
                                        return ok;
                                      },
                                      onDismissed: (_) {
                                        cubit.removeLocal(item);
                                        _showDeletedUndo(context, cubit, item);
                                      },
                                      child: _NotificationTile(
                                        notification: item,
                                        onOpen: (notification) =>
                                            _openNotification(
                                          context,
                                          cubit,
                                          notification,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (cubit.hasMore)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: TextButton(
                                onPressed: () async {
                                  final ok = await cubit.loadMore();
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not load more notifications. Try again later.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Load more'),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteError(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not delete notification. Try again.'),
      ),
    );
  }

  void _showDeletedUndo(
    BuildContext context,
    _NotificationsCubit cubit,
    AppNotification notification,
  ) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Notification deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            final restored = await cubit.restore(notification.id);
            if (!restored && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not restore notification.'),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _openNotification(
    BuildContext context,
    _NotificationsCubit cubit,
    AppNotification notification,
  ) async {
    await cubit.markRead(notification);
    if (!context.mounted) return;

    if (notification.announcementId != null) {
      await pushPage(
        context,
        AnnouncementDetailScreen(id: notification.announcementId!),
      );
      return;
    }

    if (notification.target == null) return;

    if (notification.type == 'APPROVAL_REQUESTED') {
      await pushPage(context, const ApprovalsScreen());
      return;
    }
    final target = notification.target!;
    await pushPage(
        context,
        RequestTargetScreen(
            target: RequestTarget(
                type: target.type,
                id: target.id,
                approvalId: target.approvalId)));
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onOpen,
  });

  final AppNotification notification;
  final ValueChanged<AppNotification> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tz = context.select(
      (AuthCubit auth) => auth.state.user?.organization.timezone,
    );
    final unread = notification.unread;
    final type = notification.type;
    final duoIcon = type == 'ANNOUNCEMENT_PUBLISHED'
        ? KnectDuoIconName.megaphone
        : type.contains('PAYSLIP') || type.contains('PAYROLL')
            ? KnectDuoIconName.wallet
            : type.contains('REIMBURSEMENT')
                ? KnectDuoIconName.receiptText
                : type.contains('APPROVED')
                    ? KnectDuoIconName.check
                    : type.contains('APPROVAL')
                        ? KnectDuoIconName.clock
                        : KnectDuoIconName.megaphone;
    return InkWell(
      onTap: () => onOpen(notification),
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
                    notification.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (notification.message.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        notification.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  const SizedBox(height: 3),
                  Text(
                    '${Clock.shortDate(Clock.toZone(notification.createdAt, tz))} · '
                    '${Clock.hm(notification.createdAt, tz)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (unread)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: CircleAvatar(radius: 4.5, backgroundColor: colors.primary),
              ),
            const SizedBox(width: 6),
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
