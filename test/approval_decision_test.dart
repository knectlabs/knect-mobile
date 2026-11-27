import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/approvals/data/approvals_repository.dart';
import 'package:knect_mobile/features/approvals/presentation/approvals_screen.dart';
import 'package:knect_mobile/shared/widgets/knect_bottom_sheet.dart';
import 'support/fake_token_storage.dart';

class _Repository extends ApprovalsRepository {
  _Repository()
      : super(ApiClient(
            config: AppConfig.fromEnvironment(
                environmentName: 'development',
                apiBaseUrl: 'http://localhost:3000/api/v1'),
            tokenStorage: FakeTokenStorage()));
  bool? decision;
  String? note;
  @override
  Future<void> decide(String id,
      {required bool approve, String? comment, int? approvedMinutes}) async {
    decision = approve;
    note = comment;
  }
}

void main() {
  final approval = Approval.fromJson({
    'id': 'approval',
    'targetType': 'LEAVE_REQUEST',
    'status': 'PENDING',
    'requester': {'name': 'Employee'},
    'summary': {'title': 'Annual leave'},
    'createdAt': '2026-11-27T01:00:00Z',
    'steps': []
  });
  for (final approve in [true, false]) {
    testWidgets(
        'decision sheet submits approve=$approve and requires rejection comment',
        (tester) async {
      final repository = _Repository();
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showKnectBottomSheet<bool>(context,
                          title: 'Review request',
                          child: ApprovalDecisionForm(
                              approval: approval, repository: repository)),
                      child: const Text('Review'))))));
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      if (!approve) {
        await tester.tap(find.byKey(const Key('approval.reject')));
        await tester.pumpAndSettle();
        expect(find.text('Add a comment so the employee knows why.'),
            findsOneWidget);
        expect(repository.decision, isNull);
        await tester.enterText(
            find.byKey(const Key('approval.comment')), 'Schedule conflict');
      }
      await tester.tap(
          find.byKey(Key(approve ? 'approval.approve' : 'approval.reject')));
      await tester.pumpAndSettle();
      expect(repository.decision, approve);
      if (!approve) expect(repository.note, 'Schedule conflict');
      expect(find.text('Review request'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
