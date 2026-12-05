import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/initials_avatar.dart';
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
      appBar: AppBar(title: const Text('Announcements')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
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
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        key: const Key('announcements.clearSearch'),
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                        children: [
                          EmptyView(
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
                        ],
                      );
                    }
                    return ListView(
                      children: const [
                        EmptyView(
                          icon: Icons.campaign_outlined,
                          title: 'No announcements',
                          message: 'Company announcements will appear here.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount:
                        announcements.length + (cubit.hasMore ? 1 : 0),
                    separatorBuilder: (_, index) =>
                        index < announcements.length - 1
                            ? const Divider(height: 1, indent: 72)
                            : const SizedBox.shrink(),
                    itemBuilder: (context, index) {
                      if (index == announcements.length) {
                        return Padding(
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
                        );
                      }
                      return AnnouncementTile(
                        announcement: announcements[index],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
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
  const AnnouncementTile({required this.announcement, super.key});

  final Announcement announcement;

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
        author != null && author.isNotEmpty ? '$author · $date' : date;
    return InkWell(
      onTap: () => pushPage(
        context,
        AnnouncementDetailScreen(announcement: announcement),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InitialsAvatar(name: author ?? 'Announcement', radius: 18),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(
                        announcementCategoryLabel(announcement.category),
                      ),
                      if (announcement.attachments.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.attach_file,
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${announcement.attachments.length}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (announcement.bodyText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      announcement.bodyText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
