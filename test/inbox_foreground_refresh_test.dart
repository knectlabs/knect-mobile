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
  final List<AppNotification> _items = [
    AppNotification.fromJson({
      'id': 'n-1',
      'type': 'OVERTIME_APPROVED',
      'title': 'Initial notification',
      'message': 'First item',
      'createdAt': '2026-11-30T01:00:00.000Z',
    }),
  ];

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
  Future<int> unreadCount() async {
    unreadCalls++;
    return _items.where((n) => n.unread).length;
  }
}

void main() {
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
