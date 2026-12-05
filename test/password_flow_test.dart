import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:knect_mobile/core/network/api_failure.dart';
import 'package:knect_mobile/features/auth/application/password_cubit.dart';
import 'package:knect_mobile/features/auth/domain/auth_models.dart';
import 'support/fake_auth_repository.dart';
import 'widget_test.dart' show pumpApp;

void main() {
  test('password validation checks confirmation and UTF-8 byte limits', () {
    expect(newPasswordError('Password123', 'mismatch'), isNotNull);
    final long = 'A1${'é' * 36}';
    expect(newPasswordError(long, long), isNotNull);
    expect(newPasswordError('Password123', 'Password123'), isNull);
  });
  test('password cubit validates email and maps incorrect current password',
      () async {
    final repo = FakeAuthRepository();
    final cubit = PasswordCubit(repo);
    await cubit.request('invalid');
    expect(repo.calls, isEmpty);
    expect(cubit.state.error, contains('email'));
    await cubit.request('user@example.test');
    expect(cubit.state.complete, isTrue);
    repo.passwordError = apiError(const ApiFailure(
        kind: ApiFailureKind.http,
        code: 'CURRENT_PASSWORD_INVALID',
        statusCode: 400,
        message: 'incorrect'));
    await cubit.change('wrong', 'Password123', 'Password123');
    expect(cubit.state.error, 'Current password is incorrect.');
    await cubit.close();
  });
  testWidgets('forgot password sends request and shows neutral confirmation',
      (tester) async {
    final repo = await pumpApp(tester);
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('password.email')), 'user@example.test');
    await tester.tap(find.byKey(const Key('password.submit')));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('requestPasswordReset:user@example.test'));
    expect(find.text('Check your email'), findsOneWidget);
    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login.email')), findsOneWidget);
  });
  testWidgets('restored must-change session cannot bypass password screen',
      (tester) async {
    final repo = FakeAuthRepository(stored: true)
      ..user = CurrentUser(
          id: testUser.id,
          email: testUser.email,
          role: testUser.role,
          organization: testUser.organization,
          mustChangePassword: true);
    await pumpApp(tester, repository: repo);
    expect(find.byKey(const Key('password.current')), findsOneWidget);
    GoRouter.of(tester.element(find.byKey(const Key('password.current'))))
        .go('/home');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('password.current')), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('password.current')), 'OldPassword123');
    await tester.enterText(
        find.byKey(const Key('password.new')), 'NewPassword123');
    await tester.enterText(
        find.byKey(const Key('password.confirmation')), 'NewPassword123');
    await tester.tap(find.byKey(const Key('password.submit')));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('changePassword'));
    expect(find.byKey(const Key('home.name')), findsOneWidget);
    expect(repo.user.mustChangePassword, isFalse);
  });
  testWidgets(
      'forgot password surfaces EMAIL_NOT_REGISTERED and TOO_MANY_REQUESTS without showing Check your email',
      (tester) async {
    final repo = FakeAuthRepository()
      ..passwordError = apiError(const ApiFailure(
        kind: ApiFailureKind.http,
        statusCode: 404,
        code: 'EMAIL_NOT_REGISTERED',
        message: 'Email belum terdaftar. Periksa kembali email Anda atau hubungi HR.',
      ));
    await pumpApp(tester, repository: repo);
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('password.email')), 'unknown@example.test');
    await tester.tap(find.byKey(const Key('password.submit')));
    await tester.pumpAndSettle();

    expect(
      find.text(
          'Email belum terdaftar. Periksa kembali email Anda atau hubungi HR.'),
      findsOneWidget,
    );
    expect(find.text('Check your email'), findsNothing);

    repo.passwordError = apiError(const ApiFailure(
      kind: ApiFailureKind.http,
      statusCode: 429,
      code: 'TOO_MANY_REQUESTS',
      message: 'Too many requests',
    ));
    await tester.tap(find.byKey(const Key('password.submit')));
    await tester.pumpAndSettle();

    expect(find.text('Too many attempts. Try again later.'), findsOneWidget);
    expect(find.text('Check your email'), findsNothing);
  });
  test('password cubit maps EMAIL_NOT_REGISTERED and ACCOUNT_NOT_ACTIVE cleanly',
      () async {
    final repo = FakeAuthRepository()
      ..passwordError = apiError(const ApiFailure(
        kind: ApiFailureKind.http,
        statusCode: 404,
        code: 'EMAIL_NOT_REGISTERED',
        message: '',
      ));
    final cubit = PasswordCubit(repo);
    await cubit.request('missing@example.test');
    expect(cubit.state.complete, isFalse);
    expect(cubit.state.error, 'This email is not registered.');

    repo.passwordError = apiError(const ApiFailure(
      kind: ApiFailureKind.http,
      statusCode: 403,
      code: 'ACCOUNT_NOT_ACTIVE',
      message: '',
    ));
    await cubit.request('inactive@example.test');
    expect(cubit.state.complete, isFalse);
    expect(cubit.state.error, 'Account is not active. Contact HR.');
    await cubit.close();
  });
  testWidgets('unactivated account explains invitation requirement',
      (tester) async {
    final repo = FakeAuthRepository()
      ..signInError = apiError(const ApiFailure(
          kind: ApiFailureKind.http,
          statusCode: 403,
          code: 'ACCOUNT_NOT_ACTIVATED',
          message: 'inactive'));
    await pumpApp(tester, repository: repo);
    await tester.enterText(
        find.byKey(const Key('login.email')), 'user@example.test');
    await tester.enterText(
        find.byKey(const Key('login.password')), 'Password123');
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Activate your account'), findsOneWidget);
  });
}
