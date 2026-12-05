import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'core/brand/brand.dart';
import 'shared/widgets/startup_splash.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/notifications/firebase_notifications.dart';
import 'core/routing/app_router.dart';
import 'core/storage/device_identity.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_cubit.dart';
import 'features/announcements/data/announcements_repository.dart';
import 'features/announcements/presentation/announcement_detail_screen.dart';
import 'features/approvals/data/approvals_repository.dart';
import 'features/attendance/data/attendance_repository.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/employee/data/directory_repository.dart';
import 'features/documents/data/documents_repository.dart';
import 'features/employee/data/employee_repository.dart';
import 'features/notifications/data/notifications_repository.dart';
import 'features/notifications/presentation/foreground_banner.dart';
import 'features/payroll/data/payslip_repository.dart';
import 'features/performance/data/performance_repository.dart';
import 'features/reimbursement/data/reimbursement_repository.dart';
import 'features/requests/data/requests_repository.dart';
import 'features/shell/signed_in_scope.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final config = AppConfig.fromEnvironment();
  final tokenStorage = SecureTokenStorage();
  final apiClient = ApiClient(config: config, tokenStorage: tokenStorage);
  final deviceIdentity = SecureDeviceIdentity();
  final firebaseNotifications = FirebaseNotifications(
    api: apiClient,
    deviceIdentity: deviceIdentity,
  );
  final authRepository = ApiAuthRepository(
    api: apiClient,
    tokenStorage: tokenStorage,
    deviceIdentity: deviceIdentity,
    beforeSignOut: firebaseNotifications.unregister,
  );
  final authCubit = AuthCubit(authRepository);

  runApp(
    KnectApp(
      config: config,
      apiClient: apiClient,
      authRepository: authRepository,
      authCubit: authCubit,
      firebaseNotifications: firebaseNotifications,
      showSplash: true,
    ),
  );
}

class KnectApp extends StatefulWidget {
  const KnectApp({
    required this.config,
    required this.apiClient,
    required this.authRepository,
    required this.authCubit,
    this.firebaseNotifications,
    this.showSplash = false,
    super.key,
  });

  final AppConfig config;
  final ApiClient apiClient;
  final AuthRepository authRepository;
  final AuthCubit authCubit;
  final FirebaseNotifications? firebaseNotifications;
  final bool showSplash;

  @override
  State<KnectApp> createState() => _KnectAppState();
}

class _KnectAppState extends State<KnectApp> {
  late final AppRouter _appRouter;
  final ForegroundNotificationOverlayController _bannerController =
      ForegroundNotificationOverlayController();

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(widget.authCubit);
    widget.firebaseNotifications?.setHandlers(
      onForeground: _showForegroundNotification,
      onOpened: _openNotification,
    );
    if (widget.authCubit.state.status == AuthStatus.authenticated) {
      final notifications = widget.firebaseNotifications;
      if (notifications != null) unawaited(notifications.start());
    }
  }

  @override
  void dispose() {
    _appRouter.dispose();
    widget.authCubit.close();
    widget.apiClient.close();
    if (widget.firebaseNotifications != null) {
      unawaited(widget.firebaseNotifications!.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: widget.config),
        RepositoryProvider.value(value: widget.apiClient),
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider(create: (_) => EmployeeRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => DirectoryRepository(widget.apiClient)),
        RepositoryProvider(
          create: (_) =>
              AttendanceRepository(widget.apiClient, SecureDeviceIdentity()),
        ),
        RepositoryProvider(create: (_) => RequestsRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => ApprovalsRepository(widget.apiClient)),
        RepositoryProvider(
          create: (_) => NotificationsRepository(widget.apiClient),
          dispose: (repository) => unawaited(repository.dispose()),
        ),
        RepositoryProvider(create: (_) => PayslipRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => ReimbursementRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => PerformanceRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => AnnouncementsRepository(widget.apiClient)),
        RepositoryProvider(
            create: (_) => DocumentsRepository(widget.apiClient)),
      ],
      child: BlocProvider.value(
        value: widget.authCubit,
        child: BlocListener<AuthCubit, AuthState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (_, state) {
            if (state.status == AuthStatus.authenticated &&
                widget.firebaseNotifications != null) {
              unawaited(widget.firebaseNotifications!.start());
            } else if (state.status != AuthStatus.authenticated) {
              _bannerController.clearAll();
            }
          },
          child: MaterialApp.router(
            title: Brand.name,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.system,
            routerConfig: _appRouter.router,
            builder: (context, child) => widget.showSplash
                ? StartupSplash(
                    initialize: widget.authCubit.restoreSession,
                    child: _SessionScope(child: child!))
                : _SessionScope(child: child!),
          ),
        ),
      ),
    );
  }

  void _showForegroundNotification(RemoteMessage message) {
    final context = _appRouter.navigatorKey.currentContext;
    if (context == null) {
      return;
    }
    context.read<NotificationsRepository>().notifyForegroundReceived();
    final notification = message.notification;
    if (notification == null) {
      return;
    }
    final overlay = _appRouter.navigatorKey.currentState?.overlay;
    if (overlay == null) {
      return;
    }
    final title = notification.title ?? 'New update';
    final body = notification.body ?? '';
    final dedupeKey = message.messageId ??
        '${title}_${body}_${message.data['targetId'] ?? message.data['announcementId'] ?? ''}';
    _bannerController.show(
      overlay,
      ForegroundBannerItem(
        dedupeKey: dedupeKey,
        title: title,
        body: body,
        onTap: () => _openNotification(message),
      ),
    );
  }

  void _openNotification(RemoteMessage message) {
    final announcementId = message.data['announcementId'];
    if (announcementId is String && announcementId.isNotEmpty) {
      _appRouter.navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => AnnouncementDetailScreen(id: announcementId),
        ),
      );
      return;
    }
    final targetType = message.data['targetType'];
    final targetId = message.data['targetId'];
    if (targetType is! String || targetId is! String || targetId.isEmpty) {
      return;
    }
    _appRouter.router.go(
      Uri(
        path: AppRoutes.requests,
        queryParameters: {
          'targetType': targetType,
          'targetId': targetId,
          if (message.data['approvalId'] case final String id) 'approvalId': id
        },
      ).toString(),
    );
  }
}

/// Wraps every route in [SignedInScope]. Its state is replaced on each new
/// sign-in and kept through sign-out until the router leaves the signed-in
/// pages; its cubits are lazy, so nothing loads on the sign-in screen.
class _SessionScope extends StatefulWidget {
  const _SessionScope({required this.child});

  final Widget child;

  @override
  State<_SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<_SessionScope> {
  int _session = 0;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != AuthStatus.authenticated &&
          current.status == AuthStatus.authenticated,
      listener: (context, _) => setState(() => _session++),
      child: SignedInScope(key: ValueKey(_session), child: widget.child),
    );
  }
}
