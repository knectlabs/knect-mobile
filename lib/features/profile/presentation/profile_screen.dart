import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routing/app_router.dart';

import '../../../core/async/async_value.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/detail_list.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/menu_tile.dart';

import '../../auth/application/auth_cubit.dart';
import '../../auth/domain/auth_models.dart';
import '../../employee/data/employee_repository.dart';
import '../../shell/signed_in_scope.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../../shared/widgets/profile_photo_avatar.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/navigation.dart';
import 'profile_photo_screen.dart';
import '../../documents/presentation/my_documents_screen.dart';

/// Account tab: who the user is, their employee info, and sign-out.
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
      body: SafeArea(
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
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: _ProfileUnavailable(),
                )
              else
                _AccountHeader(user: user, profile: profile),
              if (profile == null &&
                  user != null &&
                  profileState is AsyncError<EmployeeProfile?>)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: _ProfileUnavailable(),
                ),
              if (profile != null) ...[
                const SizedBox(height: 28),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: MenuGroup(title: 'My info', children: [
                      MenuTile(
                        icon: Icons.account_circle_outlined,
                        label: 'Personal Info',
                        onTap: () => open('Personal Info', [
                          (Icons.person_outline, 'Full name', profile.fullName),
                          (Icons.badge_outlined, 'Employee ID', profile.code),
                          (
                            Icons.mail_outline,
                            'Email',
                            profile.email ?? user?.email
                          ),
                          (Icons.phone_outlined, 'Phone', profile.phone),
                        ]),
                      ),
                      MenuTile(
                        icon: Icons.work_outline,
                        label: 'Employment Info',
                        onTap: () => open('Employment Info', [
                          (
                            Icons.work_outline,
                            'Position',
                            profile.position?.name
                          ),
                          (
                            Icons.groups_outlined,
                            'Department',
                            profile.department?.name
                          ),
                          (
                            Icons.place_outlined,
                            'Office',
                            profile.office?.name
                          ),
                          (
                            Icons.supervisor_account_outlined,
                            'Manager',
                            profile.manager?.name
                          ),
                          (
                            Icons.event_outlined,
                            'Join date',
                            Clock.date(profile.joinDate)
                          ),
                          (
                            Icons.verified_outlined,
                            'Status',
                            _status(profile.status)
                          ),
                        ]),
                      ),
                      MenuTile(
                        icon: Icons.emergency_outlined,
                        label: 'Emergency Contact Info',
                        onTap: () => open('Emergency Contact Info', [
                          (
                            Icons.person_outline,
                            'Name',
                            profile.emergencyContactName
                          ),
                          (
                            Icons.phone_outlined,
                            'Phone',
                            profile.emergencyContactPhone
                          ),
                        ]),
                      ),
                    ])),
              ],
              const SizedBox(height: 28),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: MenuGroup(title: 'Security', children: [
                    MenuTile(
                        icon: Icons.lock_outline,
                        label: 'Change password',
                        onTap: () => context
                            .push('${AppRoutes.changePassword}?optional=true')),
                    MenuTile(
                      icon: Icons.face_retouching_natural,
                      label: 'Profile photo',
                      onTap: () =>
                          pushPage(context, const ProfilePhotoScreen()),
                    ),
                    MenuTile(
                      icon: Icons.folder_open_outlined,
                      label: 'My documents',
                      onTap: () =>
                          pushPage(context, const MyDocumentsScreen()),
                    ),
                    MenuTile(
                      icon: Icons.devices_outlined,
                      label: 'Sign out of all devices',
                      showChevron: false,
                      onTap: _busy ? null : () => _signOut(everywhere: true),
                    ),
                  ])),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: MenuGroup(children: [
                  MenuTile(
                    key: const Key('profile.signOut'),
                    icon: Icons.logout,
                    label: 'Sign out',
                    destructive: true,
                    onTap: _busy ? null : () => _signOut(everywhere: false),
                  ),
                ]),
              ),
            ],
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
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final name = profile?.fullName ?? user?.email ?? '';
    final role = [profile?.position?.name, profile?.department?.name]
        .whereType<String>()
        .join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: BrandLight(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: 'Newsreader',
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        role.isEmpty ? (user?.role.label ?? '') : role,
                        style: muted,
                      ),
                      if (user != null)
                        Text(user!.organization.name, style: muted),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ProfilePhotoAvatar(
                  name: name,
                  photoUrl: profile?.profilePhotoUrl,
                  radius: 30,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Row = (IconData icon, String label, String? value);

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: KnectSpacing.page,
        children: [
          DetailGroup(children: [
            for (final (icon, label, value) in rows)
              DetailRow(icon: icon, label: label, value: value),
          ]),
        ],
      ),
    );
  }
}

class _ProfileUnavailable extends StatelessWidget {
  const _ProfileUnavailable();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_off_outlined),
        title: const Text('Profile not loaded'),
        subtitle: const Text('Pull down to retry when you are online.'),
      ),
    );
  }
}
