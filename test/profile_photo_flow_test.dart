import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/employee/data/employee_repository.dart';
import 'package:knect_mobile/features/profile/presentation/profile_photo_screen.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';
import 'package:knect_mobile/shared/widgets/map_attribution.dart';
import 'support/fake_token_storage.dart';

class _Picker extends ImagePicker {
  @override
  Future<XFile?> pickImage(
          {required ImageSource source,
          double? maxWidth,
          double? maxHeight,
          int? imageQuality,
          CameraDevice preferredCameraDevice = CameraDevice.rear,
          bool requestFullMetadata = true}) async =>
      XFile.fromData(
          Uint8List.fromList(img.encodePng(img.Image(width: 32, height: 32))),
          name: 'photo.png');
}

class _Adapter implements HttpClientAdapter {
  int uploads = 0;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    uploads++;
    return ResponseBody.fromString(
        jsonEncode({
          'error': {
            'code': 'FACE_PHOTO_INVALID',
            'message': 'No face was detected. Retake the photo.',
            'details': {'reason': 'NO_FACE_DETECTED'}
          }
        }),
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }
}

class _Employee implements EmployeeRepository {
  @override
  Future<EmployeeProfile?> me() async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Attendance implements AttendanceRepository {
  @override
  Future<TodaySchedule> today() async => TodaySchedule.fromJson({
        'date': '2026-11-28',
        'timezone': 'Asia/Jakarta',
        'status': 'NOT_SCHEDULED'
      });
  @override
  Future<AttendanceRecord?> todayRecord() async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('photo preparation converts readable PNG to JPEG', () {
    final input =
        Uint8List.fromList(img.encodePng(img.Image(width: 32, height: 48)));
    final bytes = prepareProfilePhoto(input);
    expect(bytes.take(2), [0xff, 0xd8]);
    expect(img.decodeJpg(bytes)!.height, 48);
    expect(() => prepareProfilePhoto(Uint8List.fromList([1, 2, 3])),
        throwsFormatException);
  });
  test('photo preparation bakes camera EXIF rotation before upload', () {
    final photo = img.Image(width: 32, height: 48);
    photo.exif.imageIfd.orientation = 6;
    final prepared = img.decodeJpg(
        prepareProfilePhoto(Uint8List.fromList(img.encodeJpg(photo))))!;
    expect(prepared.width, 48);
    expect(prepared.height, 32);
  });
  testWidgets('map keeps provider credit visible without library branding',
      (tester) async {
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: MapAttribution())));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.textContaining('flutter_map'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'photo preview requires Save and failed upload retains preview for retry',
      (tester) async {
    final adapter = _Adapter();
    final api = ApiClient(
        config:
            AppConfig.fromEnvironment(apiBaseUrl: 'https://api.example/api/v1'),
        tokenStorage: FakeTokenStorage(),
        dio: Dio()..httpClientAdapter = adapter);
    addTearDown(api.close);
    await tester.pumpWidget(RepositoryProvider.value(
        value: api,
        child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => ProfileCubit(_Employee())),
              BlocProvider(create: (_) => TodayCubit(_Attendance()))
            ],
            child: MaterialApp(
                theme: AppTheme.light,
                home: ProfilePhotoScreen(picker: _Picker())))));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Take profile photo'));
      for (var i = 0; i < 200; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (find
            .byKey(const Key('profile.photoPreview'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.photoPreview')), findsOneWidget);
    expect(adapter.uploads, 0);
    await tester.scrollUntilVisible(
        find.byKey(const Key('profile.savePhoto')), 200);
    await tester.tap(find.byKey(const Key('profile.savePhoto')));
    await tester.pumpAndSettle();
    expect(adapter.uploads, 1);
    expect(find.byKey(const Key('profile.photoPreview')), findsOneWidget);
    expect(
        find.text('No face was detected. Retake the photo.'), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('profile.savePhoto')))
            .onPressed,
        isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
