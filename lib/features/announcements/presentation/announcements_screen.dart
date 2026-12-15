import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../application/announcements_cubit.dart';
import '../data/announcements_repository.dart';
import 'announcement_detail_screen.dart';

/// Full list of published company announcements with search, category filtering,
/// previews, attachment badges, and pull-to-refresh.
class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AnnouncementsCubit(context.read<AnnouncementsRepository>()),
      child: const _AnnouncementsView(),
    );
  }
}

class _AnnouncementsView extends StatefulWidget {
  const _AnnouncementsView();

  @override
  State<_AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends State<_AnnouncementsView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<AnnouncementsCubit>();
    final state = cubit.state;
    final filteringLoading =
        state is AsyncLoading<List<Announcement>> && state.previous != null;

    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'Announcements'),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 10),
                child: TextField(
                  key: const Key('announcements.search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {});
                    cubit.setSearch(value);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search announcements',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            key: const Key('announcements.clearSearch'),
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              cubit.clearSearch();
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 10),
                child: Row(
                  children: [
                    _CategoryChip(
                      chipKey: const Key('announcements.category.ALL'),
                      label: 'All',
                      selected: cubit.category == null,
                      onSelected: () => cubit.setCategory(null),
                    ),
                    for (final category in announcementCategories) ...[
                      const SizedBox(width: 8),
                      _CategoryChip(
                        chipKey: Key('announcements.category.$category'),
                        label: announcementCategoryLabel(category),
                        selected: cubit.category == category,
                        onSelected: () => cubit.setCategory(category),
                      ),
                    ],
                  ],
                ),
              ),
              if (filteringLoading)
                const LinearProgressIndicator(minHeight: 2)
              else
                const SizedBox(height: 2),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: cubit.load,
                  child: AsyncView<List<Announcement>>(
                    value: state,
                    onRetry: cubit.load,
                    loading: const SizedBox(
                      height: 320,
                      child: SkeletonList(count: 4),
                    ),
                    builder: (announcements) {
                      if (announcements.isEmpty) {
                        if (cubit.hasActiveFilters) {
                          return ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 19),
                            children: [
                              KnectCard(
                                child: EmptyView(
                                  icon: Icons.search_off_outlined,
                                  title: 'No matching announcements',
                                  message:
                                      'Try a different search term or category.',
                                  action: OutlinedButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                      cubit.clearFilters();
                                    },
                                    child: const Text('Clear filters'),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 19),
                          children: const [
                            KnectCard(
                              child: EmptyView(
                                icon: Icons.campaign_outlined,
                                title: 'No announcements',
                                message:
                                    'Company announcements will appear here.',
                              ),
                            ),
                          ],
                        );
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(19, 2, 19, 28),
                        children: [
                          KnectCard(
                            child: Column(
                              children: [
                                for (var i = 0; i < announcements.length; i++) ...[
                                  if (i > 0)
                                    const Divider(indent: 16, endIndent: 16),
                                  AnnouncementTile(
                                    announcement: announcements[i],
                                    index: i,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (cubit.hasMore)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: TextButton(
                                  onPressed: () async {
                                    final ok = await cubit.loadMore();
                                    if (!ok && context.mounted) {
                                      showMessage(
                                        context,
                                        'Could not load more announcements. Try again later.',
                                      );
                                    }
                                  },
                                  child: const Text('Load more'),
                                ),
                              ),
                            ),
                        ],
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      key: chipKey,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

/// An announcement row: author avatar, category chip, attachment count, title,
/// plain-text preview, and author + date.
class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({
    required this.announcement,
    this.index = 0,
    super.key,
  });

  final Announcement announcement;
  final int index;

  static const _icons = [
    KnectDuoIconName.megaphone,
    KnectDuoIconName.calendarDays,
    KnectDuoIconName.receiptText,
    KnectDuoIconName.target,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tz = context.select(
      (AuthCubit auth) => auth.state.user?.organization.timezone,
    );
    final author = announcement.authorName;
    final date = Clock.shortDate(Clock.toZone(announcement.displayDate, tz));
    final subtitle =
        author != null && author.isNotEmpty ? '$author  ·  $date' : date;
    return InkWell(
      onTap: () => pushPage(
        context,
        AnnouncementDetailScreen(announcement: announcement),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            KnectDuoIcon(_icons[index % _icons.length], size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (announcement.bodyText.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      announcement.bodyText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (announcement.attachments.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.attach_file,
                          size: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${announcement.attachments.length}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
