import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/payslips_cubit.dart';
import '../data/payslip_repository.dart';
import 'payslip_detail_screen.dart';
import 'payslip_format.dart';

/// Read-only list of the employee's own payslips (Screen 21) + THR slips.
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
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'Payslips'),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshAll,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      AsyncView<List<PayslipSummary>>(
                        value: state,
                        onRetry: load,
                        loading: const SizedBox(
                          height: 320,
                          child: SkeletonList(count: 3),
                        ),
                        builder: (payslips) {
                          if (payslips.isEmpty) {
                            return const KnectCard(
                              child: EmptyView(
                                icon: Icons.receipt_long,
                                title: 'No payslips yet',
                                message:
                                    'Payslips appear once HR finalizes a payroll period.',
                              ),
                            );
                          }
                          return _PayslipList(payslips: payslips);
                        },
                      ),
                      const SizedBox(height: 8),
                      _ThrSlipsSection(
                        repository: context.read<PayslipRepository>(),
                        reloadSignal: _thrReloadSignal,
                      ),
                    ],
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

class _PayslipList extends StatelessWidget {
  const _PayslipList({required this.payslips});

  final List<PayslipSummary> payslips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latest = payslips.first;
    final previous = payslips.skip(1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Featured latest payslip hero card matching Knect.html
        KeyedSubtree(
          key: Key('payslip.item.${latest.periodId}'),
          child: KnectPayslipHeroCard(
            onTap: () => pushPage(
              context,
              PayslipDetailScreen(
                periodId: latest.periodId,
                periodName: latest.periodName,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latest.periodName,
                  style: const TextStyle(
                    fontFamily: KnectTypography.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Take home pay',
                  style: TextStyle(
                    fontFamily: KnectTypography.fontFamily,
                    fontSize: 12,
                    color: Color(0xFFEEECFF),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatIdr(latest.netSalary),
                  style: const TextStyle(
                    fontFamily: KnectTypography.fontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.15,
                    color: Colors.white,
                    fontFeatures: [ui.FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Clock.shortDate(latest.startDate)} – ${Clock.date(latest.endDate)}',
                  style: const TextStyle(
                    fontFamily: KnectTypography.fontFamily,
                    fontSize: 12,
                    color: Color(0xFFEEECFF),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (previous.isNotEmpty) ...[
          const KnectSectionHeader(title: 'Previous months'),
          KnectCard(
            child: Column(
              children: [
                for (final (index, payslip) in previous.indexed) ...[
                  if (index > 0) const Divider(indent: 16, endIndent: 16),
                  InkWell(
                    key: Key('payslip.item.${payslip.periodId}'),
                    onTap: () => pushPage(
                      context,
                      PayslipDetailScreen(
                        periodId: payslip.periodId,
                        periodName: payslip.periodName,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  payslip.periodName,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${Clock.shortDate(payslip.startDate)} – ${Clock.date(payslip.endDate)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            formatIdr(payslip.netSalary),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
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
          return KnectCard(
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
          );
        }
        final slips = snapshot.data;
        if (slips == null || slips.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const KnectSectionHeader(title: 'Holiday allowance'),
            KnectCard(
              child: Column(
                children: [
                  for (final (index, thr) in slips.indexed) ...[
                    if (index > 0) const Divider(indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  thr.name,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${thr.holidayDate} · ${thr.prorationNumerator}/${thr.prorationDenominator} · '
                                  'Gross ${formatIdr(thr.grossThr)} · Tax ${formatIdr(thr.taxAmount)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            formatIdr(thr.netThr),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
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
