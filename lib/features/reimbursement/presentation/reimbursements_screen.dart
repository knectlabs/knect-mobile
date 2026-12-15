import 'package:flutter/material.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/knect_dialog.dart';
import '../../../shared/widgets/detail_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/navigation.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../../payroll/presentation/payslip_format.dart';
import '../application/reimbursements_cubit.dart';
import '../data/reimbursement_repository.dart';
import 'reimbursement_form.dart';

/// Human label for a reimbursement category enum value (e.g. `OFFICE_SUPPLIES`
/// → `Office supplies`).
String reimbursementCategoryLabel(String category) {
  final words = category.toLowerCase().split('_');
  if (words.isEmpty) return category;
  final first = words.first;
  final capitalized =
      first.isEmpty ? first : '${first[0].toUpperCase()}${first.substring(1)}';
  return [capitalized, ...words.skip(1)].join(' ');
}

/// Employee reimbursement claims: own history plus a submission form. Approval
/// is handled by the generic approval engine, so there is no decision UI here.
class ReimbursementsScreen extends StatelessWidget {
  const ReimbursementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ReimbursementsCubit(context.read<ReimbursementRepository>()),
      child: const _ReimbursementsView(),
    );
  }
}

class _ReimbursementsView extends StatelessWidget {
  const _ReimbursementsView();

  Future<void> _new(BuildContext context) async {
    final submitted = await pushPage<bool>(
      context,
      BlocProvider.value(
        value: context.read<ReimbursementsCubit>(),
        child: const ReimbursementFormScreen(),
      ),
    );
    if (submitted == true && context.mounted) {
      await context.read<ReimbursementsCubit>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReimbursementsCubit>().state;
    final load = context.read<ReimbursementsCubit>().load;
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'Reimbursements'),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      const KnectSectionHeader(title: 'Claim history'),
                      AsyncView<List<ReimbursementClaim>>(
                        value: state,
                        onRetry: load,
                        loading: const SizedBox(
                          height: 320,
                          child: SkeletonList(count: 3),
                        ),
                        builder: (claims) {
                          if (claims.isEmpty) {
                            return const KnectCard(
                              child: EmptyView(
                                icon: Icons.receipt_long_outlined,
                                title: 'No claims yet',
                                message:
                                    'Submit an expense claim and track its approval here.',
                              ),
                            );
                          }
                          return _ClaimList(claims: claims);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              StickyBottomAction(
                child: FilledButton.icon(
                  key: const Key('reimbursement.new'),
                  onPressed: () => _new(context),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('New claim'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

KnectDuoIconName _categoryDuoIcon(String category) => switch (category) {
      'TRANSPORT' || 'TRAVEL' => KnectDuoIconName.car,
      'MEALS' => KnectDuoIconName.utensils,
      'MEDICAL' => KnectDuoIconName.heartPulse,
      'OFFICE_SUPPLIES' => KnectDuoIconName.packageBox,
      'ACCOMMODATION' => KnectDuoIconName.building,
      _ => KnectDuoIconName.receiptText,
    };

class _ClaimList extends StatelessWidget {
  const _ClaimList({required this.claims});

  final List<ReimbursementClaim> claims;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return KnectCard(
      child: Column(
        children: [
          for (final (index, claim) in claims.indexed) ...[
            if (index > 0) const Divider(indent: 16, endIndent: 16),
            InkWell(
              key: Key('reimbursement.item.${claim.id}'),
              onTap: () => _showDetail(context, claim),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    KnectDuoIcon(_categoryDuoIcon(claim.category), size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reimbursementCategoryLabel(claim.category),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_amount(claim)} · ${Clock.shortDate(claim.expenseDate)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    StatusChip.approval(claim.status),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _amount(ReimbursementClaim claim) => claim.currency == 'IDR'
    ? formatIdr(claim.amount)
    : '${claim.currency} ${claim.amount}';

String? _tz(BuildContext context) =>
    context.read<AuthCubit>().state.user?.organization.timezone;

Future<void> _showDetail(BuildContext context, ReimbursementClaim claim) {
  return showKnectBottomSheet<void>(
    context,
    title: 'Claim details',
    child: _ClaimDetail(
      claim: claim,
      timezone: _tz(context),
      cubit: context.read<ReimbursementsCubit>(),
      repository: context.read<ReimbursementRepository>(),
    ),
  );
}

class _ClaimDetail extends StatefulWidget {
  const _ClaimDetail({
    required this.claim,
    required this.timezone,
    required this.cubit,
    required this.repository,
  });

  final ReimbursementClaim claim;
  final String? timezone;
  final ReimbursementsCubit cubit;
  final ReimbursementRepository repository;

  @override
  State<_ClaimDetail> createState() => _ClaimDetailState();
}

class _ClaimDetailState extends State<_ClaimDetail> {
  bool _busy = false;

  Future<void> _cancel() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.repository.cancel(widget.claim.id);
      await widget.cubit.load();
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Claim cancelled.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, failureMessage(apiFailureOf(error)));
    }
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showKnectDialog(
      context,
      icon: Icons.receipt_long_outlined,
      tone: KnectDialogTone.danger,
      title: 'Cancel this claim?',
      message:
          'It will be withdrawn from review. You can submit a new claim later.',
      primaryLabel: 'Cancel claim',
      secondaryLabel: 'Keep claim',
    );
    if (confirmed == true && mounted) await _cancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final claim = widget.claim;
    final note = claim.decisionNote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(KnectRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(reimbursementCategoryLabel(claim.category),
                      style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer)),
                ),
                StatusChip.approval(claim.status),
              ]),
              const SizedBox(height: 10),
              Text(_amount(claim),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DetailGroup(children: [
          DetailRow(
              icon: Icons.event_outlined,
              label: 'Expense date',
              value: Clock.date(claim.expenseDate)),
          DetailRow(
              icon: Icons.notes_outlined,
              label: 'Description',
              value: claim.description),
          DetailRow(
              icon: Icons.attach_file,
              label: 'Receipt',
              value: claim.receiptUrl != null ? 'Attached' : null,
              emptyText: 'No receipt'),
          if (note != null && note.isNotEmpty)
            DetailRow(
                icon: Icons.chat_bubble_outline,
                label: 'Decision note',
                value: note),
          DetailRow(
              icon: Icons.schedule_outlined,
              label: 'Submitted',
              value:
                  Clock.date(Clock.toZone(claim.submittedAt, widget.timezone))),
        ]),
        if (claim.isPending) ...[
          const SizedBox(height: 20),
          OutlinedButton(
            key: const Key('reimbursement.cancel'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(
                  color: theme.colorScheme.error.withValues(alpha: .4)),
            ),
            onPressed: _busy ? null : _confirmCancel,
            child: Text(_busy ? 'Cancelling…' : 'Cancel claim'),
          ),
        ],
      ],
    );
  }
}
