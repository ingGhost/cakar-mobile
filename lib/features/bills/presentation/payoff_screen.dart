import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../debts/presentation/debt_form.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/bill_repository.dart';
import 'bill_payment_form.dart';
import 'bill_view_model.dart';

class PayoffScreen extends ConsumerStatefulWidget {
  const PayoffScreen(this.schedule, {super.key});
  final Schedule schedule;
  @override
  ConsumerState<PayoffScreen> createState() => _PayoffState();
}

class _PayoffState extends ConsumerState<PayoffScreen> {
  final targets = <String, String>{};
  late DateTime date = businessToday(ref);
  Wallet? wallet;
  String fee = '';
  String? error;
  bool busy = false;

  bool reviewing = false;

  Future<void> submit(List<Occurrence> items) async {
    if (busy || reviewing) return;
    final s = AppLocalizations.of(context)!;
    final chosen = wallet;
    if (chosen == null ||
        (fee.isNotEmpty && !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(fee))) {
      setState(() => error = s.billPayInvalid);
      return;
    }
    late final List<Map<String, Object>> parts;
    try {
      parts = payoffParts(items, targets);
    } on FormatException {
      setState(() => error = s.billNeedTargets);
      return;
    }
    final effectiveDate = dayKey(date);
    final confirmedFee = fee.isEmpty ? '0' : fee;
    final language = Localizations.localeOf(context).languageCode;
    final total = parts.fold(
      BigInt.parse(confirmedFee),
      (sum, p) => sum + BigInt.parse(p['amount'] as String),
    );
    if (error != null) setState(() => error = null);
    reviewing = true;
    final bool ok;
    try {
      ok = await showBillReview(
        context,
        s.billPayoff,
        BillReviewDetails(
          title: widget.schedule.name,
          details: [
            (label: s.trxWallet, value: chosen.name),
            (label: s.walletEffectiveDate, value: effectiveDate),
            for (int i = 0; i < parts.length; i++)
              (
                label: items[i].period,
                value: rupiahText(parts[i]['amount'] as String, language),
              ),
            (label: s.debtExpense, value: rupiahText(confirmedFee, language)),
          ],
          total: (
            label: s.billDebit,
            value: rupiahText(total.toString(), language),
          ),
        ),
      );
    } finally {
      reviewing = false;
    }
    if (!mounted || !ok) return;
    setState(() => busy = true);
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      if (!mounted) return;
      final result = await confirmLoanRisk(
        context,
        (proof) => repo.payoff(widget.schedule, {
          'wallet_id': chosen.id,
          'effective_date': effectiveDate,
          'allocations': parts,
          'fee': confirmedFee,
        }, proof),
      );
      if (mounted && result != null) {
        refreshBills(ref);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = billError(s, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final s = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final provider = remainingProvider(widget.schedule);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.billPayoff)),
        body: SafeArea(
          child: ref
              .watch(provider)
              .when(
                loading: () => CollectionLoading(label: s.billPayoff),
                error: (e, _) => Center(
                  child: e is StateError
                      ? Text(s.billChanged)
                      : TextButton(
                          onPressed: () => ref.invalidate(provider),
                          child: Text(s.retryIdentity),
                        ),
                ),
                data: (items) => AbsorbPointer(
                  absorbing: busy,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(CakarGeometry.pagePadding),
                    itemCount: items.length + 2,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: CakarCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  widget.schedule.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                if (items.any((item) => item.target == null))
                                  Text(s.billNeedTargets),
                              ],
                            ),
                          ),
                        );
                      }
                      if (i <= items.length) {
                        final item = items[i - 1];
                        return ListTile(
                          key: ValueKey(item.id),
                          title: Text(
                            '${item.period} · ${s.billPaid} ${rupiahText(item.paid, language)}',
                          ),
                          subtitle: item.target != null
                              ? Text(
                                  '${s.billLeft} ${item.left == null ? s.billUnknown : rupiahText(item.left!, language)}',
                                )
                              : TextFormField(
                                  initialValue: targets[item.id],
                                  onChanged: (v) => targets[item.id] = v,
                                  maxLength: 19,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    prefixText: 'Rp ',
                                    labelText:
                                        '${s.billTarget} · ${item.period}',
                                    helperText:
                                        '${s.billEstimate} ${item.estimate ?? s.billUnknown}',
                                  ),
                                ),
                        );
                      }
                      if (items.isEmpty) return Text(s.debtSettled);
                      return Column(
                        children: [
                          ListTile(
                            leading: Icon(CakarIcons.resolve('wallet')),
                            title: Text(wallet?.name ?? s.trxWallet),
                            onTap: () async {
                              final result = await pickWallet(context);
                              if (mounted && result != null) {
                                setState(() => wallet = result);
                              }
                            },
                          ),
                          ListTile(
                            title: Text(s.walletEffectiveDate),
                            subtitle: Text(dayKey(date)),
                            onTap: () async {
                              final result = await showDatePicker(
                                context: context,
                                initialDate: date,
                                firstDate: DateTime(1),
                                lastDate: businessToday(ref),
                              );
                              if (mounted && result != null) {
                                setState(() => date = result);
                              }
                            },
                          ),
                          TextFormField(
                            initialValue: fee,
                            onChanged: (v) => fee = v,
                            keyboardType: TextInputType.number,
                            maxLength: 19,
                            decoration: InputDecoration(
                              labelText: s.debtExpense,
                              prefixText: 'Rp ',
                            ),
                          ),
                          if (error != null)
                            Semantics(liveRegion: true, child: Text(error!)),
                          if (busy) const LinearProgressIndicator(),
                          FilledButton(
                            onPressed: busy ? null : () => submit(items),
                            child: Text(s.billConfirm),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
        ),
      ),
    );
  }
}
