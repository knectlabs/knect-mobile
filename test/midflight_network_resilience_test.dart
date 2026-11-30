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
import 'package:knect_mobile/features/requests/application/requests_cubit.dart';
import 'package:knect_mobile/features/requests/data/requests_repository.dart';
import 'package:knect_mobile/features/requests/presentation/request_forms.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

class _ControlledHttpAdapter implements HttpClientAdapter {
  bool dropPost = true;
  Completer<void>? inFlightGate;
  int postOvertimeCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST' && options.path.endsWith('/overtime')) {
      postOvertimeCount++;
      final gate = inFlightGate;
      if (gate != null && !gate.isCompleted) {
        await gate.future;
      }
      if (dropPost) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Simulated mid-flight socket drop',
        );
      }
      if (options.method == 'GET' && options.path.endsWith('/organization')) {
      return ResponseBody.fromString(
        jsonEncode({'data': {'overtimeAttachmentRequired': false}}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
        jsonEncode({'data': {'id': 'ot-1', 'status': 'PENDING'}}),
        201,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.method == 'GET' && options.path.endsWith('/organization')) {
      return ResponseBody.fromString(
        jsonEncode({'data': {'overtimeAttachmentRequired': false}}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'data': []}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  testWidgets(
      'APK OvertimeForm handles mid-flight drop, guards double submit, preserves inputs, and retries cleanly',
      (tester) async {
    final adapter = _ControlledHttpAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final apiClient = ApiClient(
      config: AppConfig.fromEnvironment(
        environmentName: 'development',
        apiBaseUrl: 'http://localhost:3000/api/v1',
      ),
      tokenStorage: FakeTokenStorage(),
      dio: dio,
    );
    final repo = RequestsRepository(apiClient);
    final requestsCubit = RequestsCubit(repo);
    final authCubit = AuthCubit(FakeAuthRepository());

    await tester.pumpWidget(
      RepositoryProvider<RequestsRepository>.value(
        value: repo,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: requestsCubit),
            BlocProvider.value(value: authCubit),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OvertimeFormScreen(),
                      ),
                    ),
                    child: const Text('Open form'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    // Fill Start, End, and Reason
    for (final label in ['Start', 'End']) {
      await tester.tap(
        find.ancestor(of: find.text(label).first, matching: find.byType(InkWell)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use time'));
      await tester.pumpAndSettle();
    }

    const reasonText = 'QA mid-flight drop resilience check';
    await tester.enterText(find.byKey(const Key('request.reason')), reasonText);
    await tester.pump();

    // Start in-flight request that pauses briefly before dropping
    adapter.inFlightGate = Completer<void>();
    await tester.tap(find.byKey(const Key('request.submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    // While in-flight: spinner is shown and second tap is ignored (no double submit)
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(const Key('request.submit')));
    await tester.pump();
    expect(adapter.postOvertimeCount, 1);

    // Drop mid-flight!
    adapter.inFlightGate!.complete();
    await tester.pumpAndSettle();

    // Loading ends cleanly, error shown, and reason input is preserved
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.text('No connection. Check your internet and retry.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byKey(const Key('request.reason'))).controller?.text,
      reasonText,
    );
    expect(find.text('Submit request'), findsOneWidget);

    // Connection recovers -> retry succeeds using preserved inputs
    adapter.inFlightGate = null;
    adapter.dropPost = false;
    await tester.tap(find.byKey(const Key('request.submit')));
    await tester.pumpAndSettle();

    expect(adapter.postOvertimeCount, 2);
    expect(find.text('Overtime request submitted for approval.'), findsOneWidget);
    expect(find.text('Open form'), findsOneWidget);

    requestsCubit.close();
    authCubit.close();
    await tester.pump();
  });
}
