import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/documents/data/documents_repository.dart';
import 'package:knect_mobile/features/documents/presentation/my_documents_screen.dart';
import 'package:knect_mobile/features/employee/presentation/team_activity_screen.dart';

import 'support/fake_auth_repository.dart';

class _EmptyAttendanceRepository implements AttendanceRepository {
  @override
  Future<List<AttendanceRecord>> team(String date) async =>
      const <AttendanceRecord>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyDocumentsRepository implements DocumentsRepository {
  int calls = 0;

  @override
  Future<List<EmployeeDocumentSummary>> myDocuments() async {
    calls++;
    return const <EmployeeDocumentSummary>[];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
        'TeamActivityScreen shows empty state when reports is empty at 320dp 1.3x (${brightness.name})',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final auth = AuthCubit(FakeAuthRepository(stored: true));
      await auth.restoreSession();
      addTearDown(auth.close);

      await tester.pumpWidget(
        RepositoryProvider<AttendanceRepository>.value(
          value: _EmptyAttendanceRepository(),
          child: BlocProvider.value(
            value: auth,
            child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: const TeamActivityScreen(reports: []),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No direct reports'), findsOneWidget);
      expect(
        find.text('Team attendance for your direct reports appears here.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'MyDocumentsScreen empty state supports pull-to-refresh at 320dp 1.3x (${brightness.name})',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final repo = _EmptyDocumentsRepository();
      await tester.pumpWidget(
        RepositoryProvider<DocumentsRepository>.value(
          value: repo,
          child: MaterialApp(
            theme:
                brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
            home: const MyDocumentsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No documents yet'), findsOneWidget);
      expect(find.text('Documents shared by HR will appear here.'),
          findsOneWidget);
      expect(repo.calls, 1);

      await tester.fling(
        find.byType(ListView),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(repo.calls, 2);
      expect(tester.takeException(), isNull);
    });
  }
}
