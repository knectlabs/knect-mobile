import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:knect_mobile/core/async/async_value.dart';
import 'package:knect_mobile/core/config/app_config.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/storage/device_identity.dart';
import 'package:knect_mobile/core/storage/token_storage.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/announcements/application/announcements_cubit.dart';
import 'package:knect_mobile/features/announcements/data/announcements_repository.dart';
import 'package:knect_mobile/features/announcements/presentation/announcement_detail_screen.dart';
import 'package:knect_mobile/features/announcements/presentation/announcements_screen.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';
import 'package:knect_mobile/features/attendance/presentation/clock_screen.dart';
import 'package:knect_mobile/features/auth/application/auth_cubit.dart';
import 'package:knect_mobile/features/employee/data/employee_repository.dart';
import 'package:knect_mobile/features/notifications/data/notifications_repository.dart';
import 'package:knect_mobile/features/notifications/presentation/notifications_screen.dart';
import 'package:knect_mobile/shared/widgets/knect_duo_icon.dart';
import 'package:knect_mobile/features/shell/signed_in_scope.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_token_storage.dart';

// 1x1 transparent PNG.
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(Object? body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

AppConfig get _config => AppConfig.fromEnvironment(
      environmentName: 'development',
      apiBaseUrl: 'http://localhost:3000/api/v1',
    );

ApiClient _makeApi(
  Future<ResponseBody> Function(RequestOptions options) handler,
) {
  final dio = Dio()..httpClientAdapter = _RecordingAdapter(handler);
  return ApiClient(
    config: _config,
    tokenStorage: FakeTokenStorage(
      const AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
    ),
    dio: dio,
  );
}

class _FakeDeviceIdentity implements DeviceIdentity {
  @override
  Future<DeviceInfo> current() async =>
      const DeviceInfo(identifier: 'test-device', platform: 'android');
}

class _FakeEmployeeRepository implements EmployeeRepository {
  @override
  Future<EmployeeProfile?> me() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGeolocator extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async =>
      Position(
        latitude: -6.25,
        longitude: 106.85,
        timestamp: DateTime.utc(2026, 12, 1, 1),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
}

void main() {
  test('Announcement.fromJson parses v2 fields and falls back for legacy HTML', () {
    final v2 = Announcement.fromJson({
      'id': 'a-1',
      'title': 'Holiday Policy',
      'body': '<h2>Notice</h2><p>Office closed.</p>',
      'bodyText': 'Notice Office closed.',
      'category': 'HOLIDAY',
      'status': 'PUBLISHED',
      'publishedAt': '2026-12-01T01:00:00.000Z',
      'editedAt': '2026-12-01T02:00:00.000Z',
      'authorName': 'HR Team',
      'attachments': [
        {
          'id': 'att-1',
          'name': 'calendar.pdf',
          'contentType': 'application/pdf',
          'size': 2048,
          'url': '/api/v1/files/attachments/att-1',
        },
      ],
      'audience': {
        'type': 'OFFICES',
        'ids': ['office-1'],
      },
      'createdAt': '2026-12-01T00:00:00.000Z',
    });

    expect(v2.bodyText, 'Notice Office closed.');
    expect(v2.category, 'HOLIDAY');
    expect(announcementCategoryLabel(v2.category), 'Holiday');
    expect(v2.editedAt, isNotNull);
    expect(v2.attachments, hasLength(1));
    expect(v2.attachments.first.name, 'calendar.pdf');
    expect(v2.attachments.first.size, 2048);
    expect(v2.audience?.type, 'OFFICES');
    expect(v2.audience?.ids, ['office-1']);

    final legacy = Announcement.fromJson({
      'id': 'a-2',
      'title': 'Legacy Notice',
      'body': '<h2>Update</h2><p>Hello &amp; welcome!<br/>Line 2</p>',
      'status': 'PUBLISHED',
      'createdAt': '2026-12-01T00:00:00.000Z',
    });

    expect(legacy.category, 'GENERAL');
    expect(announcementCategoryLabel(legacy.category), 'General');
    expect(legacy.bodyText, 'Update Hello & welcome! Line 2');
    expect(legacy.editedAt, isNull);
    expect(legacy.attachments, isEmpty);
    expect(legacy.audience, isNull);

    expect(announcementCategoryLabel('HR'), 'HR');
    expect(announcementCategoryLabel('EVENT'), 'Event');
    expect(announcementCategoryLabel('POLICY'), 'Policy');
  });

  test('resolveApiFileUri normalizes relative and full file URLs to API host', () {
    final api = _makeApi((_) async => _jsonResponse({'data': null}));

    expect(
      resolveApiFileUri(api, '/api/v1/files/org-1/photo.png')?.toString(),
      'http://localhost:3000/api/v1/files/org-1/photo.png',
    );
    expect(
      resolveApiFileUri(api, '/api/files/org-1/photo.png')?.toString(),
      'http://localhost:3000/api/v1/files/org-1/photo.png',
    );
    expect(
      resolveApiFileUri(
        api,
        'https://other-tunnel.example/api/v1/files/attachments/att-9',
      )?.toString(),
      'http://localhost:3000/api/v1/files/attachments/att-9',
    );
  });

  test('AnnouncementsRepository.list sends search and category query params', () async {
    Map<String, dynamic>? recordedParams;
    final api = _makeApi((options) async {
      recordedParams = Map<String, dynamic>.from(options.queryParameters);
      return _jsonResponse({
        'data': [
          {
            'id': 'a-1',
            'title': 'Policy Update',
            'body': '<p>Details</p>',
            'bodyText': 'Details',
            'category': 'POLICY',
            'status': 'PUBLISHED',
            'createdAt': '2026-12-01T00:00:00.000Z',
          }
        ],
        'meta': {'page': 1, 'limit': 10, 'total': 1, 'totalPages': 1},
      });
    });
    final repo = AnnouncementsRepository(api);

    final items = await repo.list(
      search: 'policy',
      category: 'POLICY',
      page: 1,
      limit: 10,
    );

    expect(items, hasLength(1));
    expect(recordedParams, {
      'page': 1,
      'limit': 10,
      'search': 'policy',
      'category': 'POLICY',
    });
  });

  test('AnnouncementsCubit debounces search and applies active category filters', () async {
    final requests = <Map<String, dynamic>>[];
    final api = _makeApi((options) async {
      requests.add(Map<String, dynamic>.from(options.queryParameters));
      return _jsonResponse({'data': <Object>[]});
    });
    final cubit = AnnouncementsCubit(AnnouncementsRepository(api), autoload: false);

    await cubit.load();
    expect(requests, hasLength(1));

    cubit.setCategory('HR');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(requests.last['category'], 'HR');

    cubit.setSearch('b');
    cubit.setSearch('bonus');
    expect(requests, hasLength(2));
    await Future<void>.delayed(const Duration(milliseconds: 420));
    expect(requests, hasLength(3));
    expect(requests.last['search'], 'bonus');
    expect(requests.last['category'], 'HR');

    await cubit.close();
  });

  testWidgets(
      'AnnouncementsScreen filters by category & search and handles empty states at 320dp 1.3x',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final api = _makeApi((options) async {
      final category = options.queryParameters['category'] as String?;
      final search = options.queryParameters['search'] as String?;
      if (search == 'missing') {
        return _jsonResponse({'data': <Object>[]});
      }
      if (category == 'HR') {
        return _jsonResponse({
          'data': [
            {
              'id': 'a-hr',
              'title': 'HR Benefits',
              'body': '<p>Annual enrollment opens Monday.</p>',
              'bodyText': 'Annual enrollment opens Monday.',
              'category': 'HR',
              'status': 'PUBLISHED',
              'authorName': 'People Team',
              'attachments': [
                {
                  'id': 'att-1',
                  'name': 'guide.pdf',
                  'contentType': 'application/pdf',
                  'size': 512000,
                  'url': '/api/v1/files/attachments/att-1',
                },
              ],
              'createdAt': '2026-12-01T00:00:00.000Z',
            },
          ],
        });
      }
      return _jsonResponse({
        'data': [
          {
            'id': 'a-gen',
            'title': 'Office Townhall',
            'body': '<p>Join us <strong>Friday</strong> afternoon.</p>',
            'bodyText': 'Join us Friday afternoon.',
            'category': 'EVENT',
            'status': 'PUBLISHED',
            'authorName': 'Operations',
            'createdAt': '2026-12-01T00:00:00.000Z',
          },
        ],
      });
    });

    final auth = AuthCubit(FakeAuthRepository(stored: true));
    await auth.restoreSession();

    await tester.pumpWidget(
      RepositoryProvider<AnnouncementsRepository>.value(
        value: AnnouncementsRepository(api),
        child: BlocProvider.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const AnnouncementsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Office Townhall'), findsOneWidget);
    expect(find.text('Join us Friday afternoon.'), findsOneWidget);
    expect(find.text('Event'), findsWidgets);

    await tester.tap(find.byKey(const Key('announcements.category.HR')));
    await tester.pumpAndSettle();

    expect(find.text('HR Benefits'), findsOneWidget);
    expect(find.text('Annual enrollment opens Monday.'), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('announcements.search')),
      'missing',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('No matching announcements'), findsOneWidget);
    expect(find.text('No announcements'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AnnouncementDetailScreen renders rich HTML, authenticated inline image, Edited label, and attachments',
      (tester) async {
    String? imageAuthHeader;
    String? requestedImagePath;
    final api = _makeApi((options) async {
      if (options.path.contains('/api/v1/files/org-1/banner.png')) {
        imageAuthHeader = options.headers['Authorization'] as String?;
        requestedImagePath = options.path;
        return ResponseBody.fromBytes(_pngBytes, 200);
      }
      return _jsonResponse({'data': null}, statusCode: 404);
    });

    final auth = AuthCubit(FakeAuthRepository(stored: true));
    await auth.restoreSession();

    final announcement = Announcement.fromJson({
      'id': 'a-detail',
      'title': 'Updated Policy',
      'body':
          '<h2>Section Title</h2><p>Read the <a href="https://example.com">guide</a>.</p><ul><li>First item</li></ul><blockquote>Important quote</blockquote><img src="/api/files/org-1/banner.png" alt="Banner" />',
      'bodyText': 'Section Title Read the guide. First item Important quote',
      'category': 'POLICY',
      'status': 'PUBLISHED',
      'publishedAt': '2026-12-01T01:00:00.000Z',
      'editedAt': '2026-12-01T03:00:00.000Z',
      'authorName': 'HR Team',
      'attachments': [
        {
          'id': 'att-1',
          'name': 'policy-2026.pdf',
          'contentType': 'application/pdf',
          'size': 1572864,
          'url': '/api/v1/files/attachments/att-1',
        },
      ],
      'createdAt': '2026-12-01T00:00:00.000Z',
    });

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ApiClient>.value(value: api),
          RepositoryProvider<AnnouncementsRepository>.value(
            value: AnnouncementsRepository(api),
          ),
        ],
        child: BlocProvider.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.light,
            home: AnnouncementDetailScreen(announcement: announcement),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('POLICY · '), findsOneWidget);
    expect(find.text('Updated Policy'), findsOneWidget);
    expect(find.text('Edited'), findsOneWidget);
    expect(find.byType(HtmlWidget), findsOneWidget);
    expect(
      find.textContaining('Section Title', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Important quote', findRichText: true),
      findsOneWidget,
    );
    expect(requestedImagePath, contains('/api/v1/files/org-1/banner.png'));
    expect(imageAuthHeader, 'Bearer access');

    await tester.scrollUntilVisible(find.text('Attachments'), 200);
    expect(find.text('Attachments'), findsOneWidget);
    expect(find.text('policy-2026.pdf'), findsOneWidget);
    expect(find.text('1.5 MB'), findsOneWidget);
    expect(find.byIcon(Icons.download_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ANNOUNCEMENT_PUBLISHED notification uses campaign icon and opens AnnouncementDetailScreen',
      (tester) async {
    var markedRead = false;
    final api = _makeApi((options) async {
      if (options.path == '/notifications/me') {
        return _jsonResponse({
          'data': [
            {
              'id': 'n-ann',
              'type': 'ANNOUNCEMENT_PUBLISHED',
              'title': 'New announcement: Year-End Party',
              'message': 'Join us on December 20!',
              'data': {'announcementId': 'ann-99'},
              'readAt': null,
              'createdAt': '2026-12-01T01:00:00.000Z',
            },
          ],
          'meta': {'page': 1, 'limit': 25, 'total': 1, 'totalPages': 1},
        });
      }
      if (options.path == '/notifications/n-ann/read') {
        markedRead = true;
        return _jsonResponse({'data': null});
      }
      if (options.path == '/notifications/me/unread-count') {
        return _jsonResponse({'data': {'unread': markedRead ? 0 : 1}});
      }
      if (options.path == '/announcements/ann-99') {
        return _jsonResponse({
          'data': {
            'id': 'ann-99',
            'title': 'Year-End Party',
            'body': '<p>Join us on December 20!</p>',
            'bodyText': 'Join us on December 20!',
            'category': 'EVENT',
            'status': 'PUBLISHED',
            'authorName': 'People Team',
            'createdAt': '2026-12-01T01:00:00.000Z',
          },
        });
      }
      return _jsonResponse({'data': <Object>[]});
    });

    final notificationsRepo = NotificationsRepository(api);
    final announcementsRepo = AnnouncementsRepository(api);
    final unread = UnreadCountCubit(notificationsRepo);
    final auth = AuthCubit(FakeAuthRepository(stored: true));
    await auth.restoreSession();

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ApiClient>.value(value: api),
          RepositoryProvider<NotificationsRepository>.value(
            value: notificationsRepo,
          ),
          RepositoryProvider<AnnouncementsRepository>.value(
            value: announcementsRepo,
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: unread),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: NotificationsList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(KnectDuoIcon), findsOneWidget);
    await tester.tap(find.text('New announcement: Year-End Party'));
    await tester.pumpAndSettle();

    expect(markedRead, isTrue);
    expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
    expect(find.text('Year-End Party'), findsOneWidget);
    expect(find.text('EVENT · 1 DEC 2026'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await unread.close();
      await auth.close();
      await notificationsRepo.dispose();
    });
  });

  testWidgets(
      'openClock refreshes TodayCubit before opening ClockLocationScreen so updated office pin applies',
      (tester) async {
    GeolocatorPlatform.instance = _FakeGeolocator();
    var scheduleFetchCount = 0;
    final api = _makeApi((options) async {
      if (options.path == '/schedules/me/today') {
        scheduleFetchCount++;
        final movedOffice = scheduleFetchCount >= 2;
        return _jsonResponse({
          'data': {
            'date': '2026-12-01',
            'timezone': 'Asia/Jakarta',
            'status': 'SCHEDULED',
            'startsAt': '2026-12-01T02:00:00Z',
            'endsAt': '2026-12-01T10:00:00Z',
            'shift': {'name': 'Regular Shift'},
            'office': {
              'name': movedOffice ? 'New HQ' : 'Old HQ',
              'latitude': movedOffice ? -6.25 : -6.20,
              'longitude': movedOffice ? 106.85 : 106.80,
              'radiusMeters': 100,
            },
          },
        });
      }
      if (options.path == '/attendance/me/today') {
        return _jsonResponse({'data': null});
      }
      return _jsonResponse({'data': null});
    });

    final attendanceRepo = AttendanceRepository(api, _FakeDeviceIdentity());
    final todayCubit = TodayCubit(attendanceRepo);
    final profileCubit = ProfileCubit(_FakeEmployeeRepository());
    final auth = AuthCubit(FakeAuthRepository(stored: true));
    await auth.restoreSession();

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AttendanceRepository>.value(value: attendanceRepo),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: todayCubit),
            BlocProvider.value(value: profileCubit),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => openClock(context, ClockAction.clockIn),
                    child: const Text('Clock In'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(todayCubit.state.valueOrPrevious?.schedule.office?.name, 'Old HQ');
    expect(scheduleFetchCount, 1);

    await tester.tap(find.text('Clock In'));
    await tester.pumpAndSettle();

    expect(scheduleFetchCount, 2);
    final screen =
        tester.widget<ClockLocationScreen>(find.byType(ClockLocationScreen));
    expect(screen.schedule.office?.name, 'New HQ');
    expect(screen.schedule.office?.latitude, -6.25);
    expect(screen.schedule.office?.longitude, 106.85);
    expect(find.text('You are in the office area'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await todayCubit.close();
      await profileCubit.close();
      await auth.close();
    });
  });
}
