import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:knect_mobile/core/routing/app_router.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/employee/data/employee_repository.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';

import 'support/fake_auth_repository.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/data/liveness_camera.dart';
import 'package:knect_mobile/features/attendance/domain/liveness.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';

void main() {
  final office = AttendanceOffice.fromJson({
    'name': 'Office',
    'latitude': -6.2,
    'longitude': 106.8,
    'radiusMeters': 100
  });
  testWidgets('outside attendance requires notes for manager approval',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
            body: ClockOutsideLocationSheet(
                action: ClockAction.clockIn,
                distance: 300,
                office: office,
                policy: 'ALLOW_WITH_APPROVAL'))));
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Continue Clock In'))
            .onPressed,
        isNull);
    await tester.enterText(
        find.byKey(const Key('clock.outsideNote')), 'Client meeting');
    await tester.pump();
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Continue Clock In'))
            .onPressed,
        isNotNull);
    expect(find.textContaining('manager approval'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('blocked outside attendance only allows location recheck',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body: ClockOutsideLocationSheet(
                action: ClockAction.clockOut,
                distance: 300,
                office: office,
                policy: 'BLOCK'))));
    expect(find.text('Continue Clock Out'), findsNothing);
    expect(find.text('Recheck location'), findsOneWidget);
    expect(find.byKey(const Key('clock.outsideNote')), findsNothing);
  });
  testWidgets('clock result identifies success and exposes attendance history',
      (tester) async {
    final record = AttendanceRecord.fromJson({
      'id': 'record',
      'employee': {'id': 'employee'},
      'date': '2026-11-27',
      'timezone': 'Asia/Jakarta',
      'status': 'PRESENT',
      'clockInAt': '2026-11-27T01:00:00Z',
      'anomalies': []
    });
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: ClockResultScreen(action: ClockAction.clockIn, record: record)));
    expect(find.text('You are clocked in'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
    expect(find.text('View attendance log'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('clock location flow with a fake repository', () {
    late _FakeAttendanceRepository repository;
    late _FakeGeolocator geolocator;

    setUp(() {
      repository = _FakeAttendanceRepository();
      geolocator = _FakeGeolocator();
      GeolocatorPlatform.instance = geolocator;
    });

    Future<void> openFlow(WidgetTester tester, TodaySchedule schedule,
        {List<Object?>? results,
        ClockAction action = ClockAction.clockIn,
        LivenessCamera Function()? livenessCamera}) async {
      await tester.pumpWidget(MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AttendanceRepository>.value(value: repository),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AuthCubit(FakeAuthRepository())),
            BlocProvider(
                create: (_) => ProfileCubit(_FakeEmployeeRepository())),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      final done = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                              builder: (_) => ClockLocationScreen(
                                    action: action,
                                    schedule: schedule,
                                    livenessCamera:
                                        livenessCamera ?? MlKitLivenessCamera.new,
                                  )));
                      results?.add(done);
                    },
                    child: const Text('Open clock'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open clock'));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'early clock-out warns before confirmation and allows continuing',
        (tester) async {
      await openFlow(tester,
          _schedule(endsAt: DateTime.now().add(const Duration(hours: 1))),
          action: ClockAction.clockOut);
      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('clock.earlyOutNotice')), findsOneWidget);
      expect(find.textContaining('You can clock out now'), findsOneWidget);
      expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('clock.confirm')))
              .onPressed,
          isNotNull);
      expect(repository.clockCalls, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('permission denied shows the location prompt and blocks Next',
        (tester) async {
      geolocator.permission = LocationPermission.denied;
      await openFlow(tester, _schedule());

      expect(
          find.text(
              'Knect needs your location to confirm you are at the office.'),
          findsOneWidget);
      expect(find.text('Allow location'), findsOneWidget);
      expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('clock.next')))
              .onPressed,
          isNull);
      expect(repository.clockCalls, 0);
    });

    testWidgets('selfie required without a face reference stops before submit',
        (tester) async {
      await openFlow(tester,
          _schedule(faceVerificationRequired: true, faceReferenceReady: false));

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();

      expect(find.text('Add a profile photo first'), findsOneWidget);
      expect(repository.clockCalls, 0);
      expect(repository.uploadCalls, 0);
    });

    testWidgets('selfie required with a face reference continues to selfie',
        (tester) async {
      await openFlow(tester,
          _schedule(faceVerificationRequired: true, faceReferenceReady: true));

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ClockSelfieScreen), findsOneWidget);
      expect(find.byKey(const Key('clock.confirm')), findsNothing);
      expect(repository.clockCalls, 0);
    });

    testWidgets(
        'livenessRequired pushes ClockLivenessScreen for gesture challenges',
        (tester) async {
      await openFlow(
        tester,
        _schedule(
            faceVerificationRequired: true,
            faceReferenceReady: true,
            livenessRequired: true),
        livenessCamera: _FakeLivenessCamera.new,
      );

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ClockLivenessScreen), findsOneWidget);
      expect(find.byType(ClockSelfieScreen), findsNothing);
      expect(find.text('Blink your eyes'), findsOneWidget);
      expect(repository.clockCalls, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
        'out-of-range with ALLOW_WITH_APPROVAL closes cleanly and continues directly without double confirmation',
        (tester) async {
      geolocator.latitude = -6.21;
      repository.submission = ClockSubmission.fromJson({'status': 'PENDING'});
      final results = <Object?>[];
      await openFlow(tester, _schedule(), results: results);

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();

      expect(find.text('Outside office range'), findsOneWidget);
      expect(find.byKey(const Key('clock.outsideClose')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clock.outsideClose')));
      await tester.pumpAndSettle();
      expect(find.text('Outside office range'), findsNothing);
      expect(repository.clockCalls, 0);

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('clock.outsideNote')), 'Visiting client');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue Clock In'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('clock.confirm')), findsNothing);
      expect(repository.clockCalls, 1);
      expect(find.text('Clock in pending'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Visiting client'), findsOneWidget);
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(results, [true]);
    });

    testWidgets('pending submission shows the pending result screen and closes flow',
        (tester) async {
      repository.submission = ClockSubmission.fromJson({
        'status': 'PENDING',
        'note': 'Outside office',
        'occurredAt': '2026-11-27T01:00:00Z',
      });
      final results = <Object?>[];
      await openFlow(tester, _schedule(), results: results);

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clock.confirm')));
      await tester.pumpAndSettle();

      expect(repository.clockCalls, 1);
      expect(find.text('Clock in pending'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(results, [true]);
      expect(find.byType(ClockLocationScreen), findsNothing);
    });

    testWidgets(
        'successful submission opens the result screen and Back to home closes flow',
        (tester) async {
      repository.submission = ClockSubmission.fromJson({
        'id': 'record',
        'employee': {'id': 'employee'},
        'date': '2026-11-27',
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'clockInAt': '2026-11-27T01:00:00Z',
        'anomalies': []
      });
      final results = <Object?>[];
      await openFlow(tester, _schedule(), results: results);

      await tester.tap(find.byKey(const Key('clock.next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clock.confirm')));
      await tester.pumpAndSettle();

      expect(repository.clockCalls, 1);
      expect(find.text('You are clocked in'), findsOneWidget);

      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(results, [true]);
      expect(find.byType(ClockResultScreen), findsNothing);
      expect(find.byType(ClockLocationScreen), findsNothing);
    });

    testWidgets(
        'Back to home pops multi-level rootNavigator stack back to Home in one tap',
        (tester) async {
      final record = AttendanceRecord.fromJson({
        'id': 'record',
        'employee': {'id': 'employee'},
        'date': '2026-11-27',
        'timezone': 'Asia/Jakarta',
        'status': 'PRESENT',
        'clockInAt': '2026-11-27T01:00:00Z',
        'anomalies': []
      });
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () {
                    final nav = Navigator.of(context, rootNavigator: true);
                    nav.push(MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('Intermediate')),
                    ));
                    nav.push(MaterialPageRoute<void>(
                      builder: (_) => ClockResultScreen(
                        action: ClockAction.clockIn,
                        record: record,
                      ),
                    ));
                  },
                  child: const Text('Home root'),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home root'));
      await tester.pumpAndSettle();
      expect(find.text('You are clocked in'), findsOneWidget);

      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(find.text('Home root'), findsOneWidget);
      expect(find.text('Intermediate'), findsNothing);
      expect(find.byType(ClockResultScreen), findsNothing);
    });
  });
}

TodaySchedule _schedule({
  DateTime? endsAt,
  bool faceVerificationRequired = false,
  bool faceReferenceReady = false,
  bool livenessRequired = false,
}) =>
    TodaySchedule.fromJson({
      'date': '2026-11-27',
      'timezone': 'Asia/Jakarta',
      'status': 'SCHEDULED',
      'endsAt': endsAt?.toIso8601String(),
      'outsideLocationAttendancePolicy': 'ALLOW_WITH_APPROVAL',
      'faceVerificationRequired': faceVerificationRequired,
      'faceReferenceReady': faceReferenceReady,
      'livenessRequired': livenessRequired,
      'office': {
        'name': 'Office',
        'latitude': -6.2,
        'longitude': 106.8,
        'radiusMeters': 100
      },
    });

class _FakeAttendanceRepository implements AttendanceRepository {
  ClockSubmission? submission;
  int clockCalls = 0;
  int uploadCalls = 0;

  @override
  Future<LivenessChallenge> livenessChallenge() async => LivenessChallenge(
        id: 'challenge-1',
        actions: const [LivenessAction.blink],
        expiresAt: DateTime.utc(2026, 11, 28, 1),
        ttl: const Duration(seconds: 60),
      );

  @override
  Future<ClockSubmission> clock(ClockAction action, ClockPosition position,
      {String? selfieUrl, String? note, LivenessProof? liveness}) async {
    clockCalls++;
    return submission!;
  }

  @override
  Future<String> uploadImage(String path) async {
    uploadCalls++;
    return 'https://files.test/selfie.jpg';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLivenessCamera implements LivenessCamera {
  @override
  Future<void> start(void Function(FaceSample?) onFace,
      {void Function(String)? onError}) async {}

  @override
  Widget preview() => const ColoredBox(color: Colors.black);

  @override
  Future<String> takePicture() async => '/test/selfie.jpg';

  @override
  Future<void> dispose() async {}
}

class _FakeEmployeeRepository implements EmployeeRepository {
  @override
  Future<EmployeeProfile?> me() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGeolocator extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  double latitude = -6.2;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<Position> getCurrentPosition(
          {LocationSettings? locationSettings}) async =>
      Position(
        latitude: latitude,
        longitude: 106.8,
        timestamp: DateTime.utc(2026, 11, 27, 1),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
}
