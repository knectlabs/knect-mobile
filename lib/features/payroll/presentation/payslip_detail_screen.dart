import '../../../core/theme/knect_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/payslip_repository.dart';
import 'payslip_format.dart';

class PayslipDetailScreen extends StatefulWidget {
  const PayslipDetailScreen(
      {required this.periodId, required this.periodName, super.key});
  final String periodId;
  final String periodName;
  @override
  State<PayslipDetailScreen> createState() => _PayslipDetailScreenState();
}

class _PayslipDetailScreenState extends State<PayslipDetailScreen> {
  late Future<Payslip> _payslip;
  @override
  void initState() {
    super.initState();
    _payslip = context.read<PayslipRepository>().detail(widget.periodId);
  }

  void _retry() => setState(() {
        _payslip = context.read<PayslipRepository>().detail(widget.periodId);
      });
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Payslip')),
        body: FutureBuilder<Payslip>(
            future: _payslip,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ErrorView(
                    message: failureMessage(apiFailureOf(snapshot.error!)),
                    onRetry: _retry);
              }
              if (!snapshot.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(16), child: SkeletonList(count: 3));
              }
              return PayslipContent(
                  payslip: snapshot.data!, periodName: widget.periodName);
            }),
      );
}

class PayslipContent extends StatelessWidget {
  const PayslipContent(
      {required this.payslip, required this.periodName, super.key});
  final Payslip payslip;
  final String periodName;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListView(
      padding: KnectSpacing.page,
      children: [
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: BrandLight(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    periodName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Take home pay',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatIdr(payslip.netSalary),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    [
                      payslip.employeeName,
                      if (payslip.employeeCode != null) payslip.employeeCode!
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _LineSection(
            title: 'Earnings',
            lines: payslip.earnings,
            totalLabel: 'Total earnings',
            total: payslip.grossSalary),
        const SizedBox(height: 16),
        _LineSection(
            title: 'Deductions',
            lines: payslip.deductions,
            totalLabel: 'Total deductions',
            total: payslip.totalDeduction),
        if (payslip.benefits.isNotEmpty) ...[
          const SizedBox(height: 16),
          _LineSection(title: 'Benefit', lines: payslip.benefits),
        ],
      ],
    );
  }
}

class _LineSection extends StatelessWidget {
  const _LineSection(
      {required this.title, required this.lines, this.totalLabel, this.total});
  final String title;
  final List<PayslipLine> lines;
  final String? totalLabel;
  final String? total;
  @override
  Widget build(BuildContext context) => Card(
          child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          for (final line in lines)
            _MoneyRow(label: line.name, amount: line.amount),
          if (total != null) ...[
            const Divider(height: 24),
            _MoneyRow(label: totalLabel!, amount: total!, emphasize: true),
          ],
        ]),
      ));
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow(
      {required this.label, required this.amount, this.emphasize = false});
  final String label;
  final String amount;
  final bool emphasize;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium
        ?.copyWith(fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: LayoutBuilder(builder: (context, constraints) {
          final value = Text(formatIdr(amount),
              textAlign: TextAlign.end,
              style: style?.copyWith(fontWeight: FontWeight.w600));
          if (constraints.maxWidth < 320 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.2) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(label, style: style),
                  const SizedBox(height: 4),
                  value
                ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 12),
            Flexible(child: Align(alignment: Alignment.topRight, child: value))
          ]);
        }));
  }
}
