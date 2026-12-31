import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/connection_message.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/collection_loading.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/presentation/bill_screen.dart';
import '../../debts/presentation/debt_screen.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/transaction_repository.dart';
import 'transaction_form.dart';
import 'receipt_editor.dart';
import 'transaction_view_model.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, this.initialMonth, this.initialWallet});
  final String? initialMonth;
  final Wallet? initialWallet;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late String? month = widget.initialMonth;
  String? from, to;
  String query = '';
  CatalogKind? type;
  CatalogItem? category;
  late Wallet? wallet = widget.initialWallet;
  final search = TextEditingController();
  Timer? debounce;
  int generation = 0;

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  void clearFilters() {
    debounce?.cancel();
    search.clear();
    setState(() {
      month = from = to = null;
      query = '';
      type = null;
      category = null;
      wallet = null;
    });
  }

  Future<void> edit({Entry? prior, bool cancel = false}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionForm(prior: prior, cancel: cancel),
      ),
    );
    if (changed == true && mounted) {
      setState(() => generation++);
      final s = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cancel ? s.trxCancelled : s.trxSaved)),
      );
    }
  }

  Future<void> detail(Entry row) async {
    final s = AppLocalizations.of(context)!;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CakarBalancePanel(label: kindLabel(s, row), amount: row.amount),
            const SizedBox(height: 8),
            for (final (icon, title, value) in [
              ('tag', s.trxCategory, row.categoryName),
              ('calendar-days', s.walletEffectiveDate, row.day),
              ('wallet', s.trxWallet, row.walletName),
              ('tag', s.catalogPlace, row.merchantName),
              ('pencil', s.walletNote, row.note),
            ])
              if (value != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CakarIconTile(CakarIcons.resolve(icon)),
                  title: Text(title),
                  subtitle: Text(value),
                ),
            const SizedBox(height: 16),
            if (row.source == 'manual' &&
                ['expense', 'income'].contains(row.kind))
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(sheet, 'receipt'),
                icon: Icon(CakarIcons.resolve('paperclip')),
                label: Text(
                  row.receipt == null ? s.receiptTitle : s.receiptView,
                ),
              ),
            if (row.editable) ...[
              FilledButton.icon(
                onPressed: () => Navigator.pop(sheet, 'edit'),
                icon: Icon(CakarIcons.resolve('pencil')),
                label: Text(s.catalogEdit),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pop(sheet, 'cancel'),
                icon: Icon(CakarIcons.resolve('undo-2')),
                label: Text(s.trxDelete),
              ),
            ] else ...[
              Text(s.trxSource),
              if (row.billOccurrenceId != null ||
                  row.source == 'bill_payment' ||
                  row.linked)
                TextButton.icon(
                  icon: Icon(CakarIcons.resolve('calendar-check')),
                  onPressed: () => Navigator.pop(sheet, 'bills'),
                  label: Text(s.billTitle),
                )
              else if (row.debtId != null ||
                  ['debt', 'debt_payment'].contains(row.source))
                TextButton.icon(
                  icon: Icon(CakarIcons.resolve('hand-coins')),
                  onPressed: () => Navigator.pop(sheet, 'debts'),
                  label: Text(s.debtTitle),
                ),
              if (['wallet_movement', 'wallet_opening'].contains(row.source))
                TextButton(
                  onPressed: () => Navigator.pop(sheet, 'wallets'),
                  child: Text(s.walletsTitle),
                ),
            ],
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (result == 'receipt') {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ReceiptEditor(row)),
      );
      if (mounted) ref.invalidate(historyProvider);
      return;
    }
    if (result == 'bills') {
      if (row.billOccurrenceId case final id?) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => BillDetail(id)),
        );
      } else {
        await context.push('/bills');
      }
      if (mounted) ref.invalidate(historyProvider);
      return;
    }
    if (result == 'debts') {
      if (row.debtId case final id?) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => DebtDetail(id)),
        );
      } else {
        await context.push('/debts');
      }
      if (mounted) ref.invalidate(historyProvider);
      return;
    }
    if (result == 'wallets') {
      await context.push(
        Uri(
          path: '/wallets',
          queryParameters: {'open': ?row.wallet},
        ).toString(),
      );
      if (mounted) ref.invalidate(historyProvider);
      return;
    }
    await edit(prior: row, cancel: result == 'cancel');
  }

  static String label(AppLocalizations s, Entry entry) =>
      entry.kind == 'bill_payment' && entry.categoryName != null
      ? '${s.billTitle} · ${entry.categoryName}'
      : entry.categoryName ?? kindLabel(s, entry);

  static String kindLabel(AppLocalizations s, Entry entry) =>
      switch (entry.kind) {
        'debt' => s.debtPayable,
        'receivable' => s.debtReceivable,
        'debt_payment' => s.debtHistory,
        'bill_payment' => s.billTitle,
        'transfer' => s.walletTransfer,
        'adjustment' => s.walletAdjustment,
        'opening' => s.walletOpeningBalance,
        'income' => s.catalogIncome,
        'expense' => s.catalogExpense,
        _ => s.walletMovement,
      };

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final now = businessToday(ref);
    final filter = (
      month: from == null ? month ?? dayKey(now).substring(0, 7) : null,
      from: from,
      to: to,
      query: query,
      kind: type?.name,
      category: category?.id,
      wallet: wallet?.id,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(s.trxTitle),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 600 &&
              MediaQuery.textScalerOf(context).scale(16) < 24)
            TextButton.icon(
              onPressed: () => edit(),
              icon: Icon(CakarIcons.resolve('plus')),
              label: Text(s.trxNew),
            )
          else
            IconButton.filledTonal(
              tooltip: s.trxNew,
              onPressed: () => edit(),
              icon: Icon(CakarIcons.resolve('plus')),
            ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    alignment: Alignment.centerLeft,
                  ),
                  icon: Icon(CakarIcons.resolve('calendar-range')),
                  label: Text(
                    from == null
                        ? MaterialLocalizations.of(context).formatMonthYear(
                            DateTime.parse('${filter.month}-01'),
                          )
                        : from == to
                        ? from!
                        : '$from – $to',
                  ),
                  onPressed: () async {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(1),
                      lastDate: now,
                      currentDate: now,
                    );
                    if (range != null && mounted) {
                      setState(() {
                        from = dayKey(range.start);
                        to = dayKey(range.end);
                      });
                    }
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: search,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: s.trxSearch,
                  counterText: '',
                  prefixIcon: Icon(CakarIcons.resolve('search')),
                  suffixIcon: IconButton(
                    tooltip: s.trxClear,
                    icon: Icon(CakarIcons.resolve('x')),
                    onPressed: clearFilters,
                  ),
                ),
                onChanged: (v) {
                  debounce?.cancel();
                  debounce = Timer(
                    const Duration(milliseconds: 300),
                    () => setState(() => query = v.trim()),
                  );
                },
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 8,
                children: [
                  ActionChip(
                    label: Text(s.trxToday),
                    onPressed: () => setState(() => from = to = dayKey(now)),
                  ),
                  for (final option in [
                    CatalogKind.expense,
                    CatalogKind.income,
                  ])
                    ChoiceChip(
                      avatar: Icon(CakarIcons.resolve(option.symbol)),
                      label: Text(option.label(s)),
                      selected: type == option,
                      onSelected: (v) => setState(() {
                        type = v ? option : null;
                        category = null;
                      }),
                    ),
                  ActionChip(
                    avatar: Icon(CakarIcons.resolve('wallet')),
                    label: Text(wallet?.name ?? s.trxWallet),
                    onPressed: () async {
                      final next = await pickWallet(
                        context,
                        includeArchived: true,
                      );
                      if (next != null && mounted) {
                        setState(() => wallet = next);
                      }
                    },
                  ),
                  ActionChip(
                    avatar: Icon(CakarIcons.resolve('tag')),
                    label: Text(category?.name ?? s.trxCategory),
                    onPressed: () async {
                      final next = await pickCatalog(
                        context,
                        type ?? CatalogKind.expense,
                      );
                      if (next != null && mounted) {
                        setState(() {
                          category = next;
                          type = next.kind;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: _HistoryList(
                key: ValueKey((filter, generation)),
                filter: filter,
                open: detail,
                clearFilters: clearFilters,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends ConsumerStatefulWidget {
  const _HistoryList({
    required super.key,
    required this.filter,
    required this.open,
    required this.clearFilters,
  });
  final HistoryFilter filter;
  final ValueChanged<Entry> open;
  final VoidCallback clearFilters;
  @override
  ConsumerState<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends ConsumerState<_HistoryList> {
  final cursors = <String?>[null];

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final rows = <String, Entry>{};
    HistoryPage? first;
    Widget? footer;
    String? next;
    for (final cursor in cursors) {
      final provider = historyProvider((filter: widget.filter, cursor: cursor));
      final value = ref.watch(provider);
      if (value.hasError) {
        final message = connectionMessage(value.error, s);
        footer = Center(
          child: TextButton.icon(
            onPressed: () => ref.invalidate(provider),
            icon: Icon(CakarIcons.resolve('refresh-cw')),
            label: Semantics(
              liveRegion: true,
              child: Text(message ?? '${s.trxLoadFailed} ${s.retryIdentity}'),
            ),
          ),
        );
        if (first == null) return footer;
        break;
      }
      if (!value.hasValue) {
        if (first == null) return CollectionLoading(label: s.trxLoad);
        footer = const Center(child: CircularProgressIndicator());
        break;
      }
      final page = value.requireValue;
      first ??= page;
      for (final row in page.items) {
        rows[row.id] = row;
      }
      next = page.next;
      if (next == null) break;
    }
    final entries = rows.values.toList(growable: false);
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => cursors.removeRange(1, cursors.length));
        ref.invalidate(historyProvider);
        try {
          await ref.read(
            historyProvider((filter: widget.filter, cursor: null)).future,
          );
        } catch (_) {
          /* Inline retry */
        }
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        itemCount: entries.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    s.trxManualTotals,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                CakarMetricPair(
                  first: (s.catalogIncome, first!.income),
                  second: (s.catalogExpense, first.expense),
                  cashFlow: true,
                ),
              ],
            );
          }
          if (index > entries.length) {
            if (footer != null) return footer;
            if (entries.isEmpty) {
              final filter = widget.filter;
              if (filter.query.isNotEmpty ||
                  filter.category != null ||
                  filter.wallet != null ||
                  filter.kind != null) {
                return CakarContentState(
                  icon: 'search',
                  message: s.catalogNoResults,
                  action: TextButton.icon(
                    onPressed: widget.clearFilters,
                    icon: Icon(CakarIcons.resolve('x')),
                    label: Text(s.trxClear),
                  ),
                );
              }
              return CakarContentState(icon: 'list', message: s.trxEmpty);
            }
            if (next == null) return const SizedBox.shrink();
            return TextButton(
              onPressed: () {
                if (!cursors.contains(next)) setState(() => cursors.add(next));
              },
              child: Text(s.catalogMore),
            );
          }
          final entry = entries[index - 1];
          final icon =
              entry.icon ??
              switch (entry.kind) {
                'transfer' => 'arrow-left-right',
                'adjustment' => 'sliders-horizontal',
                'opening' => 'wallet',
                'bill_payment' => 'calendar-check',
                'debt' || 'receivable' || 'debt_payment' => 'hand-coins',
                _ => 'tag',
              };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (index == 1 || entry.day != entries[index - 2].day)
                Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 8),
                  child: Text(
                    MaterialLocalizations.of(context)
                        .formatMediumDate(DateTime.parse(entry.day)),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              Material(
                color: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: index == 1 || entry.day != entries[index - 2].day
                        ? const Radius.circular(16)
                        : Radius.zero,
                    bottom:
                        index == entries.length ||
                            entry.day != entries[index].day
                        ? const Radius.circular(16)
                        : Radius.zero,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    if (index > 1 && entry.day == entries[index - 2].day)
                      const Divider(indent: 12, endIndent: 12),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      key: ValueKey(entry.id),
                      leading: CakarIconTile(
                        CakarIcons.resolve(
                          icon,
                          fallback: CakarIconFallback.category,
                        ),
                      ),
                      title: Text(_HistoryScreenState.label(s, entry)),
                      subtitle: Text(
                        [
                          entry.walletName,
                          entry.merchantName,
                          entry.note,
                        ].whereType<String>().join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .38,
                        ),
                        child: Text(
                          BalanceVisibility.amount(context, entry.amount),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: switch (entry.kind) {
                                  'income' => Theme.of(
                                    context,
                                  ).colorScheme.secondary,
                                  'expense' => Theme.of(
                                    context,
                                  ).colorScheme.error,
                                  _ => Theme.of(context).colorScheme.onSurface,
                                },
                              ),
                        ),
                      ),
                      onTap: () => widget.open(entry),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
