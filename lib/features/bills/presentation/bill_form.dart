import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../debts/data/debt_repository.dart';
import '../../debts/presentation/debt_view_model.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../reports/presentation/dashboard_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/bill_repository.dart';
import 'bill_view_model.dart';

String periodOf(DateTime value) => dayKey(value).substring(0, 7);

class BillForm extends ConsumerStatefulWidget {
  const BillForm({required this.month, this.prior, super.key});
  final DateTime month;
  final Occurrence? prior;
  @override
  ConsumerState<BillForm> createState() => _BillFormState();
}

class _BillFormState extends ConsumerState<BillForm> {
  final name = TextEditingController(),
      note = TextEditingController(),
      day = TextEditingController(),
      count = TextEditingController();
  late final estimate = TextEditingController(text: widget.prior?.estimate);
  late final actual = TextEditingController(text: widget.prior?.target);
  late DateTime start = DateTime(widget.month.year, widget.month.month);
  late DateTime? due = DateTime.tryParse(widget.prior?.due ?? '');
  DateTime? end;
  CatalogItem? category;
  Loan? loan;
  Wallet? wallet;
  String kind = 'recurring';
  bool busy = false;
  String? error;
  final amounts = <int, String>{};
  @override
  void dispose() {
    for (final c in [name, note, day, count, estimate, actual]) {
      c.dispose();
    }
    super.dispose();
  }

  int get periods => kind == 'installment' ? int.tryParse(count.text) ?? 0 : 1;
  String period(int offset) =>
      periodOf(DateTime(start.year, start.month + offset));
  Future<void> save() async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    final prior = widget.prior;
    final dayNumber = int.tryParse(day.text);
    final invalid =
        prior == null &&
        (category == null ||
            name.text.trim().isEmpty ||
            periods < 1 ||
            periods > 180 ||
            start.year * 12 + start.month + periods - 1 > 9999 * 12 + 12 ||
            (day.text.isNotEmpty &&
                (dayNumber == null || dayNumber < 1 || dayNumber > 31)) ||
            (kind == 'recurring' && end != null && end!.isBefore(start)));
    if (invalid ||
        [
          estimate.text,
          actual.text,
          if (kind == 'installment') ...amounts.values,
        ].any(
          (v) => v.isNotEmpty && !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(v),
        )) {
      setState(() => error = s.billInvalid);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      if (!mounted) return;
      String id;
      if (prior == null) {
        id = await repo.create({
          'name': name.text.trim(),
          'category_id': category!.id,
          'kind': kind,
          'wallet_id': ?wallet?.id,
          'start_month': periodOf(start),
          'estimate': estimate.text.isEmpty ? null : estimate.text,
          'due_day': dayNumber,
          'note': note.text.trim().isEmpty ? null : note.text.trim(),
          if (kind == 'recurring' && end != null) 'end_month': periodOf(end!),
          if (kind == 'installment') ...{
            'period_count': periods,
            'debt_id': ?loan?.id,
            'period_amounts': [
              for (var i = 0; i < periods; i++)
                if (amounts[i]?.isNotEmpty ?? false)
                  {'period': period(i), 'actual_target': amounts[i]},
            ],
          },
        });
      } else {
        await repo.edit(prior, {
          'actual_target': actual.text.isEmpty ? null : actual.text,
          'estimated_amount': estimate.text.isEmpty ? null : estimate.text,
          'due_date': due == null ? null : dayKey(due!),
        });
        id = prior.template;
      }
      if (!mounted) return;
      ref.invalidate(dashboardProvider);
      ref.invalidate(schedulesProvider);
      ref.invalidate(checklistProvider);
      ref.invalidate(occurrenceProvider);
      Navigator.pop(context, id);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = switch (e is DioException
              ? e.response?.statusCode
              : null) {
            409 => s.billChanged,
            422 => s.billInvalid,
            _ => s.trxFailed,
          },
        );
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
    ref.watch(billRepositoryProvider);
    final editing = widget.prior != null;
    Widget dateField(
      String label,
      DateTime? value,
      ValueChanged<DateTime?> change, {
      bool month = false,
      bool clear = false,
    }) => ListTile(
      leading: Icon(CakarIcons.resolve('calendar-days')),
      title: Text(label),
      subtitle: value == null
          ? null
          : Text(month ? periodOf(value) : dayKey(value)),
      trailing: clear && value != null
          ? IconButton(
              tooltip: s.trxClear,
              icon: Icon(CakarIcons.resolve('x')),
              onPressed: () => change(null),
            )
          : null,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? start,
          firstDate: DateTime(1),
          lastDate: DateTime(9999, 12, 31),
        );
        if (picked != null && mounted) {
          change(month ? DateTime(picked.year, picked.month) : picked);
        }
      },
    );
    Widget money(TextEditingController c, String label) => TextField(
      controller: c,
      textAlign: TextAlign.center,
      style: CakarTheme.amountEntry(context),
      keyboardType: TextInputType.number,
      maxLength: 19,
      decoration: CakarTheme.amountDecoration(
        context,
      ).copyWith(prefixText: 'Rp ', labelText: label, hintText: s.billUnknown),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? s.billEdit : s.billAdd)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (!editing) ...[
                  TextField(
                    controller: name,
                    maxLength: 200,
                    decoration: InputDecoration(labelText: s.billName),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in [
                        'one_time',
                        'recurring',
                        'installment',
                      ])
                        ChoiceChip(
                          selected: value == kind,
                          label: Text(switch (value) {
                            'one_time' => s.billOnce,
                            'recurring' => s.billRepeat,
                            _ => s.billInstallment,
                          }),
                          onSelected: (_) => setState(() => kind = value),
                        ),
                    ],
                  ),
                  ListTile(
                    leading: Icon(CakarIcons.resolve(category?.icon ?? 'tag')),
                    title: Text(category?.name ?? s.trxCategory),
                    onTap: () async {
                      final item = await pickCatalog(
                        context,
                        CatalogKind.expense,
                      );
                      if (mounted && item != null) {
                        setState(() => category = item);
                      }
                    },
                  ),
                  ListTile(
                    leading: Icon(CakarIcons.resolve('wallet')),
                    title: Text(wallet?.name ?? s.billWallet),
                    trailing: wallet == null
                        ? null
                        : IconButton(
                            tooltip: s.trxClear,
                            onPressed: () => setState(() => wallet = null),
                            icon: Icon(CakarIcons.resolve('x')),
                          ),
                    onTap: () async {
                      final item = await pickWallet(context);
                      if (mounted && item != null) {
                        setState(() => wallet = item);
                      }
                    },
                  ),
                  dateField(
                    s.billStart,
                    start,
                    (v) => setState(() => start = v!),
                    month: true,
                  ),
                  if (kind == 'recurring')
                    dateField(
                      s.billEnd,
                      end,
                      (v) => setState(() => end = v),
                      month: true,
                      clear: true,
                    ),
                  TextField(
                    controller: day,
                    maxLength: 2,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.billDay),
                  ),
                  if (kind == 'installment') ...[
                    TextField(
                      controller: count,
                      maxLength: 3,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.billPeriods),
                      onChanged: (_) => setState(() {}),
                    ),
                    ListTile(
                      leading: Icon(CakarIcons.resolve('hand-coins')),
                      title: Text(loan?.party ?? s.billLoan),
                      trailing: loan == null
                          ? null
                          : IconButton(
                              tooltip: s.trxClear,
                              onPressed: () => setState(() => loan = null),
                              icon: Icon(CakarIcons.resolve('x')),
                            ),
                      onTap: () async {
                        final selected = await showModalBottomSheet<Loan>(
                          context: context,
                          useSafeArea: true,
                          builder: (_) => const _DebtPicker(),
                        );
                        if (mounted && selected != null) {
                          setState(() => loan = selected);
                        }
                      },
                    ),
                  ],
                ] else ...[
                  Text('${widget.prior!.name} · ${widget.prior!.period}'),
                  dateField(
                    s.debtDue,
                    due,
                    (v) => setState(() => due = v),
                    clear: true,
                  ),
                  money(actual, s.billTarget),
                ],
                money(estimate, s.billEstimate),
                if (!editing) ...[
                  TextField(
                    controller: note,
                    maxLength: 2000,
                    decoration: InputDecoration(labelText: s.trxNote),
                  ),
                  if (periods > 0 && periods <= 180) ...[
                    Text(
                      '${s.billSchedule} · ${period(0)}${kind == 'installment'
                          ? ' – ${period(periods - 1)}'
                          : kind == 'recurring' && end != null
                          ? ' – ${periodOf(end!)}'
                          : ''}',
                    ),
                    if (kind == 'installment')
                      SizedBox(
                        height: 212,
                        child: ListView.builder(
                          itemCount: periods,
                          itemBuilder: (context, index) => TextFormField(
                            key: ValueKey(index),
                            initialValue: amounts[index],
                            keyboardType: TextInputType.number,
                            maxLength: 19,
                            decoration: InputDecoration(
                              prefixText: 'Rp ',
                              labelText: '${period(index)} · ${s.billTarget}',
                            ),
                            onChanged: (v) => amounts[index] = v,
                          ),
                        ),
                      ),
                  ],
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
                  onPressed: busy ? null : save,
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

class _DebtPicker extends ConsumerStatefulWidget {
  const _DebtPicker();
  @override
  ConsumerState<_DebtPicker> createState() => _DebtPickerState();
}

class _DebtPickerState extends ConsumerState<_DebtPicker> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final provider = loansProvider((kind: 'payable', status: null, page: page));
    return SafeArea(
      child: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(s.retryIdentity),
            ),
            data: (data) => ListView(
              children: [
                if (data.rows.every((item) => item.status == 'settled'))
                  Text(s.debtEmpty),
                for (final loan in data.rows)
                  if (loan.status != 'settled')
                    ListTile(
                      title: Text(loan.party),
                      subtitle: Text(
                        BalanceVisibility.amount(context, loan.remaining),
                      ),
                      onTap: () => Navigator.pop(context, loan),
                    ),
                if (page > 1)
                  TextButton(
                    onPressed: () => setState(() => page--),
                    child: Text(s.walletPrevious),
                  ),
                if (data.more)
                  TextButton(
                    onPressed: () => setState(() => page++),
                    child: Text(s.walletNext),
                  ),
              ],
            ),
          ),
    );
  }
}
