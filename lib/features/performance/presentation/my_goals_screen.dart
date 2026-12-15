import '../../../core/theme/knect_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_date_picker.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../application/goals_cubit.dart';
import '../data/performance_repository.dart';
import 'performance_format.dart';

/// The employee's own performance goals (Phase 3). Lists goals with progress,
/// supports creating a goal and updating its progress/status. Handles
/// loading/empty/error/refresh.
class MyGoalsScreen extends StatelessWidget {
  const MyGoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => GoalsCubit(context.read<PerformanceRepository>()),
      child: const _MyGoalsView(),
    );
  }
}

class _MyGoalsView extends StatelessWidget {
  const _MyGoalsView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GoalsCubit>().state;
    final load = context.read<GoalsCubit>().load;
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'My goals'),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      AsyncView<List<PerformanceGoal>>(
                        value: state,
                        onRetry: load,
                        loading: const SizedBox(
                          height: 320,
                          child: SkeletonList(count: 3),
                        ),
                        builder: (goals) {
                          if (goals.isEmpty) {
                            return const KnectCard(
                              child: EmptyView(
                                icon: Icons.flag_outlined,
                                title: 'No goals yet',
                                message:
                                    'Create a goal to track your progress for this period.',
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final goal in goals)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _GoalCard(goal: goal),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              StickyBottomAction(
                child: FilledButton.icon(
                  key: const Key('goals.create'),
                  onPressed: () => _openGoalForm(context),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('New goal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final PerformanceGoal goal;

  double _ratio() {
    final cur = double.tryParse(goal.currentValue ?? '');
    final tgt = double.tryParse(goal.targetValue ?? '');
    if (cur == null || tgt == null || tgt <= 0) {
      return goal.status == 'COMPLETED' ? 1.0 : 0.0;
    }
    return (cur / tgt).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final ratio = _ratio();
    return KnectCard(
      onTap: () => _openGoalForm(context, goal: goal),
      padding: const EdgeInsets.all(17),
      child: KeyedSubtree(
        key: Key('goal.item.${goal.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusChip(
                  goalStatusLabel(goal.status),
                  tone: goalStatusTone(goal.status),
                ),
                const Spacer(),
                Text(
                  '${Clock.shortDate(goal.startDate)} – ${Clock.shortDate(goal.endDate)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(goal.title, style: theme.textTheme.titleMedium),
            if (goal.description != null && goal.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                goal.description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 13),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: light
                    ? KnectColors.barTrack
                    : colors.surfaceContainerHigh,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              goalProgress(
                currentValue: goal.currentValue,
                targetValue: goal.targetValue,
              ),
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openGoalForm(BuildContext context, {PerformanceGoal? goal}) {
  final cubit = context.read<GoalsCubit>();
  final repository = context.read<PerformanceRepository>();
  final timezone = context.read<AuthCubit>().state.user?.organization.timezone;
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      builder: (_) => RepositoryProvider.value(
        value: repository,
        child: BlocProvider.value(
          value: cubit,
          child: _GoalFormScreen(goal: goal, timezone: timezone),
        ),
      ),
    ),
  );
}

/// Create a goal or update an existing goal's progress/status.
class _GoalFormScreen extends StatefulWidget {
  const _GoalFormScreen({required this.goal, required this.timezone});

  final PerformanceGoal? goal;
  final String? timezone;

  @override
  State<_GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<_GoalFormScreen> {
  late final TextEditingController _title =
      TextEditingController(text: widget.goal?.title ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.goal?.description ?? '');
  late final TextEditingController _target =
      TextEditingController(text: widget.goal?.targetValue ?? '');
  late final TextEditingController _current =
      TextEditingController(text: widget.goal?.currentValue ?? '');
  late String _status = widget.goal?.status ?? 'ACTIVE';
  DateTime? _start;
  DateTime? _end;

  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.goal != null;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    _current.dispose();
    super.dispose();
  }

  String? _validate() {
    if (!_isEdit) {
      if (_title.text.trim().isEmpty) return 'Add a goal title.';
      if (_start == null || _end == null) {
        return 'Choose the start and end dates.';
      }
    }
    return null;
  }

  Future<void> _send() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final repository = context.read<PerformanceRepository>();
    final goals = context.read<GoalsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isEdit) {
        await repository.updateGoal(
          widget.goal!.id,
          currentValue: _current.text.trim(),
          status: _status,
        );
      } else {
        await repository.createGoal(
          title: _title.text.trim(),
          description: _description.text.trim(),
          targetValue: _target.text.trim(),
          currentValue: _current.text.trim(),
          startDate: Clock.iso(_start!),
          endDate: Clock.iso(_end!),
        );
      }
      goals.load();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Goal updated.' : 'Goal created.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failureMessage(apiFailureOf(error));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = Clock.today(widget.timezone);
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              KnectTopBar(title: _isEdit ? 'Update goal' : 'New goal'),
              Expanded(
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      Text('Title', style: theme.textTheme.labelMedium),
                      const SizedBox(height: 7),
                      TextField(
                        key: const Key('goal.title'),
                        controller: _title,
                        enabled: !_isEdit,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(counterText: ''),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Description (optional)',
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        key: const Key('goal.description'),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        controller: _description,
                        enabled: !_isEdit,
                        minLines: 2,
                        maxLines: 5,
                        maxLength: 2000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(counterText: ''),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Current value',
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 7),
                                TextField(
                                  key: const Key('goal.current'),
                                  controller: _current,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Target value',
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 7),
                                TextField(
                                  key: const Key('goal.target'),
                                  controller: _target,
                                  enabled: !_isEdit,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isEdit) ...[
                        Text('Status', style: theme.textTheme.labelMedium),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String>(
                          key: const Key('goal.status'),
                          initialValue: _status,
                          decoration: const InputDecoration(
                            prefixIcon: Padding(
                              padding: EdgeInsets.all(12),
                              child: KnectDuoIcon(
                                KnectDuoIconName.flag,
                                size: 24,
                              ),
                            ),
                            prefixIconConstraints:
                                BoxConstraints(minWidth: 48, minHeight: 48),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'DRAFT',
                              child: Text('Draft'),
                            ),
                            DropdownMenuItem(
                              value: 'ACTIVE',
                              child: Text('Active'),
                            ),
                            DropdownMenuItem(
                              value: 'COMPLETED',
                              child: Text('Completed'),
                            ),
                            DropdownMenuItem(
                              value: 'CANCELLED',
                              child: Text('Cancelled'),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _status = value ?? _status),
                        ),
                      ] else ...[
                        _DateField(
                          label: 'Start date',
                          value: _start,
                          onTap: () async {
                            final picked = await showKnectDatePicker(
                              context,
                              initial: _start ?? today,
                              first: today.subtract(const Duration(days: 365)),
                              last: today.add(const Duration(days: 365)),
                            );
                            if (picked != null) {
                              setState(() {
                                _start = picked;
                                if (_end == null || _end!.isBefore(picked)) {
                                  _end = picked;
                                }
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        _DateField(
                          label: 'End date',
                          value: _end,
                          onTap: () async {
                            final first = _start ?? today;
                            final picked = await showKnectDatePicker(
                              context,
                              initial: _end ?? first,
                              first: first,
                              last: today.add(const Duration(days: 730)),
                            );
                            if (picked != null) setState(() => _end = picked);
                          },
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(color: colors.onErrorContainer),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              StickyBottomAction(
                child: FilledButton(
                  key: const Key('goal.submit'),
                  onPressed: _busy ? null : _send,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Save changes' : 'Create goal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.event_outlined),
        ),
        isEmpty: value == null,
        child: value == null ? null : Text(Clock.date(value!)),
      ),
    );
  }
}
