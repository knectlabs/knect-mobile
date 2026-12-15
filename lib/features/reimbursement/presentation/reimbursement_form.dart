import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/device_identity.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
import '../../../shared/widgets/knect_date_picker.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../auth/application/auth_cubit.dart';
import '../application/reimbursements_cubit.dart';
import '../data/reimbursement_repository.dart';
import 'reimbursements_screen.dart';

/// The reimbursement category enum values, mirroring the API
/// `ReimbursementCategory`.
const _categories = <String>[
  'TRAVEL',
  'MEALS',
  'ACCOMMODATION',
  'TRANSPORT',
  'MEDICAL',
  'OFFICE_SUPPLIES',
  'TRAINING',
  'COMMUNICATION',
  'OTHER',
];

/// Submission form for a new reimbursement claim. The receipt attachment is
/// optional; if upload fails the employee can still submit without it.
class ReimbursementFormScreen extends StatefulWidget {
  const ReimbursementFormScreen({super.key});

  @override
  State<ReimbursementFormScreen> createState() =>
      _ReimbursementFormScreenState();
}

class _ReimbursementFormScreenState extends State<ReimbursementFormScreen> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  String? _category;
  DateTime? _date;
  String? _receiptUrl;
  bool _uploading = false;
  bool _busy = false;
  String? _error;
  String? _submissionId;
  String? _submissionPayload;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _timezone(BuildContext context) =>
      context.read<AuthCubit>().state.user?.organization.timezone;

  num? get _parsedAmount {
    final value = num.tryParse(_amount.text.trim());
    if (value == null || value <= 0) return null;
    return value;
  }

  Future<void> _pickReceipt() async {
    final repository = context.read<ReimbursementRepository>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _uploading = true);
    try {
      final url = await repository.uploadReceipt(picked.path);
      if (!mounted) return;
      setState(() {
        _receiptUrl = url;
        _uploading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = failureMessage(apiFailureOf(error));
      });
    }
  }

  String? _validate() {
    if (_category == null) return 'Choose a category.';
    if (_parsedAmount == null) return 'Enter a valid amount.';
    if (_date == null) return 'Choose the expense date.';
    if (_description.text.trim().isEmpty) return 'Add a description.';
    return null;
  }

  Future<void> _submit() async {
    if (_busy || _uploading) return;
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final repository = context.read<ReimbursementRepository>();
    final cubit = context.read<ReimbursementsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final payload = jsonEncode([
      _category,
      _parsedAmount,
      Clock.iso(_date!),
      _description.text.trim(),
      _receiptUrl,
    ]);
    if (_submissionPayload != payload) {
      _submissionId = uuidV4(Random.secure());
      _submissionPayload = payload;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.submit(
        clientRequestId: _submissionId,
        category: _category!,
        amount: _parsedAmount!,
        expenseDate: Clock.iso(_date!),
        description: _description.text.trim(),
        receiptUrl: _receiptUrl,
      );
      await cubit.load();
      navigator.pop(true);
      messenger.showSnackBar(const SnackBar(
        content: Text('Reimbursement claim submitted for approval.'),
        behavior: SnackBarBehavior.floating,
      ));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(apiFailureOf(error));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final today = Clock.today(_timezone(context));
    _date ??= today;
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'New claim'),
              Expanded(
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                    children: [
                      Text(
                        'Category',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      DropdownButtonFormField<String>(
                        key: const Key('reimbursement.category'),
                        initialValue: _category,
                        decoration: const InputDecoration(
                          hintText: 'Select category',
                          prefixIcon: Padding(
                            padding: EdgeInsets.all(12),
                            child: KnectDuoIcon(KnectDuoIconName.car, size: 24),
                          ),
                          prefixIconConstraints:
                              BoxConstraints(minWidth: 48, minHeight: 48),
                        ),
                        items: [
                          for (final category in _categories)
                            DropdownMenuItem(
                              value: category,
                              child:
                                  Text(reimbursementCategoryLabel(category)),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _category = value),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Amount (Rp)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        key: const Key('reimbursement.amount'),
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          hintText: '0',
                          prefixText: 'Rp ',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Expense date',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      InkWell(
                        onTap: () async {
                          final picked = await showKnectDatePicker(
                            context,
                            initial: _date!,
                            first: today.subtract(const Duration(days: 365)),
                            last: today,
                          );
                          if (picked != null) {
                            setState(() => _date = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: light
                                  ? const Color(0xFFDEE1EF)
                                  : colors.outline,
                            ),
                          ),
                          child: Row(
                            children: [
                              const KnectDuoIcon(
                                KnectDuoIconName.calendarDays,
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  Clock.date(_date!),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Description',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        key: const Key('reimbursement.description'),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        controller: _description,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 1000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Describe the expense',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Attachments · optional',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 7),
                      OutlinedButton.icon(
                        key: const Key('reimbursement.receipt'),
                        onPressed: _uploading ? null : _pickReceipt,
                        icon: _uploading
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _receiptUrl == null
                                    ? Icons.attach_file_rounded
                                    : Icons.check_circle_outline,
                                size: 19,
                              ),
                        label: Text(
                          _uploading
                              ? 'Uploading…'
                              : _receiptUrl == null
                                  ? 'Attach receipt (optional)'
                                  : 'Receipt attached',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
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
                  key: const Key('reimbursement.submit'),
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit claim'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
