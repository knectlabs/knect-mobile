import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/reimbursement/application/reimbursements_cubit.dart';
import 'package:knect_mobile/features/reimbursement/data/reimbursement_repository.dart';
import 'package:knect_mobile/features/reimbursement/presentation/reimbursement_form.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

class _Adapter implements HttpClientAdapter {
  final submissions = <Map<String, dynamic>>[];
  bool fail = true;
  Completer<void>? gate;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.method == 'POST') {
      submissions.add(Map<String, dynamic>.from(options.data as Map));
      if (gate != null) await gate!.future;
      if (fail) {
        throw DioException.connectionError(
            requestOptions: options, reason: 'Response lost after save');
      }
    }
    return ResponseBody.fromString(jsonEncode({'data': []}), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }
}

void main() {
  for (final edit in [false, true]) {
    testWidgets(
        edit
            ? 'changed expense gets a new submission identity'
            : 'lost response retry reuses identity and ignores repeated taps',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final adapter = _Adapter();
      final client = ApiClient(
          config: AppConfig.fromEnvironment(environmentName: 'development'),
          tokenStorage: FakeTokenStorage(),
          dio: Dio()..httpClientAdapter = adapter);
      final repository = ReimbursementRepository(client);
      final cubit = ReimbursementsCubit(repository);
      final auth = AuthCubit(FakeAuthRepository());
      await tester.pumpWidget(RepositoryProvider.value(
        value: repository,
        child: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: cubit),
              BlocProvider.value(value: auth),
            ],
            child: MaterialApp(
                home: Builder(
                    builder: (context) => Scaffold(
                          body: TextButton(
                              onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const ReimbursementFormScreen())),
                              child: const Text('Open')),
                        )))),
      ));
      await tester.tap(find.text('Open'));

      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reimbursement.category')));

      await tester.pumpAndSettle();
      await tester.tap(find.text('Other').last);

      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('reimbursement.amount')), '23456');
      await tester.enterText(
          find.byKey(const Key('reimbursement.description')), 'QA retry');
      tester.testTextInput.hide();

      await tester.pumpAndSettle();
      adapter.gate = Completer<void>();
      await tester.tap(find.byKey(const Key('reimbursement.submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('reimbursement.submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(adapter.submissions, hasLength(1));
      adapter.gate!.complete();

      await tester.pumpAndSettle();
      expect(find.text('No connection. Check your internet and retry.'),
          findsOneWidget);
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const Key('reimbursement.description')))
              .controller!
              .text,
          'QA retry');
      if (edit) {
        await tester.enterText(
            find.byKey(const Key('reimbursement.amount')), '34567');
        tester.testTextInput.hide();

        await tester.pumpAndSettle();
      }

      adapter.fail = false;
      await tester.tap(find.byKey(const Key('reimbursement.submit')));

      await tester.pumpAndSettle();
      expect(adapter.submissions, hasLength(2));
      final first = adapter.submissions[0]['clientRequestId'];
      final second = adapter.submissions[1]['clientRequestId'];
      expect(first, matches(RegExp(r'^[a-f0-9-]{36}$')));
      expect(second, edit ? isNot(first) : first);
      expect(find.text('Reimbursement claim submitted for approval.'),
          findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await cubit.close();
        await auth.close();
        client.close();
      });
    });
  }
}
