import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/connection_message.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/cakar_status_pill.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/history_screen.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/report_repository.dart';
import 'dashboard_view_model.dart';
import 'obligation_breakdown.dart';
import 'report_view_model.dart';

enum _View { overview, categories, trend, cash }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsState();
}

class _ReportsState extends ConsumerState<ReportsScreen> {
  late String? month = widget.month;
  _View view = _View.overview;
  Wallet? wallet;
  final tabKeys = {for (final item in _View.values) item: GlobalKey()};

  void selectView(_View destination, {String? period}) {
    setState(() {
      view = destination;
      if (period != null) month = period;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tab = tabKeys[destination]?.currentContext;
      if (mounted && tab != null && view == destination) {
        Scrollable.ensureVisible(tab, alignment: .5);
      }
    });
  }

  Future<void> pick() async {
    final date = await showDatePicker(
      context: context,
      initialDate: month == null
          ? businessToday(ref)
          : DateTime.parse('$month-01'),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && date != null) {
      setState(() => month = dayKey(date).substring(0, 7));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.reportsTitle)),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 8,
                children: [
                  for (final item in _View.values)
                    ChoiceChip(
                      key: tabKeys[item],
                      label: Text(switch (item) {
                        _View.overview => s.reportDashboard,
                        _View.categories => s.reportCategories,
                        _View.trend => s.reportTrend,
                        _View.cash => s.reportReconciliation,
                      }),
                      selected: item == view,
                      onSelected: (_) => selectView(item),
                    ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: pick,
                  icon: Icon(CakarIcons.resolve('calendar-days')),
                  label: Text(month ?? s.reportCurrentMonth),
                ),
                if (view == _View.cash)
                  OutlinedButton.icon(
                    icon: Icon(CakarIcons.resolve('wallet')),
                    label: Text(wallet?.name ?? s.reportAllWallets),
                    onPressed: () async {
                      final picked = await pickWallet(
                        context,
                        includeArchived: true,
                      );
                      if (mounted && picked != null) {
                        setState(() => wallet = picked);
                      }
                    },
                  ),
                if (view == _View.cash && wallet != null)
                  IconButton(
                    tooltip: s.reportAllWallets,
                    icon: Icon(CakarIcons.resolve('x')),
                    onPressed: () => setState(() => wallet = null),
                  ),
              ],
            ),
            Expanded(
              key: ValueKey((view, month)),
              child: switch (view) {
                _View.overview => _overview(s),
                _View.categories => _categories(s),
                _View.trend => _trend(s),
                _View.cash => _cash(s),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _history(AppLocalizations s, String period, {Wallet? selected}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(CakarIcons.resolve('list')),
      title: Text(s.trxTitle),
      subtitle: Text([period, if (selected != null) selected.name].join(' · ')),
      trailing: Icon(CakarIcons.resolve('arrow-up-right')),
      onTap: () async {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                HistoryScreen(initialMonth: period, initialWallet: selected),
          ),
        );
        if (!mounted) return;
        // A correction can move a transaction to a different period or wallet.
        ref.invalidate(dashboardProvider);
        ref.invalidate(reconciliationProvider);
        ref.invalidate(summaryReportProvider);
        ref.invalidate(trendReportProvider);
        ref.invalidate(categoriesReportProvider);
      },
    );
  }

  Widget _overview(AppLocalizations s) {
    final provider = dashboardProvider(month);
    return ref
        .watch(provider)
        .when(
          loading: () => CollectionLoading(label: s.reportDashboard),
          error: (error, _) => _Retry(error, () => ref.invalidate(provider)),
          data: (row) => ListView(
            // Do not start the trend request while its preview is off screen.
            scrollCacheExtent: const ScrollCacheExtent.pixels(0),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${s.reportSelectedPeriod} · ${row.month}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              CakarMetricPair(
                first: (s.catalogIncome, row.income),
                second: (s.catalogExpense, row.expense),
                cashFlow: true,
              ),
              const SizedBox(height: 12),
              CakarBalancePanel(
                label: s.reportCurrentCash,
                amount: row.cash,
                caption: '${row.asOf} · ${s.reportArchivedIncluded}',
              ),
              const SizedBox(height: 12),
              CakarCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _money(s.reportAvailable, row.available),
                    Text('${s.reportCurrentMonth} · ${row.currentMonth}'),
                    ObligationBreakdown(row),
                    _history(s, row.month),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!BalanceVisibility.isHidden(context)) _TrendPreview(month),
              CakarCard(
                child: Column(
                  children: [
                    _reportLink(s.reportTrend, 'arrow-up-right', _View.trend),
                    _reportLink(
                      s.reportCategories,
                      'chart-pie',
                      _View.categories,
                    ),
                    _reportLink(
                      s.reportReconciliation,
                      'clipboard-list',
                      _View.cash,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
  }

  Widget _categories(AppLocalizations s) {
    final provider = categoriesReportProvider((
      month: month,
      category: null,
      page: 1,
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => CollectionLoading(label: s.reportCategories),
          error: (error, _) => _Retry(error, () => ref.invalidate(provider)),
          data: (group) {
            final total = group.totals.fold(
              BigInt.zero,
              (sum, row) => sum + BigInt.parse(row.amount),
            );
            final scale = total == BigInt.zero
                ? BigInt.zero
                : largestMagnitude([
                    total.toString(),
                    ...group.totals.map((e) => e.amount),
                  ]);
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: group.totals.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.month,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '${s.catalogExpense} · ${BalanceVisibility.amount(context, total.toString())}',
                        ),
                        if (total == BigInt.zero &&
                            !BalanceVisibility.isHidden(context))
                          Text(s.reportNoExpense),
                      ],
                    ),
                  );
                }
                final row = group.totals[i - 1];
                final percentage = total == BigInt.zero
                    ? BigInt.zero
                    : (BigInt.parse(row.amount) * BigInt.from(1000)) ~/ total;
                final absolute = percentage.abs();
                final percent =
                    '${percentage.isNegative ? '-' : ''}${absolute ~/ BigInt.from(10)}.${absolute % BigInt.from(10)}';
                return Card(
                  child: ListTile(
                    leading: CakarIconTile(CakarIcons.resolve(row.icon)),
                    title: Text(row.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          '${BalanceVisibility.amount(context, row.amount)}${BalanceVisibility.isHidden(context) ? '' : ' · $percent%'}',
                        ),
                        _Bar(row.amount, scale, expense: true),
                      ],
                    ),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _CategoryDetail(row, group.month),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
  }

  Widget _trend(AppLocalizations s) {
    final provider = trendReportProvider(month);
    return ref
        .watch(provider)
        .when(
          loading: () => CollectionLoading(label: s.reportTrend),
          error: (error, _) => _Retry(error, () => ref.invalidate(provider)),
          data: (items) {
            if (items.isEmpty) {
              return _ReportState(icon: 'inbox', message: s.reportNoTrend);
            }
            final scale = largestMagnitude(
              items.expand((r) => [r.income, r.expense]),
            );
            final showChart =
                items.length > 1 &&
                scale > BigInt.zero &&
                !BalanceVisibility.isHidden(context);
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length + (showChart ? 1 : 0),
              itemBuilder: (context, i) {
                if (showChart && i == 0) return _TrendChart(items, scale);
                final row = items[showChart ? i - 1 : i];
                return Card(
                  child: ListTile(
                    onTap: () => selectView(_View.overview, period: row.month),
                    title: Text(row.month),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          '${s.catalogIncome} · ${BalanceVisibility.amount(context, row.income)}',
                        ),
                        _Bar(row.income, scale),
                        Text(
                          '${s.catalogExpense} · ${BalanceVisibility.amount(context, row.expense)}',
                        ),
                        _Bar(row.expense, scale, expense: true),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
  }

  Widget _cash(AppLocalizations s) {
    final provider = reconciliationProvider((month: month, wallet: wallet?.id));
    final row = ref.watch(provider);
    return row.when(
      loading: () => CollectionLoading(label: s.reportReconciliation),
      error: (error, _) => _Retry(error, () => ref.invalidate(provider)),
      data: (data) {
        final balanced = BigInt.parse(data.difference) == BigInt.zero;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(data.month, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CakarStatusPill(
                balanced ? s.reportBalanced : s.reportDiscrepancy,
                tone: balanced
                    ? CakarStatusTone.positive
                    : CakarStatusTone.warning,
              ),
            ),
            _money(s.reportStartCash, data.opening),
            _money(s.reportClosingCash, data.closing),
            _money(s.reportCashChange, data.change),
            const Divider(),
            _money(s.catalogIncome, data.income),
            _money(s.catalogExpense, data.expense),
            if (wallet == null) _netIncome(s, data.month),
            _money(s.reportPrincipal, data.principal),
            _money(s.reportOpeningMovement, data.openingMovements),
            _money(s.walletAdjustment, data.adjustment),
            _money(s.walletTransfer, data.transfer),
            const Divider(),
            _money(s.reportDifference, data.difference),
            _history(s, data.month, selected: wallet),
          ],
        );
      },
    );
  }

  Widget _netIncome(AppLocalizations s, String period) {
    // Pin the separate summary request to the statement, even across midnight.
    final provider = summaryReportProvider(period);
    final summary = ref.watch(provider);
    if (summary.isLoading) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(s.reportNet),
        subtitle: LinearProgressIndicator(semanticsLabel: s.reportNet),
      );
    }
    final total = summary.asData?.value;
    if (total == null || total.month != period) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(s.reportNet),
        subtitle: Semantics(liveRegion: true, child: Text(s.reportLoadError)),
        trailing: IconButton(
          tooltip: s.retryIdentity,
          icon: Icon(CakarIcons.resolve('refresh-cw')),
          onPressed: () => ref.invalidate(provider),
        ),
      );
    }
    return _money(s.reportNet, total.net);
  }

  Widget _money(String label, String value) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(BalanceVisibility.amount(context, value)),
  );

  Widget _reportLink(String label, String icon, _View destination) => ListTile(
    leading: CakarIconTile(CakarIcons.resolve(icon)),
    title: Text(label),
    trailing: Icon(CakarIcons.resolve('arrow-up-right')),
    onTap: () => selectView(destination),
  );
}

class _CategoryDetail extends ConsumerStatefulWidget {
  const _CategoryDetail(this.category, this.month);
  final CategoryTotal category;
  final String month;

  @override
  ConsumerState<_CategoryDetail> createState() => _CategoryDetailState();
}

class _CategoryDetailState extends ConsumerState<_CategoryDetail> {
  int page = 1;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final provider = categoriesReportProvider((
      month: widget.month,
      category: widget.category.id,
      page: page,
    ));
    return Scaffold(
      appBar: AppBar(title: Text(s.reportsTitle)),
      body: SafeArea(
        child: ref
            .watch(provider)
            .when(
              loading: () => CollectionLoading(label: widget.category.name),
              error: (error, _) =>
                  _Retry(error, () => ref.invalidate(provider)),
              data: (data) => ListView.builder(
                key: ValueKey(page),
                padding: const EdgeInsets.all(16),
                itemCount: data.postings.length + 2,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            widget.category.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        Text(
                          '${widget.month} · ${s.catalogExpense} ${BalanceVisibility.amount(context, data.totals.firstOrNull?.amount ?? '0')}',
                        ),
                      ],
                    );
                  }
                  if (i > data.postings.length) {
                    return Wrap(
                      children: [
                        if (data.postings.isEmpty) Text(s.trxEmpty),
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
                    );
                  }
                  final row = data.postings[i - 1];
                  return ListTile(
                    key: ValueKey(row.id),
                    title: Text(BalanceVisibility.amount(context, row.amount)),
                    subtitle: Text(
                      row.reversal
                          ? '${row.date} · ${s.walletReversal}'
                          : row.date,
                    ),
                  );
                },
              ),
            ),
      ),
    );
  }
}

class _TrendPreview extends ConsumerStatefulWidget {
  const _TrendPreview(this.month);
  final String? month;

  @override
  ConsumerState<_TrendPreview> createState() => _TrendPreviewState();
}

class _TrendPreviewState extends ConsumerState<_TrendPreview>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = AppLocalizations.of(context)!;
    final provider = trendReportProvider(widget.month);
    return ref
        .watch(provider)
        .when(
          loading: () => LinearProgressIndicator(semanticsLabel: s.reportTrend),
          error: (error, _) => _Retry(error, () => ref.invalidate(provider)),
          data: (items) {
            if (items.isEmpty) return Text(s.reportNoTrend);
            final sorted = [...items]
              ..sort((a, b) => b.month.compareTo(a.month));
            final recent = sorted.take(3).toList();
            final scale = largestMagnitude(
              recent.expand((r) => [r.income, r.expense]),
            );
            if (scale == BigInt.zero) return const SizedBox.shrink();
            final summary = recent.reversed
                .map(
                  (r) =>
                      '${r.month} · ${s.catalogIncome} ${BalanceVisibility.amount(context, r.income)} · ${s.catalogExpense} ${BalanceVisibility.amount(context, r.expense)}',
                )
                .join('\n');
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                label: summary,
                child: _TrendChart(recent, scale, preview: true),
              ),
            );
          },
        );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart(this.items, this.scale, {this.preview = false});
  final bool preview;
  final List<ReportTotals> items;
  final BigInt scale;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final s = AppLocalizations.of(context)!;
    final income = CakarStatusTone.positive.foreground(colors);
    final expense = CakarStatusTone.negative.foreground(colors);
    final sorted = [...items]..sort((a, b) => a.month.compareTo(b.month));
    Widget bar(String value, Color color) => Container(
      width: 15,
      height: 88 * barFraction(value, scale),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
    return ExcludeSemantics(
      child: CakarCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (preview)
              Text(
                s.reportTrend,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final (name, color) in [
                  (s.catalogIncome, income),
                  (s.catalogExpense, expense),
                ])
                  Text(
                    name,
                    style: Theme.of(context).textTheme.labelLarge!
                        .copyWith(color: color),
                  ),
              ],
            ),
            LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: box.maxWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in sorted)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 88,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  spacing: 5,
                                  children: [
                                    bar(item.income, income),
                                    bar(item.expense, expense),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preview
                                    ? s.trendMonth(
                                        DateTime.parse('${item.month}-01'),
                                      )
                                    : MaterialLocalizations.of(context)
                                          .formatMonthYear(
                                            DateTime.parse('${item.month}-01'),
                                          ),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.amount, this.scale, {this.expense = false});
  final String amount;
  final BigInt scale;
  final bool expense;

  @override
  Widget build(BuildContext context) => BalanceVisibility.isHidden(context)
      ? const SizedBox.shrink()
      : ExcludeSemantics(
          child: LinearProgressIndicator(
            value: barFraction(amount, scale),
            backgroundColor: Theme.of(context).colorScheme.outlineVariant,
            color:
                (expense ? CakarStatusTone.negative : CakarStatusTone.positive)
                    .foreground(Theme.of(context).colorScheme),
          ),
        );
}

class _Retry extends StatelessWidget {
  const _Retry(this.error, this.retry);
  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return _ReportState(
      icon: 'refresh-cw',
      message: connectionMessage(error, s) ?? s.reportLoadError,
      action: TextButton(onPressed: retry, child: Text(s.retryIdentity)),
    );
  }
}

class _ReportState extends StatelessWidget {
  const _ReportState({required this.icon, required this.message, this.action});

  final String icon, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [CakarContentState(icon: icon, message: message, action: action)],
  );
}
