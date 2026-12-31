import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../data/debt_repository.dart';
import 'debt_form.dart';

class PaymentForm extends ConsumerStatefulWidget {
  const PaymentForm(
    this.loan, {
    this.prior,
    this.cancelLoan = false,
    super.key,
  });
  final Loan loan;
  final Instalment? prior;
  final bool cancelLoan;
  @override
  ConsumerState<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<PaymentForm> {
  late final amount = TextEditingController(text: widget.prior?.principal);
  late final fee = TextEditingController(text: widget.prior?.fee);
  late final note = TextEditingController(text: widget.prior?.note);
  late DateTime date =
      DateTime.tryParse(widget.prior?.date ?? '') ?? businessToday(ref);
  late String? wallet = widget.prior?.wallet;
  String? walletName, error;
  bool busy = false;
  bool reviewing = false;
  String? get originalWallet =>
      widget.prior?.wallet ?? (widget.cancelLoan ? widget.loan.wallet : null);

  @override
  void dispose() {
    amount.dispose();
    fee.dispose();
    note.dispose();
    super.dispose();
  }

  // A correction replaces principal only. The server confirms the recorded balance.
  BigInt get _principalLimit =>
      BigInt.parse(widget.loan.remaining) +
      BigInt.parse(widget.prior?.principal ?? '0');
  static final _principalPattern = RegExp(r'^[1-9][0-9]{0,18}$');

  Future<void> submit({bool cancel = false, String? displayedWallet}) async {
    if (busy || reviewing) return;
    final s = AppLocalizations.of(context)!;
    if (!cancel &&
        (wallet == null ||
            !_principalPattern.hasMatch(amount.text) ||
            fee.text.isNotEmpty &&
                !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(fee.text))) {
      setState(() => error = s.debtBadPayment);
      return;
    }
    if (!cancel) {
      if (BigInt.parse(amount.text) > _principalLimit) {
        setState(() => error = s.debtExceeded);
        return;
      }
    }
    final body = cancel
        ? null
        : <String, Object?>{
            'principal': amount.text,
            'wallet_id': wallet,
            'effective_date': dayKey(date),
            'fee': fee.text.isEmpty ? '0' : fee.text,
            'note': note.text.trim().isEmpty ? null : note.text.trim(),
          };
    final language = Localizations.localeOf(context).languageCode;
    final principal = rupiahText(
      body?['principal'] as String? ??
          widget.prior?.principal ??
          widget.loan.principal,
      language,
    );
    final title = cancel
        ? (widget.cancelLoan ? s.debtCancel : s.debtUndo)
        : widget.prior != null
        ? s.catalogEdit
        : widget.loan.kind == 'payable'
        ? s.debtPay
        : s.debtCollect;
    final sourceWallet = originalWallet;
    final originalName = cancel && sourceWallet != null
        ? ref
                  .read(walletDetailProvider(sourceWallet))
                  .asData
                  ?.value
                  .wallet
                  .name ??
              s.debtKeepWallet
        : null;
    if (error != null) setState(() => error = null);
    reviewing = true;
    bool? accepted;
    try {
      accepted = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: CakarCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.loan.party,
                  style: Theme.of(dialog).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text('${s.debtPrincipal}: $principal'),
                if (body != null) ...[
                  Text(
                    '${widget.loan.kind == 'payable' ? s.debtExpense : s.debtIncome}: ${rupiahText(body['fee']! as String, language)}',
                  ),
                  Text('${s.trxWallet}: $displayedWallet'),
                  Text('${s.walletEffectiveDate}: ${body['effective_date']}'),
                  if (body['note'] case final String value) Text(value),
                ] else ...[
                  if (widget.prior case final prior?)
                    Text(
                      '${widget.loan.kind == 'payable' ? s.debtExpense : s.debtIncome}: ${rupiahText(prior.fee, language)}',
                    ),
                  if (originalName != null)
                    Text('${s.trxWallet}: $originalName'),
                  Text(
                    '${s.walletEffectiveDate}: ${widget.prior?.date ?? widget.loan.date}',
                  ),
                  Text(
                    widget.cancelLoan && widget.loan.origin == 'existing'
                        ? s.debtReverseExisting
                        : s.debtConfirm,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(s.cancelDeletion),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(s.trxConfirm),
            ),
          ],
        ),
      );
    } finally {
      reviewing = false;
    }
    if (!mounted || accepted != true) return;
    setState(() => busy = true);
    try {
      final repo = await ref.read(debtRepositoryProvider.future);
      if (!mounted) return;
      final result = await confirmLoanRisk<Object>(
        context,
        (proof) => widget.cancelLoan
            ? repo.change(widget.loan, null, proof)
            : repo.pay(widget.loan, widget.prior, body, proof),
      );
      if (!mounted || result == null) return;
      refreshLoan(ref);
      if (widget.cancelLoan) {
        Navigator.pop(context, true);
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = loanFailure(s, e, s.debtBadPayment));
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
    final sourceWallet = originalWallet;
    if (sourceWallet != null && sourceWallet != wallet) {
      ref.watch(walletDetailProvider(sourceWallet));
    }
    final payable = widget.loan.kind == 'payable';
    final displayedWallet =
        walletName ??
        (wallet == null
            ? s.trxWallet
            : (ref
                      .watch(walletDetailProvider(wallet!))
                      .asData
                      ?.value
                      .wallet
                      .name ??
                  s.debtKeepWallet));
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.cancelLoan
                ? s.debtCancel
                : widget.prior != null
                ? s.catalogEdit
                : payable
                ? s.debtPay
                : s.debtCollect,
          ),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CakarBalancePanel(
                  label: widget.loan.party,
                  amount: widget.loan.remaining,
                  caption: s.debtRemaining,
                ),
                const SizedBox(height: 16),
                if (widget.cancelLoan)
                  Text(
                    '${widget.loan.date} · ${BalanceVisibility.amount(context, widget.loan.principal)}',
                  )
                else ...[
                  TextField(
                    controller: amount,
                    textAlign: TextAlign.center,
                    style: CakarTheme.amountEntry(context),
                    maxLength: 19,
                    keyboardType: TextInputType.number,
                    decoration: CakarTheme.amountDecoration(
                      context,
                    ).copyWith(labelText: s.debtPrincipal, prefixText: 'Rp '),
                  ),
                  if (widget.prior == null)
                    TextButton(
                      onPressed: () => amount.text = widget.loan.remaining,
                      child: Text(s.debtAll),
                    ),
                  ListTile(
                    leading: Icon(CakarIcons.resolve('wallet')),
                    title: Text(displayedWallet),
                    onTap: () async {
                      final result = await pickWallet(context);
                      if (mounted && result != null) {
                        setState(() {
                          wallet = result.id;
                          walletName = result.name;
                        });
                      }
                    },
                  ),
                  ListTile(
                    leading: Icon(CakarIcons.resolve('calendar-days')),
                    title: Text(s.walletEffectiveDate),
                    subtitle: Text(dayKey(date)),
                    onTap: () async {
                      final result = await showDatePicker(
                        context: context,
                        firstDate: DateTime.parse(widget.loan.date),
                        lastDate: businessToday(ref),
                        initialDate: date,
                      );
                      if (mounted && result != null) {
                        setState(() => date = result);
                      }
                    },
                  ),
                  TextField(
                    controller: fee,
                    maxLength: 19,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: payable ? s.debtExpense : s.debtIncome,
                      prefixText: 'Rp ',
                    ),
                  ),
                  TextField(
                    controller: note,
                    maxLength: 2000,
                    decoration: InputDecoration(labelText: s.trxNote),
                  ),
                ],
                if (!widget.cancelLoan && !BalanceVisibility.isHidden(context))
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: amount,
                    builder: (context, input, _) {
                      if (!_principalPattern.hasMatch(input.text)) {
                        return const SizedBox.shrink();
                      }
                      final estimate =
                          _principalLimit - BigInt.parse(input.text);
                      if (estimate.isNegative) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CakarCard(
                          child: Text(
                            s.debtEstimate(
                              BalanceVisibility.amount(
                                context,
                                estimate.toString(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
                if (!widget.cancelLoan)
                  FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => submit(displayedWallet: displayedWallet),
                    icon: Icon(CakarIcons.resolve('check')),
                    label: Text(s.walletSave),
                  ),
                if (widget.cancelLoan || widget.prior != null)
                  TextButton.icon(
                    onPressed: busy ? null : () => submit(cancel: true),
                    icon: Icon(CakarIcons.resolve('undo-2')),
                    label: Text(widget.cancelLoan ? s.debtCancel : s.debtUndo),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
