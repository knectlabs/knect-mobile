import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/async/async_value.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/detail_list.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/menu_tile.dart';
import '../../../shared/widgets/navigation.dart';
import '../../auth/application/auth_cubit.dart';
import '../../auth/domain/auth_models.dart';
import '../../documents/presentation/my_documents_screen.dart';
import '../../employee/data/employee_repository.dart';
import '../../shell/signed_in_scope.dart';
import 'profile_photo_screen.dart';

/// Account tab (Screens 31–32): KnectSkyHeroCard header, employee info,
/// security & files, sign out all devices confirmation, and separate sign out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;

  Future<void> _signOut({required bool everywhere}) async {
    final auth = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (everywhere) {
      final confirmed = await showKnectDialog(
        context,
        icon: Icons.devices_outlined,
        tone: KnectDialogTone.danger,
        title: 'Sign out of all devices?',
        message: 'You will need to sign in again on every phone and browser.',
        primaryLabel: 'Sign out everywhere',
        secondaryLabel: 'Cancel',
      );
      if (confirmed != true) return;
    }
    setState(() => _busy = true);
    try {
      if (everywhere) {
        await auth.signOutEverywhere();
      } else {
        await auth.signOut();
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not reach the server. Try again when online.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    final profileState = context.watch<ProfileCubit>().state;
    final profile = profileState.valueOrPrevious;

    void open(String title, List<_Row> rows) =>
        pushPage(context, _InfoPage(title: title, rows: rows));

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => Future.wait([
              context.read<AuthCubit>().refreshProfile(),
              context.read<ProfileCubit>().load(),
            ]),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                const LargeTitle('Account'),
                if (user == null && profile == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 19),
                    child: _ProfileUnavailable(),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(19, 2, 19, 4),
                    child: _AccountHeader(user: user, profile: profile),
                  ),
                if (profile == null &&
                    user != null &&
                    profileState is AsyncError<EmployeeProfile?>)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(19, 12, 19, 0),
                    child: _ProfileUnavailable(),
                  ),
                if (profile != null) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: MenuGroup(
                      title: 'My info',
                      children: [
                        MenuTile(
                          duoIcon: KnectDuoIconName.user,
                          label: 'Personal Info',
                          onTap: () => open('Personal Info', [
                            (
                              KnectDuoIconName.user,
                              'Full name',
                              profile.fullName
                            ),
                            (
                              KnectDuoIconName.clipboardList,
                              'Employee ID',
                              profile.code
                            ),
                            (
                              KnectDuoIconName.mail,
                              'Email',
                              profile.email ?? user?.email
                            ),
                            (
                              KnectDuoIconName.shieldPlus,
                              'Phone',
                              profile.phone
                            ),
                          ]),
                        ),
                        MenuTile(
                          duoIcon: KnectDuoIconName.briefcaseBusiness,
                          label: 'Employment Info',
                          onTap: () => open('Employment Info', [
                            (
                              KnectDuoIconName.briefcaseBusiness,
                              'Position',
                              profile.position?.name
                            ),
                            (
                              KnectDuoIconName.users,
                              'Department',
                              profile.department?.name
                            ),
                            (
                              KnectDuoIconName.building,
                              'Office',
                              profile.office?.name
                            ),
                            (
                              KnectDuoIconName.user,
                              'Manager',
                              profile.manager?.name
                            ),
                            (
                              KnectDuoIconName.calendarDays,
                              'Join date',
                              Clock.date(profile.joinDate)
                            ),
                            (
                              KnectDuoIconName.check,
                              'Status',
                              _status(profile.status)
                            ),
                          ]),
                        ),
                        MenuTile(
                          duoIcon: KnectDuoIconName.shieldPlus,
                          label: 'Emergency Contact Info',
                          onTap: () => open('Emergency Contact Info', [
                            (
                              KnectDuoIconName.user,
                              'Name',
                              profile.emergencyContactName
                            ),
                            (
                              KnectDuoIconName.shieldPlus,
                              'Phone',
                              profile.emergencyContactPhone
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 19),
                  child: MenuGroup(
                    title: 'Security & files',
                    children: [
                      MenuTile(
                        duoIcon: KnectDuoIconName.lockKeyhole,
                        label: 'Change password',
                        onTap: () => context
                            .push('${AppRoutes.changePassword}?optional=true'),
                      ),
                      MenuTile(
                        duoIcon: KnectDuoIconName.camera,
                        label: 'Profile photo',
                        onTap: () =>
                            pushPage(context, const ProfilePhotoScreen()),
                      ),
                      MenuTile(
                        duoIcon: KnectDuoIconName.folder,
                        label: 'My documents',
                        onTap: () =>
                            pushPage(context, const MyDocumentsScreen()),
                      ),
                      MenuTile(
                        duoIcon: KnectDuoIconName.logOut,
                        label: 'Sign out of all devices',
                        showChevron: false,
                        onTap: _busy ? null : () => _signOut(everywhere: true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 19),
                  child: MenuGroup(
                    children: [
                      MenuTile(
                        key: const Key('profile.signOut'),
                        duoIcon: KnectDuoIconName.logOut,
                        label: 'Sign out',
                        destructive: true,
                        showChevron: false,
                        onTap: _busy ? null : () => _signOut(everywhere: false),
                      ),
                    ],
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

String _status(String status) => switch (status) {
      'ACTIVE' => 'Active',
      'PROBATION' => 'Probation',
      'RESIGNED' => 'Resigned',
      'TERMINATED' => 'Terminated',
      final other => other,
    };

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.user, required this.profile});

  final CurrentUser? user;
  final EmployeeProfile? profile;

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName ?? user?.email ?? '';
    final role = [profile?.position?.name, profile?.department?.name]
        .whereType<String>()
        .join(' · ');
    return KnectSkyHeroCard(
      onTap: () => pushPage(context, const ProfilePhotoScreen()),
      builder: (context, accentColor, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InitialsAvatar(
            name: name,
            radius: 22,
            onBrand: true,
            foregroundOverride: accentColor,
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.65,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            role.isEmpty ? (user?.role.label ?? '') : role,
            style: const TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 14,
              color: Colors.white,
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 3),
            Text(
              user!.organization.name,
              style: const TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 12,
                color: Color(0xFFEEECFF),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

typedef _Row = (KnectDuoIconName icon, String label, String? value);

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              KnectTopBar(title: title),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                  children: [
                    DetailGroup(
                      children: [
                        for (final (icon, label, value) in rows)
                          DetailRow(duoIcon: icon, label: label, value: value),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileUnavailable extends StatelessWidget {
  const _ProfileUnavailable();

  @override
  Widget build(BuildContext context) {
    return const KnectCard(
      child: ListTile(
        leading: Icon(Icons.cloud_off_outlined),
        title: Text('Profile not loaded'),
        subtitle: Text('Pull down to retry when you are online.'),
      ),
    );
  }
}
