import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_theme.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../debts/presentation/debt_form.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../transactions/presentation/transaction_view_model.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../data/bill_repository.dart';
import 'bill_view_model.dart';

void refreshBills(WidgetRef ref) {
  ref.invalidate(schedulesProvider);
  ref.invalidate(checklistProvider);
  ref.invalidate(occurrenceProvider);
  ref.invalidate(billPaymentsProvider);
  refreshLoan(ref);
}

String billError(AppLocalizations s, Object e) {
  final body = e is DioException ? e.response?.data : null;
  return switch (body is Map ? body['code'] : null) {
    'INCOMPATIBLE_TRANSACTION' || 'ALREADY_ALLOCATED' => s.billUnavailable,
    'ALLOCATION_EXCEEDED' => s.billTooMuch,
    'PRINCIPAL_EXCEEDED' => s.debtExceeded,
    'SCHEDULE_HISTORY_UNVERIFIED' => s.billHistoryUnknown,
    'NO_ELIGIBLE_PERIOD' || 'INVALID_SCHEDULE_CHANGE' => s.billIneligible,
    'INCOMPLETE_PAYOFF' || 'REVISION_CONFLICT' => s.billChanged,
    'INVALID_PAYOFF_AMOUNT' || 'RESOURCE_NOT_FOUND' => s.billPayInvalid,
    'CONFIRMED_TARGET_REQUIRED' ||
    'VALIDATION_FAILED' ||
    'WALLET_UNAVAILABLE' => s.billPayInvalid,
    _ => s.trxFailed,
  };
}

Future<bool> billReview(BuildContext context, String title, String message) =>
    showBillReview(context, title, Text(message));

Future<bool> showBillReview(
  BuildContext context,
  String title,
  Widget details,
) async {
  final s = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          scrollable: true,
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          content: details,
          actionsOverflowButtonSpacing: 8,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.cancelDeletion),
            ),
            FilledButton(
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(12)),
              onPressed: () => Navigator.pop(c, true),
              child: Text(s.trxConfirm, textAlign: TextAlign.center),
            ),
          ],
        ),
      ) ??
      false;
}

class BillReviewDetails extends StatelessWidget {
  const BillReviewDetails({
    required this.title,
    required this.details,
    this.footer,
    this.total,
    super.key,
  });

  final String title;
  final List<({String label, String value})> details;
  final String? footer;
  final ({String label, String value})? total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final detail in details)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _detail(context, detail),
            ),
          if (total case final total?) ...[
            const Divider(),
            _detail(context, total, emphasize: true),
          ],
          if (footer case final footer?) ...[
            const Divider(),
            Text(footer, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _detail(
    BuildContext context,
    ({String label, String value}) detail, {
    bool emphasize = false,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(detail.label, style: theme.textTheme.labelMedium),
        Text(
          detail.value,
          style: emphasize
              ? theme.textTheme.titleLarge
              : theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class BillPaymentForm extends ConsumerStatefulWidget {
  const BillPaymentForm(this.row, {super.key});
  final Occurrence row;
  @override
  ConsumerState<BillPaymentForm> createState() => _BillPaymentFormState();
}

class _BillPaymentFormState extends ConsumerState<BillPaymentForm> {
  late final amount = TextEditingController(text: widget.row.left);
  late final target = TextEditingController(
    text: widget.row.target ?? widget.row.estimate,
  );
  final fee = TextEditingController(), note = TextEditingController();
  late String? wallet = widget.row.wallet;
  String? walletName, error;
  late DateTime date = businessToday(ref);
  bool link = false, busy = false;
  Entry? selected;

  @override
  void dispose() {
    for (final c in [amount, target, fee, note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool reviewing = false;

  Future<void> submit(String? displayedWallet) async {
    if (busy || reviewing) return;
    final s = AppLocalizations.of(context)!;
    final positive = RegExp(r'^[1-9][0-9]{0,18}$');
    if (!positive.hasMatch(target.text) ||
        (link
            ? selected == null
            : wallet == null ||
                  !positive.hasMatch(amount.text) ||
                  (fee.text.isNotEmpty &&
                      fee.text != '0' &&
                      !positive.hasMatch(fee.text)))) {
      setState(() => error = s.billPayInvalid);
      return;
    }
    final payment = link ? selected!.amount : amount.text;
    if (BigInt.parse(payment) + BigInt.parse(widget.row.paid) >
        BigInt.parse(target.text)) {
      setState(() => error = s.billTooMuch);
      return;
    }
    final input = <String, Object?>{
      'confirmed_target': target.text,
      if (link) ...{
        'transaction_id': selected!.id,
        'transaction_revision': selected!.revision,
      } else ...{
        'wallet_id': wallet,
        'amount': amount.text,
        'effective_date': dayKey(date),
        'fee': fee.text.isEmpty ? '0' : fee.text,
        'note': note.text.trim().isEmpty ? null : note.text.trim(),
      },
    };
    final transaction = selected;
    final chosenWallet = link ? transaction?.walletName : displayedWallet;
    final language = Localizations.localeOf(context).languageCode;
    if (error != null) setState(() => error = null);
    reviewing = true;
    final bool approved;
    try {
      approved = await showBillReview(
        context,
        link ? s.billLink : s.billConfirm,
        BillReviewDetails(
          title: '${widget.row.name} · ${widget.row.period}',
          details: [
            if (chosenWallet != null && chosenWallet.isNotEmpty)
              (label: s.trxWallet, value: chosenWallet),
            (
              label: s.walletEffectiveDate,
              value: link ? transaction!.day : dayKey(date),
            ),
            (label: s.billTarget, value: rupiahText(target.text, language)),
            if (!link && fee.text.isNotEmpty)
              (label: s.debtExpense, value: rupiahText(fee.text, language)),
          ],
          total: (label: s.billPayAmount, value: rupiahText(payment, language)),
          footer: link ? s.billLinkInfo : null,
        ),
      );
    } finally {
      reviewing = false;
    }
    if (!mounted || !approved) return;
    setState(() => busy = true);
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      if (!mounted) return;
      final result = await confirmLoanRisk(
        context,
        (proof) => repo.pay(widget.row, input, proof),
      );
      if (!mounted || result == null) return;
      refreshBills(ref);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = billError(s, e));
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
    ref.watch(billRepositoryProvider);
    final walletLabel =
        walletName ??
        (link || wallet == null
            ? null
            : ref
                  .watch(walletDetailProvider(wallet!))
                  .asData
                  ?.value
                  .wallet
                  .name);
    Widget money(
      TextEditingController c,
      String label, {
      bool readOnly = false,
    }) => TextField(
      controller: c,
      textAlign: TextAlign.center,
      style: CakarTheme.amountEntry(context),
      readOnly: readOnly,
      maxLength: 19,
      keyboardType: TextInputType.number,
      decoration: CakarTheme.amountDecoration(context)
          .copyWith(prefixText: 'Rp ', labelText: label),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.billPay)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.row.left != null)
                  CakarBalancePanel(
                    label: '${widget.row.name} · ${widget.row.period}',
                    amount: widget.row.left!,
                    caption: widget.row.target == null
                        ? s.billEstimate
                        : s.billLeft,
                  )
                else
                  Text(
                    '${widget.row.name} · ${widget.row.period}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                const SizedBox(height: 12),
                Text(
                  '${s.billPaid} ${BalanceVisibility.amount(context, widget.row.paid)}',
                ),
                if (widget.row.debt == null)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in [false, true])
                        ChoiceChip(
                          label: Text(value ? s.billLink : s.billNewPayment),
                          selected: link == value,
                          onSelected: (_) => setState(() {
                            link = value;
                            error = null;
                          }),
                        ),
                    ],
                  ),
                money(
                  target,
                  s.billTarget,
                  readOnly: widget.row.target != null,
                ),
                if (link) ...[
                  Text(s.billLinkInfo),
                  ListTile(
                    leading: Icon(CakarIcons.resolve('receipt')),
                    title: Text(
                      selected == null
                          ? s.billPick
                          : '${selected!.day} · ${BalanceVisibility.amount(context, selected!.amount)}',
                    ),
                    subtitle: Text(selected?.walletName ?? ''),
                    onTap: () async {
                      final choice = await showModalBottomSheet<Entry>(
                        context: context,
                        useSafeArea: true,
                        isScrollControlled: true,
                        builder: (_) => FractionallySizedBox(
                          heightFactor: .8,
                          child: _ExpensePicker(widget.row),
                        ),
                      );
                      if (mounted && choice != null) {
                        setState(() => selected = choice);
                      }
                    },
                  ),
                ] else ...[
                  money(amount, s.billPayAmount),
                  ListTile(
                    leading: Icon(CakarIcons.resolve('wallet')),
                    title: Text(
                      walletLabel ??
                          (wallet == null ? s.trxWallet : s.billWallet),
                    ),
                    onTap: () async {
                      final choice = await pickWallet(context);
                      if (choice != null && mounted) {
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
                    subtitle: Text(dayKey(date)),
                    onTap: () async {
                      final value = await showDatePicker(
                        context: context,
                        firstDate: DateTime(1),
                        lastDate: businessToday(ref),
                        initialDate: date,
                      );
                      if (mounted && value != null) {
                        setState(() => date = value);
                      }
                    },
                  ),
                  money(fee, s.debtExpense),
                  TextField(
                    controller: note,
                    maxLength: 2000,
                    decoration: InputDecoration(labelText: s.trxNote),
                  ),
                ],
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
                  onPressed: busy ? null : () => submit(walletLabel),
                  icon: Icon(CakarIcons.resolve('check')),
                  label: Text(s.billConfirm),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpensePicker extends ConsumerStatefulWidget {
  const _ExpensePicker(this.row);
  final Occurrence row;
  @override
  ConsumerState<_ExpensePicker> createState() => _ExpensePickerState();
}

class _ExpensePickerState extends ConsumerState<_ExpensePicker> {
  final pages = <String?>[null];
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final HistoryFilter filter = (
      month: null,
      from: null,
      to: null,
      query: '',
      kind: 'expense',
      category: widget.row.category,
      wallet: widget.row.wallet,
    );
    final provider = historyProvider((filter: filter, cursor: pages.last));
    return SafeArea(
      child: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(s.retryIdentity),
            ),
            data: (result) => ListView(
              children: [
                if (pages.length > 1)
                  TextButton(
                    onPressed: () => setState(() => pages.removeLast()),
                    child: Text(s.walletPrevious),
                  ),
                if (!result.items.any((item) => item.editable))
                  Text(s.trxEmpty),
                for (final row in result.items)
                  if (row.editable)
                    ListTile(
                      leading: Icon(CakarIcons.resolve('receipt')),
                      title: Text(
                        '${row.day} · ${BalanceVisibility.amount(context, row.amount)}',
                      ),
                      subtitle: Text(
                        [
                          row.walletName,
                          row.merchantName,
                          row.note,
                        ].whereType<String>().join(' · '),
                      ),
                      onTap: () => Navigator.pop(context, row),
                    ),
                if (result.next != null)
                  TextButton(
                    onPressed: () => setState(() => pages.add(result.next)),
                    child: Text(s.walletNext),
                  ),
              ],
            ),
          ),
    );
  }
}

class BillPaymentHistory extends ConsumerStatefulWidget {
  const BillPaymentHistory(this.row, {super.key});
  final Occurrence row;
  @override
  ConsumerState<BillPaymentHistory> createState() => _BillPaymentHistoryState();
}

class _BillPaymentHistoryState extends ConsumerState<BillPaymentHistory> {
  int page = 1;
  bool busy = false;
  Future<void> undo(BillPayment payment) async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    final linked = payment.kind == 'linked';
    final language = Localizations.localeOf(context).languageCode;
    final ok = await showBillReview(
      context,
      linked ? s.billUnlink : s.billUndo,
      BillReviewDetails(
        title: '${widget.row.name} · ${widget.row.period}',
        details: [(label: s.walletEffectiveDate, value: payment.date)],
        total: (
          label: s.billPayAmount,
          value: rupiahText(payment.amount, language),
        ),
        footer: linked ? s.billRetain : s.billReversal,
      ),
    );
    if (!mounted || !ok) return;
    setState(() => busy = true);
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      if (!mounted) return;
      final result = await confirmLoanRisk(
        context,
        (proof) => repo.undo(payment, proof),
      );
      if (mounted && result != null) {
        page = 1;
        refreshBills(ref);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(billError(s, e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final provider = billPaymentsProvider((id: widget.row.id, page: page));
    return Column(
      children: [
        Text(s.debtHistory, style: Theme.of(context).textTheme.titleMedium),
        ref
            .watch(provider)
            .when(
              data: (result) => Column(
                children: [
                  if (result.items.isEmpty) Text(s.debtNoPayment),
                  if (busy) const LinearProgressIndicator(),
                  for (final payment in result.items)
                    ListTile(
                      leading: Icon(CakarIcons.resolve('receipt')),
                      title: Text(
                        payment.portions[widget.row.id] == null
                            ? s.billUnknown
                            : BalanceVisibility.amount(
                                context,
                                payment.portions[widget.row.id]!,
                              ),
                      ),
                      trailing: IconButton(
                        tooltip: payment.kind == 'linked'
                            ? s.billUnlink
                            : s.billUndo,
                        icon: Icon(CakarIcons.resolve('x')),
                        onPressed: busy ? null : () => undo(payment),
                      ),
                      subtitle: Text(
                        '${payment.date} · ${payment.kind == 'linked' ? s.billLinked : s.billPaid}',
                      ),
                    ),
                  if (page > 1)
                    TextButton(
                      onPressed: () => setState(() => page--),
                      child: Text(s.walletPrevious),
                    ),
                  if (result.more)
                    TextButton(
                      onPressed: () => setState(() => page++),
                      child: Text(s.walletNext),
                    ),
                ],
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ),
      ],
    );
  }
}
