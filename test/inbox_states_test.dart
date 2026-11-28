import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/announcements/data/announcements_repository.dart';
import 'package:knect_mobile/features/announcements/presentation/announcements_screen.dart';
import 'package:knect_mobile/features/approvals/data/approvals_repository.dart';
import 'package:knect_mobile/features/approvals/presentation/approvals_screen.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/auth/domain/auth_models.dart';
import 'package:knect_mobile/features/notifications/data/notifications_repository.dart';
import 'package:knect_mobile/features/notifications/presentation/notifications_screen.dart';
import 'package:knect_mobile/features/reimbursement/data/reimbursement_repository.dart';
import 'package:knect_mobile/features/reimbursement/presentation/reimbursements_screen.dart';
import 'package:knect_mobile/main.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

/// Answers every list endpoint with an empty list, or a 503 when [fail] is set.
/// [unread] feeds the unread-count endpoint behind the Inbox badge.
class _Adapter implements HttpClientAdapter {
  _Adapter({this.fail = false, this.unread = 0});

  final bool fail;
  final int unread;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final headers = {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    };
    if (fail) {
      return ResponseBody.fromString(
          jsonEncode({
            'error': {'code': 'UNAVAILABLE', 'message': 'Unavailable'}
          }),
          503,
          headers: headers);
    }
    final Object? value = switch (options.path) {
      '/notifications/me/unread-count' => {'unread': unread},
      '/employees/me' => {
          'id': 'employee-1',
          'employeeCode': 'KN-001',
          'fullName': 'Rina Putri',
          'email': testUser.email,
          'joinDate': '2026-10-01',
          'status': 'ACTIVE'
        },
      '/schedules/me/today' => {
          'date': '2026-10-06',
          'timezone': 'Asia/Jakarta',
          'status': 'SCHEDULED',
          'startsAt': '2026-10-06T02:00:00Z',
          'endsAt': '2026-10-06T10:00:00Z',
          'shift': {'name': 'Regular Shift'},
          'faceVerificationRequired': false,
          'faceReferenceReady': true
        },
      '/attendance/me/today' => null,
      _ => <Object>[],
    };
    return ResponseBody.fromString(jsonEncode({'data': value}), 200,
        headers: headers);
  }
}

AppConfig get _config => AppConfig.fromEnvironment(
    environmentName: 'development',
    apiBaseUrl: 'http://localhost:3000/api/v1');

ApiClient _api({bool fail = false, int unread = 0}) => ApiClient(
    config: _config,
    tokenStorage: FakeTokenStorage(),
    dio: Dio()..httpClientAdapter = _Adapter(fail: fail, unread: unread));

Future<void> _pumpScreen(WidgetTester tester, Widget screen,
    {required bool fail}) async {
  final api = _api(fail: fail);
  final auth = AuthCubit(FakeAuthRepository(stored: true)
    ..user = CurrentUser(
        id: 'manager-1',
        email: testUser.email,
        role: UserRole.manager,
        organization: testUser.organization));
  await auth.restoreSession();
  final notifications = NotificationsRepository(api);
  await tester.pumpWidget(MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: notifications),
      RepositoryProvider.value(value: ApprovalsRepository(api)),
      RepositoryProvider.value(value: ReimbursementRepository(api)),
      RepositoryProvider.value(value: AnnouncementsRepository(api)),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider(create: (_) => UnreadCountCubit(notifications)),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  final screens = <String, (Widget, String)>{
    'notifications': (
      const Scaffold(body: NotificationsList()),
      'No notifications'
    ),
    'approvals': (
      const Scaffold(body: ApprovalList(pending: true)),
      'All caught up'
    ),
    'reimbursements': (const ReimbursementsScreen(), 'No claims yet'),
    'announcements': (const AnnouncementsScreen(), 'No announcements'),
  };

  for (final MapEntry(key: name, value: (screen, emptyTitle))
      in screens.entries) {
    testWidgets('$name shows empty state', (tester) async {
      await _pumpScreen(tester, screen, fail: false);
      expect(find.text(emptyTitle), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$name shows error state with retry', (tester) async {
      await _pumpScreen(tester, screen, fail: true);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text(emptyTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (unread, label) in [(5, '5'), (120, '99+'), (0, null)]) {
    testWidgets('inbox tab badge shows unread=$unread', (tester) async {
      final repository = FakeAuthRepository(stored: true);
      final auth = AuthCubit(repository);
      await auth.restoreSession();
      await tester.pumpWidget(KnectApp(
          config: _config,
          apiClient: _api(unread: unread),
          authRepository: repository,
          authCubit: auth));
      await tester.pumpAndSettle();
      final inbox = find.byKey(const Key('nav.inbox'));
      expect(inbox, findsOneWidget);
      if (label == null) {
        expect(find.descendant(of: inbox, matching: find.text('0')),
            findsNothing);
      } else {
        expect(find.descendant(of: inbox, matching: find.text(label)),
            findsWidgets);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
