import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/async/async_value.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/large_title.dart';
import '../../../shared/widgets/profile_photo_avatar.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/directory_repository.dart';

/// People / Employees directory (Screen 34).
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DirectoryCubit>();
    final people = cubit.state.valueOrPrevious;
    final query = _search.text.trim().toLowerCase();

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LargeTitle(
                'Employees',
                trailingText: people == null ? null : '${people.length}',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 2, 19, 10),
                child: TextField(
                  key: const Key('employees.search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: people == null
                        ? 'Search employees'
                        : 'Search ${people.length} employees',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _search.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: cubit.load,
                  child: AsyncView(
                    value: cubit.state,
                    onRetry: cubit.load,
                    builder: (people) {
                      final matches = query.isEmpty
                          ? people
                          : people
                              .where(
                                (p) =>
                                    p.fullName.toLowerCase().contains(query) ||
                                    (p.position ?? '')
                                        .toLowerCase()
                                        .contains(query) ||
                                    (p.department ?? '')
                                        .toLowerCase()
                                        .contains(query),
                              )
                              .toList();
                      return _DirectoryList(
                        people: matches,
                        showAway: query.isEmpty,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectoryList extends StatelessWidget {
  const _DirectoryList({required this.people, required this.showAway});

  final List<Colleague> people;
  final bool showAway;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final away = people.where((p) => p.onLeaveToday).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(19, 0, 19, 28),
      children: [
        if (showAway) ...[
          const KnectSectionHeader(title: 'On leave today'),
          if (away.isEmpty)
            Text(
              'Everyone is working today.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < away.length; i++) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        away[i].profilePhotoUrl != null &&
                                away[i].profilePhotoUrl!.isNotEmpty
                            ? ProfilePhotoAvatar(
                                name: away[i].fullName,
                                photoUrl: away[i].profilePhotoUrl,
                                radius: 20,
                              )
                            : InitialsAvatar(
                                name: away[i].fullName,
                                radius: 20,
                                tint: KnectTint.byIndex(i),
                              ),
                        const SizedBox(width: 8),
                        Text(
                          away[i].firstName,
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
        const KnectSectionHeader(title: 'Directory'),
        if (people.isEmpty)
          const KnectCard(
            child: EmptyView(
              icon: Icons.person_search_outlined,
              title: 'No one found',
              message: 'Try another name or position.',
            ),
          )
        else
          KnectCard(
            child: Column(
              children: [
                for (var i = 0; i < people.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  _PersonTile(person: people[i], index: i),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.index});

  final Colleague person;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final phone = person.phone;

    Future<void> open(Uri uri) async {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication)
          .catchError((_) => false);
      if (!opened && context.mounted) {
        showMessage(context, 'No app on this phone can open that.');
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          person.profilePhotoUrl != null && person.profilePhotoUrl!.isNotEmpty
              ? ProfilePhotoAvatar(
                  name: person.fullName,
                  photoUrl: person.profilePhotoUrl,
                  radius: 20,
                )
              : InitialsAvatar(
                  name: person.fullName,
                  radius: 20,
                  tint: KnectTint.byIndex(index),
                ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.fullName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  person.onLeaveToday
                      ? '${person.subtitle} · On leave'
                      : person.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Call',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: phone == null
                ? null
                : () => open(Uri(scheme: 'tel', path: phone)),
            icon: Icon(Icons.call_outlined, size: 18, color: muted),
          ),
          IconButton(
            tooltip: 'Email',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: () => open(Uri(scheme: 'mailto', path: person.email)),
            icon: Icon(Icons.mail_outline, size: 18, color: muted),
          ),
          IconButton(
            tooltip: 'WhatsApp',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: phone == null
                ? null
                : () => open(Uri.https('wa.me', '/${whatsappNumber(phone)}')),
            icon: Icon(Icons.chat_bubble_outline, size: 18, color: muted),
          ),
        ],
      ),
    );
  }
}

/// Digits for wa.me in international form; Indonesian "08…" becomes "628…".
String whatsappNumber(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return digits.startsWith('0') ? '62${digits.substring(1)}' : digits;
}
