import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/requests/data/request_attachment.dart';
import 'package:knect_mobile/features/requests/data/requests_repository.dart';
import 'package:knect_mobile/features/requests/presentation/request_attachments.dart';
import 'support/fake_token_storage.dart';

class _Repository extends RequestsRepository {
  _Repository(super.api);
  @override
  Future<bool> attachmentRequired(String kind) async => true;
}

void main() {
  test('mandatory evidence blocks submit until a file is uploaded', () {
    final draft = AttachmentDraft();
    expect(draft.validationError, isNotNull);
    draft.loaded = true;
    draft.required = true;
    expect(draft.validationError, 'Add at least one attachment.');
    draft.files.add(RequestAttachment.fromJson({
      'id': 'proof',
      'name': 'proof.pdf',
      'contentType': 'application/pdf',
      'size': 1024
    }));
    expect(draft.ids, ['proof']);
    expect(draft.validationError, isNull);
    draft.busy = true;
    expect(draft.validationError, 'Wait for the file upload to finish.');
  });
  testWidgets('file row can be removed on a narrow screen with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiClient(
        config: AppConfig(
            environment: AppEnvironment.development,
            apiBaseUri: Uri.parse('http://localhost/api/v1')),
        tokenStorage: FakeTokenStorage());
    addTearDown(api.close);
    final draft = AttachmentDraft()
      ..files.add(RequestAttachment.fromJson({
        'id': 'proof',
        'name': 'a-very-long-file-name-for-attendance-correction-evidence.pdf',
        'contentType': 'application/pdf',
        'size': 1024
      }));
    await tester.pumpWidget(RepositoryProvider<RequestsRepository>.value(
        value: _Repository(api),
        child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.3)),
                child: child!),
            home: Scaffold(
                body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: RequestAttachmentsField(
                        draft: draft, kind: 'correction'))))));
    await tester.pumpAndSettle();
    expect(find.text('Attachments (required)'), findsOneWidget);
    expect(find.text('1 KB'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove ${draft.files.single.name}'));
    await tester.pumpAndSettle();
    expect(draft.files, isEmpty);
    expect(draft.validationError, 'Add at least one attachment.');
    expect(tester.takeException(), isNull);
  });
}
