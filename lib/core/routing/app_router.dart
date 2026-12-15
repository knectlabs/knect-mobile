import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_cubit.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/password_screen.dart';
import '../../features/employee/presentation/employees_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/inbox/presentation/inbox_screen.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/requests/presentation/requests_screen.dart';
import '../../features/requests/data/requests_repository.dart';
import '../../shared/widgets/knect_duo_icon.dart';
import '../theme/knect_tokens.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const changePassword = '/change-password';
  static const home = '/home';
  static const employees = '/employees';
  static const requests = '/requests';
  static const inbox = '/inbox';
  static const account = '/account';
}

class AppRouter {
  AppRouter(AuthCubit authCubit) {
    _refresh = _RouterRefresh(authCubit.stream);
    router = GoRouter(
      initialLocation: AppRoutes.home,
      navigatorKey: navigatorKey,
      refreshListenable: _refresh,
      redirect: (context, state) {
        final status = authCubit.state.status;
        final isLoginRoute = state.matchedLocation == AppRoutes.login;
        final isForgotRoute = state.matchedLocation == AppRoutes.forgotPassword;
        if (status == AuthStatus.authenticated &&
            authCubit.state.user?.mustChangePassword == true) {
          return state.matchedLocation == AppRoutes.changePassword
              ? null
              : AppRoutes.changePassword;
        }

        if (status != AuthStatus.authenticated &&
            !isLoginRoute &&
            !isForgotRoute) {
          return AppRoutes.login;
        }
        if (status == AuthStatus.authenticated && isLoginRoute) {
          return AppRoutes.home;
        }
        if (status == AuthStatus.authenticated &&
            state.matchedLocation == AppRoutes.changePassword &&
            authCubit.state.user?.mustChangePassword == false &&
            state.uri.queryParameters['optional'] != 'true') {
          return AppRoutes.home;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, __) => const PasswordScreen(resetRequest: true),
        ),
        GoRoute(
          path: AppRoutes.changePassword,
          builder: (_, __) => const PasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => _TabShell(shell: shell),
          branches: [
            for (final (path, screen) in const [
              (AppRoutes.home, HomeScreen()),
              (AppRoutes.employees, EmployeesScreen()),
              (AppRoutes.requests, RequestsScreen()),
              (AppRoutes.inbox, InboxScreen()),
              (AppRoutes.account, ProfileScreen()),
            ])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, state) => path == AppRoutes.requests
                        ? RequestsScreen(target: _requestTarget(state))
                        : screen,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  late final _RouterRefresh _refresh;
  final navigatorKey = GlobalKey<NavigatorState>();
  late final GoRouter router;

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}

RequestTarget? _requestTarget(GoRouterState state) {
  final type = state.uri.queryParameters['targetType'];
  final id = state.uri.queryParameters['targetId'];
  if (type == null || id == null || id.isEmpty) return null;
  return RequestTarget(
    type: type,
    id: id,
    approvalId: state.uri.queryParameters['approvalId'],
  );
}

/// Bottom navigation bar matching Knect.html `nav`:
/// full-width white surface, 1px top border `#ebedf5`, soft top shadow,
/// custom active/inactive SVG icons, 42x29 `#eeebff` pill, bold 11px DM Sans.
class _TabShell extends StatelessWidget {
  const _TabShell({required this.shell});

  final StatefulNavigationShell shell;

  static const _items = [
    (label: 'Home', icon: KnectNavIconName.home, key: null),
    (label: 'People', icon: KnectNavIconName.people, key: null),
    (label: 'Requests', icon: KnectNavIconName.requests, key: null),
    (label: 'Inbox', icon: KnectNavIconName.inbox, key: Key('nav.inbox')),
    (label: 'Account', icon: KnectNavIconName.account, key: null),
  ];

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<UnreadCountCubit>().state;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;

    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          border: Border(
            top: BorderSide(color: colors.outlineVariant, width: 1),
          ),
          boxShadow: light ? KnectColors.navShadow : null,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavItem(
                      key: _items[i].key,
                      label: _items[i].label,
                      icon: _items[i].icon,
                      selected: shell.currentIndex == i,
                      badgeCount: i == 3 ? unread : 0,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (i == 3) {
                          context.read<UnreadCountCubit>().refresh();
                        }
                        shell.goBranch(
                          i,
                          initialLocation: i == shell.currentIndex,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
    super.key,
  });

  final String label;
  final KnectNavIconName icon;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final pillColor = selected
        ? (light ? KnectColors.lilacSurface : colors.primaryContainer)
        : Colors.transparent;
    final labelColor =
        selected ? colors.primary : colors.onSurfaceVariant;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 42,
                    height: 29,
                    decoration: BoxDecoration(
                      color: pillColor,
                      borderRadius: BorderRadius.circular(KnectRadius.tabItem),
                    ),
                    alignment: Alignment.center,
                    child: KnectNavIcon(icon, selected: selected, size: 22),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -2,
                      top: -3,
                      child: Container(
                        constraints:
                            const BoxConstraints(minWidth: 16, minHeight: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: KnectColors.badgeRed,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colors.surfaceContainerLowest,
                            width: 1.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: const TextStyle(
                            fontFamily: KnectTypography.fontFamily,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
