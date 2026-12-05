import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/notifications/data/notifications_repository.dart';
import 'package:knect_mobile/features/notifications/presentation/notifications_screen.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

class _FakeNotificationsRepository extends NotificationsRepository {
  _FakeNotificationsRepository()
      : super(ApiClient(
          config: AppConfig(
            environment: AppEnvironment.development,
            apiBaseUri: Uri.parse('http://localhost'),
          ),
          tokenStorage: FakeTokenStorage(),
        ));

  int listCalls = 0;
  int unreadCalls = 0;
  int markAllReadCalls = 0;
  int dismissCalls = 0;
  int restoreCalls = 0;
  int dismissReadCalls = 0;
  final List<AppNotification> _items = [
    AppNotification.fromJson({
      'id': 'n-1',
      'type': 'OVERTIME_APPROVED',
      'title': 'Initial notification',
      'message': 'First item',
      'createdAt': '2026-11-30T01:00:00.000Z',
    }),
  ];
  final Map<String, AppNotification> _dismissed = {};

  void addRemoteNotification() {
    _items.insert(
      0,
      AppNotification.fromJson({
        'id': 'n-2',
        'type': 'OVERTIME_APPROVED',
        'title': 'Live foreground push',
        'message': 'Arrived while Inbox open',
        'createdAt': '2026-11-30T01:05:00.000Z',
      }),
    );
  }

  @override
  Future<List<AppNotification>> list() async {
    listCalls++;
    return List.of(_items);
  }

  @override
  Future<({List<AppNotification> items, bool hasMore})> listPage({
    int page = 1,
    int limit = 25,
  }) async =>
      (items: await list(), hasMore: false);

  @override
  Future<void> dismiss(String id) async {
    dismissCalls++;
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _dismissed[id] = _items.removeAt(idx);
    }
  }

  @override
  Future<void> restore(String id) async {
    restoreCalls++;
    final removed = _dismissed.remove(id);
    if (removed != null) {
      _items.insert(0, removed);
    }
  }

  @override
  Future<void> dismissRead() async {
    dismissReadCalls++;
    _items.removeWhere((n) => !n.unread);
  }

  @override
  Future<void> markAllRead() async {
    markAllReadCalls++;
    _items.clear();
    _items.add(AppNotification.fromJson({
      'id': 'n-1',
      'type': 'OVERTIME_APPROVED',
      'title': 'Initial notification',
      'message': 'First item',
      'createdAt': '2026-11-30T01:00:00.000Z',
      'readAt': '2026-11-30T02:00:00.000Z',
    }));
  }

  @override
  Future<int> unreadCount() async {
    unreadCalls++;
    return _items.where((n) => n.unread).length;
  }
}

void main() {
  testWidgets(
      'Inbox supports swipe-to-delete with undo and mark all read without clear read or delete button',
      (tester) async {
    final repo = _FakeNotificationsRepository();
    final unread = UnreadCountCubit(repo);
    final auth = AuthCubit(FakeAuthRepository());
    await tester.pumpWidget(RepositoryProvider<NotificationsRepository>.value(
      value: repo,
      child: MultiBlocProvider(providers: [
        BlocProvider.value(value: unread),
        BlocProvider.value(value: auth),
      ], child: const MaterialApp(home: Scaffold(body: NotificationsList()))),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Clear read'), findsNothing);
    expect(find.byTooltip('Delete notification'), findsNothing);
    expect(find.byType(Dismissible), findsOneWidget);

    // Swipe left to delete -> Undo restores it.
    await tester.drag(find.text('Initial notification'), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(repo.dismissCalls, 1);
    expect(find.text('Initial notification'), findsNothing);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repo.restoreCalls, 1);
    expect(find.text('Initial notification'), findsOneWidget);

    // Mark all read -> Mark all read disabled, still no Clear read button.
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(repo.markAllReadCalls, 1);
    expect(unread.state, 0);
    expect(find.text('Clear read'), findsNothing);
    expect(
        tester
            .widget<TextButton>(
                find.widgetWithText(TextButton, 'Mark all as read'))
            .onPressed,
        isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await unread.close();
      await auth.close();
      await repo.dispose();
    });
  });

  testWidgets(
      'Inbox list and unread badge refresh automatically on foreground push without duplicate listeners',
      (tester) async {
    final repo = _FakeNotificationsRepository();
    final unreadCubit = UnreadCountCubit(repo);
    final authCubit = AuthCubit(FakeAuthRepository());

    await tester.pumpWidget(
      RepositoryProvider<NotificationsRepository>.value(
        value: repo,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: unreadCubit),
            BlocProvider.value(value: authCubit),
          ],
          child: const MaterialApp(
            home: Scaffold(body: NotificationsList()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Initial notification'), findsOneWidget);
    expect(find.text('Live foreground push'), findsNothing);
    expect(repo.listCalls, 1);

    // Simulate foreground push arriving while Inbox is open
    repo.addRemoteNotification();
    repo.notifyForegroundReceived();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Live foreground push'), findsOneWidget);
    expect(repo.listCalls, 2);
    expect(unreadCubit.state, 2);

    // Dispose Inbox (e.g. account switch / tab unmount) -> no duplicate listener
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final callsAfterUnmount = repo.listCalls;
    repo.notifyForegroundReceived();
    await tester.pump();
    expect(repo.listCalls, callsAfterUnmount);

    unreadCubit.close();
    authCubit.close();
    repo.dispose();
    await tester.pump();
    repo.notifyForegroundReceived();
    await tester.pump();
    expect(repo.listCalls, callsAfterUnmount);
  });
}
