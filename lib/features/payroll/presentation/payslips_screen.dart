import '../../../core/theme/knect_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/time/format.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/payslips_cubit.dart';
import '../data/payslip_repository.dart';
import 'payslip_detail_screen.dart';
import 'payslip_format.dart';

/// Read-only list of the employee's own payslips for finalized payroll periods
/// (PRD §5.13). Tapping a row opens the payslip detail.
class PayslipsScreen extends StatelessWidget {
  const PayslipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PayslipsCubit(context.read<PayslipRepository>()),
      child: const _PayslipsView(),
    );
  }
}

class _PayslipsView extends StatefulWidget {
  const _PayslipsView();

  @override
  State<_PayslipsView> createState() => _PayslipsViewState();
}

class _PayslipsViewState extends State<_PayslipsView> {
  final ValueNotifier<int> _thrReloadSignal = ValueNotifier<int>(0);

  @override
  void dispose() {
    _thrReloadSignal.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    _thrReloadSignal.value += 1;
    await context.read<PayslipsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PayslipsCubit>().state;
    final load = context.read<PayslipsCubit>().load;
    return Scaffold(
      appBar: AppBar(title: const Text('Payslip')),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          padding: KnectSpacing.page,
          children: [
            AsyncView<List<PayslipSummary>>(
              value: state,
              onRetry: load,
              loading:
                  const SizedBox(height: 320, child: SkeletonList(count: 3)),
              builder: (payslips) {
                if (payslips.isEmpty) {
                  return const EmptyView(
                    icon: Icons.receipt_long,
                    title: 'No payslips yet',
                    message:
                        'Payslips appear once HR finalizes a payroll period.',
                  );
                }
                return _PayslipList(payslips: payslips);
              },
            ),
            const SizedBox(height: 16),
            _ThrSlipsSection(
              repository: context.read<PayslipRepository>(),
              reloadSignal: _thrReloadSignal,
            ),
          ],
        ),
      ),
    );
  }
}

class _PayslipList extends StatelessWidget {
  const _PayslipList({required this.payslips});

  final List<PayslipSummary> payslips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, payslip) in payslips.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: 16),
            ListTile(
              key: Key('payslip.item.${payslip.periodId}'),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(
                payslip.periodName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Clock.shortDate(payslip.startDate)} – '
                      '${Clock.date(payslip.endDate)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Take home pay ${formatIdr(payslip.netSalary)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              isThreeLine: true,
              onTap: () => pushPage(
                context,
                PayslipDetailScreen(
                  periodId: payslip.periodId,
                  periodName: payslip.periodName,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThrSlipsSection extends StatefulWidget {
  const _ThrSlipsSection({
    required this.repository,
    required this.reloadSignal,
  });

  final PayslipRepository repository;
  final ValueNotifier<int> reloadSignal;

  @override
  State<_ThrSlipsSection> createState() => _ThrSlipsSectionState();
}

class _ThrSlipsSectionState extends State<_ThrSlipsSection> {
  late Future<List<ThrSlip>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.myThrSlips();
    widget.reloadSignal.addListener(_reload);
  }

  @override
  void dispose() {
    widget.reloadSignal.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.repository.myThrSlips();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<ThrSlip>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        if (snapshot.hasError) {
          return Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not load THR slips.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        final slips = snapshot.data;
        if (slips == null || slips.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('THR', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, thr) in slips.indexed) ...[
                    if (index > 0) const Divider(height: 1, indent: 16),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      title: Text(
                        thr.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${thr.holidayDate} · ${thr.prorationNumerator}/${thr.prorationDenominator} · '
                        'Gross ${formatIdr(thr.grossThr)} · Tax ${formatIdr(thr.taxAmount)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Text(
                        formatIdr(thr.netThr),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
