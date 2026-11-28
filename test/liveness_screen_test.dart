import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/data/liveness_camera.dart';
import 'package:knect_mobile/features/attendance/domain/liveness.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';

class _Camera implements LivenessCamera {
  void Function(FaceSample?)? report;
  bool denied = false;
  bool disposed = false;
  int photos = 0;
  @override
  Future<void> start(void Function(FaceSample?) onFace,
      {void Function(String)? onError}) async {
    if (denied) throw CameraException('CameraAccessDenied', '');
    report = onFace;
  }

  @override
  Widget preview() => const ColoredBox(color: Colors.black);
  @override
  Future<String> takePicture() async {
    photos++;
    return '/test/selfie.jpg';
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _Repository implements AttendanceRepository {
  int challenges = 0;
  int uploads = 0;
  LivenessProof? proof;
  Duration ttl = const Duration(seconds: 120);
  @override
  Future<LivenessChallenge> livenessChallenge() async {
    challenges++;
    return LivenessChallenge(
        id: 'challenge-$challenges',
        actions: [LivenessAction.blink, LivenessAction.turnLeft],
        expiresAt: DateTime.utc(2026, 11, 28).add(ttl),
        ttl: ttl);
  }

  @override
  Future<String> uploadImage(String path) async {
    uploads++;
    return 'https://test.invalid/selfie';
  }

  @override
  Future<ClockSubmission> clock(ClockAction action, ClockPosition position,
      {String? selfieUrl, String? note, LivenessProof? liveness}) async {
    proof = liveness;
    return ClockSubmission.fromJson({'status': 'PENDING'});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _open(
    WidgetTester tester, _Repository repository, _Camera Function() camera,
    {DateTime Function()? now}) async {
  await tester.pumpWidget(RepositoryProvider<AttendanceRepository>.value(
      value: repository,
      child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<ClockSubmission>(
                              builder: (_) => ClockLivenessScreen(
                                  action: ClockAction.clockIn,
                                  schedule: TodaySchedule.fromJson({
                                    'date': '2026-11-28',
                                    'timezone': 'Asia/Jakarta',
                                    'status': 'SCHEDULED',
                                    'livenessRequired': true
                                  }),
                                  position: Position(
                                      latitude: -6.2,
                                      longitude: 106.8,
                                      timestamp: DateTime.now(),
                                      accuracy: 5,
                                      altitude: 0,
                                      heading: 0,
                                      speed: 0,
                                      speedAccuracy: 0,
                                      altitudeAccuracy: 0,
                                      headingAccuracy: 0),
                                  camera: camera,
                                  reportNow: now))),
                      child: const Text('Start')))))));
  await tester.tap(find.text('Start'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('timeout offers retry and obtains a fresh challenge',
      (tester) async {
    final repository = _Repository()..ttl = const Duration(seconds: 3);
    final camera = _Camera();
    await _open(tester, repository, () => camera);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Time is up. Try again to get new instructions.'),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('liveness.retry')));
    await tester.pump();
    expect(repository.challenges, 2);
    expect(find.text('Blink your eyes'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('denied camera has an actionable error and can recover',
      (tester) async {
    final repository = _Repository();
    final denied = _Camera()..denied = true;
    final recovered = _Camera();
    var starts = 0;
    await _open(tester, repository, () => starts++ == 0 ? denied : recovered);
    expect(find.byKey(const Key('liveness.cameraError')), findsOneWidget);
    expect(find.text('App settings'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(starts, 2);
    expect(find.byKey(const Key('liveness.cameraError')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('gestures complete before selfie upload and attendance proof',
      (tester) async {
    final repository = _Repository();
    final camera = _Camera();
    var now = DateTime.utc(2026, 11, 28);
    await _open(tester, repository, () => camera, now: () => now);
    const neutral =
        FaceSample(leftEyeOpen: .9, rightEyeOpen: .9, headEulerY: 0);
    camera.report!(neutral);
    camera.report!(const FaceSample(leftEyeOpen: .1, rightEyeOpen: .1));
    now = now.add(const Duration(milliseconds: 400));
    camera.report!(neutral);
    await tester.pump();
    expect(find.text('Turn your head to the left'), findsOneWidget);
    expect(camera.photos, 0);
    camera.report!(neutral);
    now = now.add(const Duration(milliseconds: 400));
    camera.report!(const FaceSample(headEulerY: 30));
    await tester.pumpAndSettle();
    expect(camera.photos, 1);
    expect(repository.uploads, 1);
    expect(repository.proof?.completedActions.length, 2);
    expect(repository.proof?.challengeId, 'challenge-1');
    expect(find.byType(ClockLivenessScreen), findsNothing);
  });
}
