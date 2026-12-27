import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/presentation/transaction_form.dart';
import 'dashboard_view_model.dart';

class DashboardPanel extends ConsumerStatefulWidget {
  const DashboardPanel({super.key});

  @override
  ConsumerState<DashboardPanel> createState() => _DashboardPanelState();
}

class _DashboardPanelState extends ConsumerState<DashboardPanel> {
  String? selected;

  Future<void> pick(String period) async {
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime.parse('$period-01'),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && day != null) {
      setState(() => selected = dayKey(day).substring(0, 7));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final provider = dashboardProvider(selected);
    final result = ref.watch(provider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.reportDashboard,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton(
              tooltip: s.retryIdentity,
              icon: Icon(CakarIcons.resolve('refresh-cw')),
              onPressed: result.isLoading
                  ? null
                  : () => ref.invalidate(provider),
            ),
          ],
        ),
        ...result.when(
          skipLoadingOnRefresh: false,
          loading: () => [
            LinearProgressIndicator(semanticsLabel: s.authLoading),
          ],
          error: (_, _) => [
            Semantics(liveRegion: true, child: Text(s.reportUnavailable)),
            TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(s.retryIdentity),
            ),
            if (selected != null)
              TextButton(
                onPressed: () => setState(() => selected = null),
                child: Text(s.reportCurrentMonth),
              ),
          ],
          data: (row) => [
            _DashboardSection(s.reportCurrentCash, [
              Text(row.asOf),
              Text(
                BalanceVisibility.amount(context, row.cash),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(s.reportArchivedIncluded),
            ]),
            _DashboardSection(s.reportAvailable, [
              Text(
                '${row.currentMonth} · ${BalanceVisibility.amount(context, row.available)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              _Amount(s.billLeft, row.obligations),
              if (row.estimated > 0) Text('${s.billEstimate} ${row.estimated}'),
              if (row.unknown > 0) Text('${s.billUnknown} ${row.unknown}'),
              _Amount(s.billArrears, row.arrears),
              if (row.arrearsUnknown > 0)
                Text('${s.reportArrearsUnknown} ${row.arrearsUnknown}'),
            ]),
            _DashboardSection(s.debtTitle, [
              _Amount(s.debtPayable, row.payable),
              _Amount(s.debtReceivable, row.receivable),
            ]),
            _DashboardSection(s.reportSelectedMonth, [
              OutlinedButton.icon(
                icon: Icon(CakarIcons.resolve('calendar-days')),
                onPressed: () => pick(row.month),
                label: Text(row.month),
              ),
              if (selected != null)
                TextButton(
                  onPressed: () => setState(() => selected = null),
                  child: Text(s.reportCurrentMonth),
                ),
              _Amount(s.catalogIncome, row.income),
              _Amount(s.catalogExpense, row.expense),
            ]),
            if (GoRouter.maybeOf(context) case final router?)
              OutlinedButton.icon(
                icon: Icon(CakarIcons.resolve('chart-pie')),
                onPressed: () => router.push('/reports?month=${row.month}'),
                label: Text(s.reportsTitle),
              ),
            _DashboardSection(s.reportRecent, [
              if (row.recent.isEmpty) Text(s.trxEmpty),
              for (final item in row.recent)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(CakarIcons.resolve(item.icon ?? 'receipt')),
                  title: Text(
                    item.merchantName ??
                        item.categoryName ??
                        item.walletName ??
                        s.walletMovement,
                  ),
                  subtitle: Text(
                    '${item.day} · ${BalanceVisibility.amount(context, item.amount)}',
                  ),
                ),
              if (GoRouter.maybeOf(context) case final router?)
                TextButton(
                  onPressed: () async {
                    await router.push('/transactions');
                    if (mounted) ref.invalidate(dashboardProvider);
                  },
                  child: Text(s.trxTitle),
                ),
            ]),
          ],
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.amount);
  final String label, amount;

  @override
  Widget build(BuildContext context) =>
      Text('$label · ${BalanceVisibility.amount(context, amount)}');
}

class _DashboardSection extends StatelessWidget {
  const _DashboardSection(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      const Divider(),
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      ...children,
    ],
  );
}
