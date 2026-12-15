import 'package:flutter/material.dart';

import '../../core/async/async_value.dart';
import '../../core/theme/knect_tokens.dart';

/// Renders an [AsyncValue]: skeleton while first loading, error with retry,
/// otherwise [builder] (also during refresh, using the previous value).
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    required this.onRetry,
    this.loading,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    final data = value.valueOrPrevious;
    if (data != null) return builder(data);
    return switch (value) {
      AsyncError(:final failure) => ErrorView(
          message: failureMessage(failure),
          onRetry: onRetry,
        ),
      _ => loading ?? const SkeletonList(),
    };
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined,
                size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(KnectSpacing.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: KnectSpacing.xl,
        vertical: KnectSpacing.xxl,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 28, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: KnectSpacing.md),
        Text(
          title,
          style: theme.textTheme.titleSmall,
          textAlign: TextAlign.center,
        ),
        if (message != null) ...[
          const SizedBox(height: KnectSpacing.sm),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: KnectSpacing.xxl),
          action!,
        ],
      ]),
    );
  }
}

/// Lightweight shimmer-free skeleton rows.
class SkeletonList extends StatelessWidget {
  const SkeletonList({this.count = 4, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(19),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(KnectRadius.card),
        ),
      ),
    );
  }
}

/// Coloured pill status label matching Knect.html `.chip` (30px radius, 11px bold).
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {this.tone = StatusTone.neutral, super.key});

  final String label;
  final StatusTone tone;

  factory StatusChip.approval(String status) => StatusChip(
        switch (status) {
          'PENDING' => 'Pending',
          'APPROVED' => 'Approved',
          'REJECTED' => 'Rejected',
          'CANCELLED' => 'Cancelled',
          _ => status,
        },
        tone: switch (status) {
          'APPROVED' => StatusTone.success,
          'REJECTED' => StatusTone.danger,
          'PENDING' => StatusTone.warning,
          _ => StatusTone.neutral,
        },
      );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground) = switch (tone) {
      StatusTone.success => (
          dark
              ? KnectColors.success.withValues(alpha: 0.25)
              : KnectColors.successSurface,
          dark ? const Color(0xFF7FD8AE) : KnectColors.success,
        ),
      StatusTone.warning => (
          dark
              ? KnectColors.warning.withValues(alpha: 0.25)
              : KnectColors.warningSurface,
          dark ? const Color(0xFFF2C66D) : KnectColors.warning,
        ),
      StatusTone.danger => (
          dark
              ? KnectColors.danger.withValues(alpha: 0.24)
              : KnectColors.dangerSurface,
          dark ? const Color(0xFFFF8AA1) : KnectColors.danger,
        ),
      StatusTone.neutral => (
          dark
              ? KnectColors.slateFg.withValues(alpha: 0.25)
              : KnectColors.slateBg,
          dark ? const Color(0xFFC5CEE0) : KnectColors.slateFg,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KnectRadius.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: KnectTypography.fontFamily,
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
    );
  }
}

enum StatusTone { neutral, success, warning, danger }

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}
