import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/payslip_repository.dart';
import 'payslip_format.dart';

/// Payslip breakdown detail (Screen 22), preserving all earnings, deductions
/// (BPJS Kesehatan, BPJS JHT, BPJS JP, PPh 21, etc.), and company benefits.
class PayslipDetailScreen extends StatefulWidget {
  const PayslipDetailScreen({
    required this.periodId,
    required this.periodName,
    super.key,
  });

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
        body: KnectPageBackground(
          child: SafeArea(
            child: Column(
              children: [
                const KnectTopBar(title: 'Payslip'),
                Expanded(
                  child: FutureBuilder<Payslip>(
                    future: _payslip,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return ErrorView(
                          message: failureMessage(apiFailureOf(snapshot.error!)),
                          onRetry: _retry,
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(19),
                          child: SkeletonList(count: 3),
                        );
                      }
                      return PayslipContent(
                        payslip: snapshot.data!,
                        periodName: widget.periodName,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class PayslipContent extends StatelessWidget {
  const PayslipContent({
    required this.payslip,
    required this.periodName,
    super.key,
  });

  final Payslip payslip;
  final String periodName;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(19, 4, 19, 30),
      children: [
        KnectPayslipHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                periodName,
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
                formatIdr(payslip.netSalary),
                style: const TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.15,
                  color: Colors.white,
                  fontFeatures: [ui.FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  payslip.employeeName,
                  if (payslip.employeeCode != null) payslip.employeeCode!,
                ].join(' · '),
                style: const TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 12,
                  color: Color(0xFFEEECFF),
                ),
              ),
            ],
          ),
        ),
        _LineSection(
          title: 'Earnings',
          lines: payslip.earnings,
          totalLabel: 'Total earnings',
          total: payslip.grossSalary,
        ),
        _LineSection(
          title: 'Deductions',
          lines: payslip.deductions,
          totalLabel: 'Total deductions',
          total: payslip.totalDeduction,
        ),
        if (payslip.benefits.isNotEmpty)
          _LineSection(title: 'Benefit', lines: payslip.benefits),
      ],
    );
  }
}

class _LineSection extends StatelessWidget {
  const _LineSection({
    required this.title,
    required this.lines,
    this.totalLabel,
    this.total,
  });

  final String title;
  final List<PayslipLine> lines;
  final String? totalLabel;
  final String? total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnectSectionHeader(title: title),
        KnectCard(
          child: Column(
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const Divider(indent: 16, endIndent: 16),
                _MoneyRow(label: lines[i].name, amount: lines[i].amount),
              ],
              if (total != null) ...[
                const Divider(indent: 16, endIndent: 16),
                _MoneyRow(
                  label: totalLabel!,
                  amount: total!,
                  emphasize: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final String amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
      color: theme.colorScheme.onSurface,
    );
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final value = Text(
            formatIdr(amount),
            textAlign: TextAlign.end,
            style: valueStyle,
          );
          if (constraints.maxWidth < 260 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: 4),
                value,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: labelStyle)),
              const SizedBox(width: 12),
              Flexible(
                child: Align(alignment: Alignment.topRight, child: value),
              ),
            ],
          );
        },
      ),
    );
  }
}
