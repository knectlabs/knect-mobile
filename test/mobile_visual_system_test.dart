import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/async/async_value.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/theme/knect_tokens.dart';
import 'package:knect_mobile/core/time/format.dart';
import 'package:knect_mobile/features/announcements/presentation/announcement_detail_screen.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/auth/domain/auth_models.dart';
import 'package:knect_mobile/main.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';
import 'package:knect_mobile/shared/widgets/skeleton_box.dart';
import 'package:knect_mobile/shared/widgets/startup_splash.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

class _Fixtures implements HttpClientAdapter {
  _Fixtures(
      {this.failSchedule = false,
      this.emptyAnnouncements = false,
      this.failRequest = false,
      this.attendance,
      this.delaySchedule = false,
      this.recentRequests = false});
  bool failSchedule;
  String? clockInOpensAt;
  String? clockInClosesAt;
  int scheduleGets = 0;
  final List<int> announcementLimits = [];
  final bool emptyAnnouncements;
  final bool failRequest;
  final Map<String, Object?>? attendance;
  final bool delaySchedule;
  final bool recentRequests;
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.path == '/schedules/me/today') {
      scheduleGets++;
    }
    if (options.path == '/announcements') {
      announcementLimits.add(options.queryParameters['limit'] as int);
    }
    if (failRequest &&
        options.method == 'POST' &&
        options.path.contains('overtime')) {
      return ResponseBody.fromString(
          '{"error":{"code":"OVERTIME_CONFLICT","message":"An overtime request already exists."}}',
          409,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
          });
    }
    if (delaySchedule && options.path == '/schedules/me/today') {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    if (failSchedule && options.path == '/schedules/me/today') {
      return ResponseBody.fromString(
          jsonEncode({
            'error': {'code': 'UNAVAILABLE', 'message': 'Unavailable'}
          }),
          503,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
          });
    }
    if (emptyAnnouncements && options.path == '/announcements') {
      return ResponseBody.fromString('{"data":[]}', 200, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType]
      });
    }
    final Object? value = switch (options.path) {
      '/organization' => {
          'correctionAttachmentRequired': false,
          'overtimeAttachmentRequired': false
        },
      '/employees/me' => {
          'id': 'employee-1',
          'employeeCode': 'KN-001',
          'fullName': 'Rina Putri',
          'email': testUser.email,
          'joinDate': '2026-10-01',
          'status': 'ACTIVE'
        },
      '/schedules/me/today' => {
          'clockInOpensAt': clockInOpensAt,
          'clockInClosesAt': clockInClosesAt,
          'date': '2026-10-06',
          'timezone': 'Asia/Jakarta',
          'status': 'SCHEDULED',
          'startsAt': '2026-10-06T02:00:00Z',
          'endsAt': '2026-10-06T10:00:00Z',
          'shift': {'name': 'Regular Shift'},
          'faceVerificationRequired': true,
          'faceReferenceReady': true
        },
      '/attendance/me/today' => attendance,
      '/leave-requests/me' => recentRequests
          ? [
              {
                'id': 'leave-home-1',
                'status': 'PENDING',
                'reason': 'Annual leave',
                'submittedAt': '2026-12-04T01:00:00Z',
                'startDate': '2026-12-08',
                'endDate': '2026-12-09',
                'requestedDays': 2,
                'leaveType': {'name': 'Annual leave'}
              }
            ]
          : <Object>[],
      '/leave-requests/leave-home-1' => {
          'id': 'leave-home-1',
          'status': 'PENDING',
          'reason': 'Annual leave',
          'submittedAt': '2026-12-04T01:00:00Z',
          'startDate': '2026-12-08',
          'endDate': '2026-12-09',
          'requestedDays': 2,
          'leaveType': {'name': 'Annual leave'}
        },
      '/notifications/me/unread-count' => {'unread': 0},
      '/announcements' => [
          {
            'id': 'announcement-1',
            'title': 'Welcome to your workday',
            'body':
                'Company updates are now in one place.\n\nPlease review your schedule and submit requests from the Requests tab.',
            'status': 'PUBLISHED',
            'authorName': 'People Team',
            'createdAt': '2026-10-06T01:00:00Z'
          }
        ],
      _ => <Object>[],
    };
    return ResponseBody.fromString(jsonEncode({'data': value}), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }
}

Future<void> _pump(WidgetTester tester,
    {bool signedIn = true,
    bool failSchedule = false,
    bool emptyAnnouncements = false,
    bool failRequest = false,
    UserRole role = UserRole.manager,
    Map<String, Object?>? attendance,
    bool delaySchedule = false,
    bool settle = true,
    bool recentRequests = false}) async {
  if (tester.view.physicalSize / tester.view.devicePixelRatio ==
      const Size(800, 600)) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final repository = FakeAuthRepository(stored: signedIn)
    ..user = CurrentUser(
        id: 'manager-1',
        email: 'rina.putri@acme.test',
        role: role,
        organization: testUser.organization);
  final auth = AuthCubit(repository);
  await auth.restoreSession();
  final config = AppConfig.fromEnvironment(
      environmentName: 'development',
      apiBaseUrl: 'http://localhost:3000/api/v1');
  final dio = Dio()
    ..httpClientAdapter = _Fixtures(
        failSchedule: failSchedule,
        emptyAnnouncements: emptyAnnouncements,
        failRequest: failRequest,
        attendance: attendance,
        delaySchedule: delaySchedule,
        recentRequests: recentRequests);
  await tester.pumpWidget(RepaintBoundary(
      key: const Key('visual.capture'),
      child: KnectApp(
          config: config,
          apiClient: ApiClient(
              config: config, tokenStorage: FakeTokenStorage(), dio: dio),
          authRepository: repository,
          authCubit: auth)));
  if (settle) await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  if (Platform.environment['KNECT_CAPTURE_UI'] != '1') return;
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('visual.capture')));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('.agents/tasks/mobile-visual-system');
    await dir.create(recursive: true);
    await File('${dir.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  for (final fail in [false, true]) {
    testWidgets('overtime submit handles API failure=$fail', (tester) async {
      await _pump(tester, failRequest: fail);
      await tester.scrollUntilVisible(
          find.byKey(const Key('home.app.Overtime')), 160,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('home.app.Overtime')));
      await tester.pumpAndSettle();
      for (final label in ['Start', 'End']) {
        await tester.tap(find
            .ancestor(
                of: find.text(label).first, matching: find.byType(InkWell))
            .first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use time'));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField), 'Finish release work');
      await tester.tap(find.byKey(const Key('request.submit')));
      await tester.pumpAndSettle();
      if (fail) {
        expect(
            find.text('An overtime request already exists.'), findsOneWidget);
        expect(find.byKey(const Key('request.submit')), findsOneWidget);
      } else {
        expect(find.text('Overtime request submitted for approval.'),
            findsOneWidget);
        await tester.scrollUntilVisible(
            find.byKey(const Key('home.name')), -160,
            scrollable: find.byType(Scrollable).first);
        expect(find.byKey(const Key('home.name')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets(
      'request reason keeps text and dismisses keyboard with Done or a touch outside',
      (tester) async {
    await _pump(tester);
    await tester.scrollUntilVisible(
        find.byKey(const Key('home.app.Overtime')), 160,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('home.app.Overtime')));
    await tester.pumpAndSettle();
    final reason = find.byKey(const Key('request.reason'));
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Work from home');
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Work from home'), findsOneWidget);
    await tester.tap(reason);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Request overtime'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Work from home'), findsOneWidget);
  });

  testWidgets('request validation and date sheet preserve the form',
      (tester) async {
    await _pump(tester);
    await tester.scrollUntilVisible(
        find.byKey(const Key('home.app.Overtime')), 160,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('home.app.Overtime')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('request.submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Choose'), findsWidgets);
    await tester.tap(find
        .ancestor(of: find.text('Date').first, matching: find.byType(InkWell))
        .first);
    await tester.pumpAndSettle();
    expect(find.text('Select date'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Request overtime'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('attendance history changes month and shows empty history',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home.app.Attendance Log')));
    await tester.pumpAndSettle();
    expect(find.text('No attendance yet'), findsOneWidget);
    expect(find.text('0 attendance records'), findsOneWidget);
    await tester.tap(find.byKey(const Key('attendance.period')));
    await tester.pumpAndSettle();
    expect(find.text('Select period'), findsOneWidget);
    await tester.tap(find.byKey(
        ValueKey('calendar.month.${Clock.today('Asia/Jakarta').year}-1')));
    await tester.pump();
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('No attendance yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'Home schedule failure offers retry and announcements have an empty state',
      (tester) async {
    await _pump(tester, failSchedule: true, emptyAnnouncements: true);
    expect(
        find.textContaining("Today's schedule could not load"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining("Today's schedule could not load"), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No announcements'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Announcements'), findsOneWidget);
    expect(find.text('Company updates will appear here.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No requests yet'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(
        find.text('Your submitted requests will appear here.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Home shows skeletons while loading, then content',
      (tester) async {
    await _pump(tester, delaySchedule: true, settle: false);
    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Regular Shift'), findsOneWidget);
    expect(find.byKey(const Key('home.clockIn')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final (role, allowed) in [
    (UserRole.employee, false),
    (UserRole.manager, true),
    (UserRole.hr, true),
  ]) {
    testWidgets('Home Approvals app for ${role.name} shown=$allowed',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1400);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pump(tester, role: role);
      final allApps = find.byKey(const Key('home.app.All Apps'));
      await tester.ensureVisible(allApps);
      await tester.tap(allApps);
      await tester.pumpAndSettle();
      expect(find.text('All apps'), findsOneWidget);
      expect(find.byKey(const Key('home.allApps.My Reviews')), findsOneWidget);
      expect(find.byKey(const Key('home.allApps.Approvals')),
          allowed ? findsOneWidget : findsNothing);
      expect(find.byKey(const Key('home.app.Approvals')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final (state, clockIn, clockOut, canIn, canOut) in [
    ('not clocked in', null, null, true, false),
    ('clocked in', '2026-10-06T02:05:00Z', null, false, true),
    (
      'clocked out',
      '2026-10-06T02:05:00Z',
      '2026-10-06T10:00:00Z',
      false,
      false
    ),
  ]) {
    testWidgets('Home clock buttons when $state', (tester) async {
      await _pump(tester,
          attendance: clockIn == null
              ? null
              : {
                  'id': 'attendance-1',
                  'employee': {'id': 'employee-1'},
                  'date': '2026-10-06',
                  'timezone': 'Asia/Jakarta',
                  'status': 'PRESENT',
                  'clockInAt': clockIn,
                  'clockOutAt': clockOut,
                  'anomalies': <Object>[],
                });
      ButtonStyleButton button(String key) =>
          tester.widget<ButtonStyleButton>(find.byKey(Key(key)));
      if (canIn) {
        expect(button('home.clockIn').enabled, isTrue);
        expect(find.byKey(const Key('home.clockOut')), findsNothing);
      } else {
        expect(find.byKey(const Key('home.clockIn')), findsNothing);
        expect(button('home.clockOut').enabled, canOut);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final beforeOpening in [true, false]) {
    testWidgets(
        'Home keeps Clock In disabled when window is ${beforeOpening ? 'not open' : 'closed'}',
        (tester) async {
      await _pump(tester);
      final fixture = tester
          .widget<KnectApp>(find.byType(KnectApp))
          .apiClient
          .dio
          .httpClientAdapter as _Fixtures;
      final now = DateTime.now().toUtc();
      fixture.clockInOpensAt =
          now.add(Duration(hours: beforeOpening ? 1 : -2)).toIso8601String();
      fixture.clockInClosesAt =
          now.add(Duration(hours: beforeOpening ? 2 : -1)).toIso8601String();
      final cubit =
          tester.element(find.byKey(const Key('home.name'))).read<TodayCubit>();
      await tester.runAsync(cubit.load);
      await tester.pumpAndSettle();
      expect(cubit.state.valueOrPrevious!.needsClockIn, isTrue);
      expect(find.byKey(const Key('home.clockOut')), findsNothing);
      expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('home.clockIn')))
              .onPressed,
          isNull);
      expect(
          find.textContaining(
              beforeOpening ? 'Clock-in opens at' : 'Clock-in closed'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final brightness in Brightness.values) {
    testWidgets(
        'Home failed refresh retains schedule and Retry recovers in ${brightness.name} at 200% text',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pump(tester);
      final fixture = tester
          .widget<KnectApp>(find.byType(KnectApp))
          .apiClient
          .dio
          .httpClientAdapter as _Fixtures;
      final cubit =
          tester.element(find.byKey(const Key('home.name'))).read<TodayCubit>();
      expect(cubit.state, isA<AsyncData<TodayStatus>>());
      fixture.failSchedule = true;
      await tester.runAsync(cubit.load);
      await tester.pumpAndSettle();
      expect(cubit.state, isA<AsyncError<TodayStatus>>());
      expect(find.text('Regular Shift'), findsOneWidget);
      final retry = find.byKey(const Key('home.retryAttendance'));
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      expect(
          find.byKey(const Key('home.attendanceRefreshError')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(tester, 'refresh-error-${brightness.name}-320-2x');
      final requestsBeforeRetry = fixture.scheduleGets;
      fixture.failSchedule = false;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(fixture.scheduleGets, requestsBeforeRetry + 1);
      expect(cubit.state, isA<AsyncData<TodayStatus>>());
      expect(find.text('Regular Shift'), findsOneWidget);
      expect(
          find.byKey(const Key('home.attendanceRefreshError')), findsNothing);
      expect(find.byKey(const Key('home.retryAttendance')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Home requests only the three announcement previews it displays',
      (tester) async {
    await _pump(tester);
    final fixture = tester
        .widget<KnectApp>(find.byType(KnectApp))
        .apiClient
        .dio
        .httpClientAdapter as _Fixtures;
    expect(fixture.announcementLimits, [3]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Home recent request opens its actual details', (tester) async {
    await _pump(tester, recentRequests: true);
    await tester.scrollUntilVisible(
        find.byKey(const Key('home.request.leave-home-1')), 180,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Annual leave'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    await _capture(tester, 'refined-recent-requests');
    await tester.tap(find.byKey(const Key('home.request.leave-home-1')));
    await tester.pumpAndSettle();
    expect(find.text('Request details'), findsOneWidget);
    expect(find.text('Annual leave'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final brightness in Brightness.values) {
    testWidgets('Splash artwork is readable in ${brightness.name}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(RepaintBoundary(
          key: const Key('visual.capture'),
          child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: Scaffold(
                  body: MediaQuery(
                      data: const MediaQueryData(disableAnimations: true),
                      child: SplashArtwork(
                          milliseconds: 2000,
                          dark: brightness == Brightness.dark))))));
      await tester.pump();
      expect(find.text('Your workspace, connected.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(tester, 'approved-splash-${brightness.name}');
      await tester.pumpWidget(const SizedBox.shrink());
    });
    testWidgets('Home reflows at 320dp and 200% text in ${brightness.name}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pump(tester);
      expect(tester.takeException(), isNull);
      await _capture(tester, 'approved-home-${brightness.name}-320-2x');
      await tester.scrollUntilVisible(find.text('Recent requests'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('Recent requests'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  setUpAll(() async {
    for (final pair in [
      ('Roboto', 'KNECT_UI_FONT'),
      ('Newsreader', 'KNECT_UI_EDITORIAL_FONT'),
      ('MaterialIcons', 'KNECT_UI_ICON_FONT')
    ]) {
      final path = Platform.environment[pair.$2];
      if (path == null) continue;
      final loader = FontLoader(pair.$1)
        ..addFont(File(path)
            .readAsBytes()
            .then((bytes) => ByteData.sublistView(bytes)));
      await loader.load();
    }
  });
  for (final size in [(390.0, 1.0), (320.0, 1.0), (320.0, 1.3)]) {
    final (width, scale) = size;
    testWidgets('priority screens build at width $width and text scale $scale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pump(tester);
      expect(find.text('Rina Putri'), findsOneWidget);
      expect(Theme.of(tester.element(find.text('Rina Putri'))).brightness,
          Brightness.light);
      expect(tester.takeException(), isNull);
      await _capture(tester, 'home-$width');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home.app.Live Attendance')));
      await tester.pumpAndSettle();
      expect(find.text('Live Attendance'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(tester, 'live-attendance-$width');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inbox'));
      await tester.pumpAndSettle();
      expect(find.text('Need My Approval'), findsOneWidget);
      expect(find.text('No notifications'), findsOneWidget);
      await _capture(tester, 'inbox-$width');
      await tester.tap(find.text('Need My Approval'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Request', skipOffstage: false).last);
      await tester.pumpAndSettle();
      expect(find.text('Approval inbox'), findsOneWidget);
      await _capture(tester, 'requests-$width');
      await tester.tap(find.byKey(const Key('requests.new')));
      await tester.pumpAndSettle();
      expect(find.text('Attendance correction'), findsOneWidget);
      await tester.tap(find.text('Overtime').last);
      await tester.pumpAndSettle();
      expect(find.text('Request overtime'), findsOneWidget);
      expect(find.byKey(const Key('request.submit')), findsOneWidget);
      await _capture(tester, 'overtime-form-$width');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();
      expect(find.text('Personal Info'), findsOneWidget);
      await _capture(tester, 'account-$width');
      await tester.scrollUntilVisible(
          find.byKey(const Key('profile.signOut')), 100,
          scrollable: find.byType(Scrollable).last);
      expect(find.byKey(const Key('profile.signOut')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Welcome to your workday'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Welcome to your workday'));
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
      expect(find.byType(HtmlWidget), findsOneWidget);
      expect(
          find.textContaining('Company updates are now in one place.',
              findRichText: true),
          findsOneWidget);
      await _capture(tester, 'announcement-$width');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('attendance location and selfie error states use light chrome',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const camera = MethodChannel('plugins.flutter.io/camera');
    const location = MethodChannel('flutter.baseflow.com/geolocator');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        camera, (call) async => call.method == 'availableCameras' ? [] : null);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        location,
        (call) async =>
            call.method == 'isLocationServiceEnabled' ? false : null);
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(camera, null);
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(location, null);
    });
    await _pump(tester);
    final schedule = TodaySchedule.fromJson({
      'date': '2026-10-06',
      'timezone': 'Asia/Jakarta',
      'status': 'SCHEDULED',
      'startsAt': '2026-10-06T02:00:00Z',
      'endsAt': '2026-10-06T10:00:00Z',
      'shift': {'name': 'Regular Shift'},
      'faceVerificationRequired': true,
      'faceReferenceReady': true
    });
    final navigator = Navigator.of(
        tester.element(find.byKey(const Key('home.name'))),
        rootNavigator: true);
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => ClockLocationScreen(
            action: ClockAction.clockIn, schedule: schedule)));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'attendance-location');
    navigator.pop();
    await tester.pumpAndSettle();
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => ClockSelfieScreen(
            action: ClockAction.clockIn,
            schedule: schedule,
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
                headingAccuracy: 0))));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('No camera found on this device.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'attendance-selfie');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('normal text and primary action labels meet AA contrast', () {
    for (final (foreground, background) in [
      (KnectColors.surface, KnectColors.strongPrimary),
      (KnectColors.textPrimary, KnectColors.background),
      (KnectColors.textSecondary, KnectColors.surface),
      (KnectColors.mutedText, KnectColors.lilacSurface),
    ]) {
      final a = foreground.computeLuminance();
      final b = background.computeLuminance();
      expect(((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05),
          greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('sign in follows the device dark mode', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _pump(tester, signedIn: false);
    expect(
        Theme.of(tester.element(find.text('Sign in to your account')))
            .brightness,
        Brightness.dark);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'login');
  });
}
