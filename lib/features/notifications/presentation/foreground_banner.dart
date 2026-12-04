import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

class ForegroundBannerItem {
  const ForegroundBannerItem({
    required this.dedupeKey,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final String dedupeKey;
  final String title;
  final String body;
  final VoidCallback onTap;
}

/// Manages a bounded, deduplicated top-of-screen overlay banner queue so
/// foreground push alerts never cover the bottom navigation bar.
class ForegroundNotificationOverlayController {
  ForegroundNotificationOverlayController({
    this.displayDuration = const Duration(seconds: 4),
    this.maxQueue = 3,
  }) : assert(maxQueue > 0);

  final Duration displayDuration;
  final int maxQueue;

  final Queue<ForegroundBannerItem> _queue = Queue<ForegroundBannerItem>();
  final Set<String> _recentKeys = <String>{};
  OverlayEntry? _activeEntry;
  Timer? _timer;

  void show(OverlayState overlay, ForegroundBannerItem item) {
    if (_recentKeys.contains(item.dedupeKey)) {
      return;
    }
    _recentKeys.add(item.dedupeKey);
    if (_recentKeys.length > 20) {
      _recentKeys.remove(_recentKeys.first);
    }

    if (_activeEntry == null) {
      _display(overlay, item);
      return;
    }
    if (_queue.length >= maxQueue) {
      _queue.removeFirst();
    }
    _queue.addLast(item);
  }

  void _display(OverlayState overlay, ForegroundBannerItem item) {
    _timer?.cancel();
    _activeEntry?.remove();

    final entry = OverlayEntry(
      builder: (context) => _TopNotificationBanner(
        item: item,
        onTap: () {
          dismissCurrent(overlay);
          item.onTap();
        },
        onDismiss: () => dismissCurrent(overlay),
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
    if (!MediaQuery.accessibleNavigationOf(overlay.context)) {
      _timer = Timer(displayDuration, () => dismissCurrent(overlay));
    }
  }

  void dismissCurrent([OverlayState? overlay]) {
    _timer?.cancel();
    _timer = null;
    _activeEntry?.remove();
    _activeEntry = null;

    if (overlay != null && overlay.mounted && _queue.isNotEmpty) {
      _display(overlay, _queue.removeFirst());
    }
  }

  void clearAll() {
    _timer?.cancel();
    _timer = null;
    _queue.clear();
    _recentKeys.clear();
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _TopNotificationBanner extends StatelessWidget {
  const _TopNotificationBanner({
    required this.item,
    required this.onTap,
    required this.onDismiss,
  });

  final ForegroundBannerItem item;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final surface = colors.surface;
    final border = colors.outlineVariant;
    final titleColor = colors.onSurface;
    final bodyColor = colors.onSurfaceVariant;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Dismissible(
            key: ValueKey('fg-banner-${item.dedupeKey}'),
            direction: DismissDirection.up,
            onDismissed: (_) => onDismiss(),
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          color: colors.primary,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: titleColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (item.body.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: bodyColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('foregroundBanner.close'),
                          tooltip: 'Dismiss notification',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: onDismiss,
                          icon: Icon(Icons.close, size: 18, color: bodyColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
