import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/storage/device_identity.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'support/fake_token_storage.dart';

class _Device implements DeviceIdentity {
  @override
  Future<DeviceInfo> current() async =>
      const DeviceInfo(identifier: 'test', platform: 'ANDROID');
}

class _Pages implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancel) async {
    calls.add(options);
    final page = options.queryParameters['page'] as int;
    return ResponseBody.fromString(
        jsonEncode({
          'data': [
            {
              'id': 'record-$page',
              'employee': {'id': 'employee'},
              'date': '2026-11-0$page',
              'timezone': 'Asia/Jakarta',
              'status': 'PRESENT',
              'anomalies': []
            }
          ],
          'meta': {'totalPages': 2}
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }
}

void main() {
  test('range history loads every page with the same inclusive bounds',
      () async {
    final adapter = _Pages();
    final api = ApiClient(
        config:
            AppConfig.fromEnvironment(apiBaseUrl: 'https://api.example/api/v1'),
        tokenStorage: FakeTokenStorage(),
        dio: Dio()..httpClientAdapter = adapter);
    addTearDown(api.close);
    final records = await AttendanceRepository(api, _Device()).history(
        limit: 100, from: '2026-10-01', to: '2026-11-30', allPages: true);
    expect(records.map((r) => r.id), ['record-1', 'record-2']);
    expect(adapter.calls.length, 2);
    for (final call in adapter.calls) {
      expect(call.queryParameters['from'], '2026-10-01');
      expect(call.queryParameters['to'], '2026-11-30');
    }
    expect(adapter.calls.last.queryParameters['page'], 2);
  });
}
