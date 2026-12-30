import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../transactions/presentation/transaction_view_model.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../data/debt_repository.dart';
import 'debt_view_model.dart';

class DebtForm extends ConsumerStatefulWidget {
  const DebtForm(this.kind, {this.prior, super.key});
  final Loan? prior;
  final String kind;
  @override
  ConsumerState<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<DebtForm> {
  late final party = TextEditingController(text: widget.prior?.party),
      amount = TextEditingController(text: widget.prior?.principal),
      note = TextEditingController(text: widget.prior?.note);
  late String kind = widget.kind;
  late DateTime origin =
      DateTime.tryParse(widget.prior?.date ?? '') ?? businessToday(ref);
  late DateTime? due = DateTime.tryParse(widget.prior?.due ?? '');
  late bool existing = widget.prior?.origin == 'existing';
  bool busy = false;
  late String? wallet = widget.prior?.wallet;
  String? walletName, error;
  @override
  void dispose() {
    party.dispose();
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final s = AppLocalizations.of(context)!;
    if (busy) return;
    if (party.text.trim().isEmpty ||
        !RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(amount.text) ||
        (!existing && wallet == null)) {
      setState(() => error = s.debtInvalid);
      return;
    }
    final body = <String, Object?>{
      'kind': kind,
      'party': party.text.trim(),
      'principal': amount.text,
      'origin_kind': existing ? 'existing' : 'new',
      'origin_date': dayKey(origin),
      if (!existing) 'wallet_id': wallet,
      'due_date': due == null ? null : dayKey(due!),
      'note': note.text.trim().isEmpty ? null : note.text.trim(),
    };
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = await ref.read(debtRepositoryProvider.future);
      if (!mounted) return;
      final result = await confirmLoanRisk(
        context,
        (proof) => widget.prior == null
            ? repo.create(body, proof)
            : repo.change(widget.prior!, body, proof),
      );
      if (!mounted || result == null) return;
      refreshLoan(ref);
      Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() => error = loanFailure(s, e, s.debtInvalid));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    ref.watch(debtRepositoryProvider);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.prior == null ? s.debtAdd : s.catalogEdit),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final k in ['payable', 'receivable'])
                      ChoiceChip(
                        avatar: Icon(
                          CakarIcons.resolve(
                            k == 'payable'
                                ? 'arrow-down-left'
                                : 'arrow-up-right',
                          ),
                        ),
                        label: Text(
                          k == 'payable' ? s.debtPayable : s.debtReceivable,
                        ),
                        selected: kind == k,
                        onSelected: widget.prior != null
                            ? null
                            : (_) => setState(() => kind = k),
                      ),
                  ],
                ),
                TextField(
                  controller: party,
                  maxLength: 200,
                  decoration: InputDecoration(labelText: s.debtParty),
                ),
                SwitchListTile(
                  title: Text(existing ? s.debtExisting : s.debtNew),
                  subtitle: Text(
                    existing
                        ? s.debtNoCash
                        : kind == 'payable'
                        ? s.debtIn
                        : s.debtOut,
                  ),
                  value: existing,
                  onChanged: (v) => setState(() => existing = v),
                ),
                TextField(
                  controller: amount,
                  style: CakarTheme.amountEntry(context),
                  maxLength: 19,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    labelText: existing ? s.debtRemaining : s.debtPrincipal,
                  ),
                ),
                if (!existing)
                  ListTile(
                    leading: Icon(CakarIcons.resolve('wallet')),
                    title: Text(
                      walletName ??
                          (wallet == null
                              ? s.trxWallet
                              : (ref
                                        .watch(walletDetailProvider(wallet!))
                                        .asData
                                        ?.value
                                        .wallet
                                        .name ??
                                    s.debtKeepWallet)),
                    ),
                    onTap: () async {
                      final choice = await pickWallet(context);
                      if (mounted && choice != null) {
                        setState(() {
                          wallet = choice.id;
                          walletName = choice.name;
                        });
                      }
                    },
                  ),
                ListTile(
                  leading: Icon(CakarIcons.resolve('calendar-days')),
                  title: Text(s.walletEffectiveDate),
                  subtitle: Text(dayKey(origin)),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime(1),
                      lastDate: businessToday(ref),
                      initialDate: origin,
                    );
                    if (mounted && date != null) setState(() => origin = date);
                  },
                ),
                ListTile(
                  leading: Icon(CakarIcons.resolve('calendar-range')),
                  title: Text(s.debtDue),
                  subtitle: due == null ? null : Text(dayKey(due!)),
                  trailing: due == null
                      ? null
                      : IconButton(
                          tooltip: s.trxClear,
                          icon: Icon(CakarIcons.resolve('x')),
                          onPressed: () => setState(() => due = null),
                        ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime(1),
                      lastDate: DateTime(9999, 12, 31),
                      initialDate: due ?? businessToday(ref),
                    );
                    if (mounted && date != null) setState(() => due = date);
                  },
                ),
                TextField(
                  controller: note,
                  decoration: InputDecoration(labelText: s.trxNote),
                  maxLength: 2000,
                  maxLines: 2,
                ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (busy) const LinearProgressIndicator(),
                FilledButton.icon(
                  onPressed: busy ? null : submit,
                  icon: Icon(CakarIcons.resolve('check')),
                  label: Text(s.walletSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void refreshLoan(WidgetRef ref) {
  ref.invalidate(loansProvider);
  ref.invalidate(loanProvider);
  ref.invalidate(paymentsProvider);
  ref.invalidate(walletListProvider);
  ref.invalidate(walletDetailProvider);
  ref.invalidate(historyProvider);
}

Future<T?> confirmLoanRisk<T>(
  BuildContext context,
  Future<T> Function(String?) submit,
) async {
  try {
    return await submit(null);
  } on DioException catch (e) {
    final data = e.response?.data;
    if (data is! Map ||
        data['code'] != 'NEGATIVE_BALANCE_CONFIRMATION_REQUIRED' ||
        data['confirmation_token'] is! String) {
      rethrow;
    }
    if (!context.mounted) return null;
    final s = AppLocalizations.of(context)!;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(s.walletNegativeWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(s.cancelDeletion),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(s.trxConfirm),
          ),
        ],
      ),
    );
    if (!context.mounted || agreed != true) return null;
    return await submit(data['confirmation_token'] as String);
  }
}

String loanFailure(AppLocalizations s, Object error, String invalid) {
  final response = error is DioException ? error.response : null;
  final body = response?.data;
  return switch (body is Map ? body['code'] : null) {
    'PRINCIPAL_EXCEEDED' => s.debtExceeded,
    'PAYMENT_HISTORY_CONFLICT' => s.debtConflict,
    'REVISION_CONFLICT' => s.debtChanged,
    'SOURCE_CORRECTION_REQUIRED' => s.debtLinked,
    _ => response?.statusCode == 422 ? invalid : s.trxFailed,
  };
}
