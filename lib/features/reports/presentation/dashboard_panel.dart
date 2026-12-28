import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/presentation/bill_screen.dart';
import '../../bills/presentation/bill_view_model.dart';
import '../../settings/presentation/appearance_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import 'dashboard_view_model.dart';

class DashboardPanel extends ConsumerStatefulWidget {
  const DashboardPanel({this.header, super.key});

  final Widget? header;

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
    final sections = <Widget>[
      ?widget.header,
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
            onPressed: result.isLoading ? null : () => ref.invalidate(provider),
          ),
        ],
      ),
      ...result.when(
        skipLoadingOnRefresh: false,
        loading: () => [
          CakarCard(child: CakarCardLoading(label: s.authLoading)),
        ],
        error: (_, _) => [
          CakarContentState(
            icon: 'refresh-cw',
            message: s.reportUnavailable,
            action: TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(s.retryIdentity),
            ),
          ),
          if (selected != null)
            TextButton(
              onPressed: () => setState(() => selected = null),
              child: Text(s.reportCurrentMonth),
            ),
        ],
        data: (row) => [
          OutlinedButton.icon(
            icon: Icon(CakarIcons.resolve('calendar-days')),
            onPressed: () => pick(row.month),
            label: Text('${s.reportSelectedMonth} · ${row.month}'),
          ),
          if (selected != null)
            TextButton(
              onPressed: () => setState(() => selected = null),
              child: Text(s.reportCurrentMonth),
            ),
          _BalanceHero(
            balance: row.cash,
            asOf: row.asOf,
            income: row.income,
            expense: row.expense,
          ),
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
          if (GoRouter.maybeOf(context) case final router?)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (icon, label, location) in [
                  ('wallet', s.walletsTitle, '/wallets'),
                  ('hand-coins', s.debtTitle, '/debts'),
                  ('chart-pie', s.reportsTitle, '/reports?month=${row.month}'),
                ])
                  OutlinedButton.icon(
                    icon: Icon(CakarIcons.resolve(icon)),
                    onPressed: () async {
                      await router.push(location);
                      if (mounted) ref.invalidate(dashboardProvider);
                    },
                    label: Text(label),
                  ),
              ],
            ),
          if (GoRouter.maybeOf(context) != null) ...[
            const _WalletPreview(),
            _BillPreview(row.currentMonth),
          ],
          _DashboardSection(s.debtTitle, [
            _Amount(s.debtPayable, row.payable),
            _Amount(s.debtReceivable, row.receivable),
          ]),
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
                onPressed: () => router.go('/transactions'),
                child: Text(s.trxTitle),
              ),
          ]),
        ],
      ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) => sections[index],
    );
  }
}

class _WalletPreview extends ConsumerWidget {
  const _WalletPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final provider = walletListProvider((includeArchived: false, page: 1));
    return _DashboardSection(s.walletsTitle, [
      ...ref
          .watch(provider)
          .when(
            loading: () => [CakarCardLoading(label: s.walletLoading)],
            error: (_, _) => [
              Text(s.walletLoadFailed),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ],
            data: (page) => [
              if (page.wallets.isEmpty) Text(s.walletEmpty),
              for (final wallet in page.wallets.take(2))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(CakarIcons.resolve('wallet')),
                  title: Text(wallet.name),
                  subtitle: Text(
                    BalanceVisibility.amount(context, wallet.balance),
                  ),
                  trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                  onTap: () => context.push('/wallets?open=${wallet.id}'),
                ),
            ],
          ),
      TextButton(
        onPressed: () => context.push('/wallets'),
        child: Text(s.reportAllWallets),
      ),
    ]);
  }
}

class _BillPreview extends ConsumerWidget {
  const _BillPreview(this.month);

  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final provider = checklistProvider((
      month: month,
      arrears: false,
      template: null,
      page: 1,
    ));
    return _DashboardSection('${s.billTitle} · $month', [
      ...ref
          .watch(provider)
          .when(
            loading: () => [CakarCardLoading(label: s.billTitle)],
            error: (_, _) => [
              Text(s.reportUnavailable),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ],
            data: (page) => [
              _Amount(s.billLeft, page.remaining),
              if (page.unknown > 0) Text('${s.billUnknown} ${page.unknown}'),
              if (page.items.isEmpty) Text(s.billEmpty),
              for (final item in page.items.take(2))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(CakarIcons.resolve('calendar-check')),
                  title: Text(item.name),
                  subtitle: Text(
                    '${billStatus(s, item)} · ${billAmount(context, s, item)}',
                  ),
                  onTap: () => context.push('/reminder/bill/${item.id}'),
                ),
            ],
          ),
      TextButton(
        onPressed: () => context.go('/bills'),
        child: Text(s.billTitle),
      ),
    ]);
  }
}

class _BalanceHero extends ConsumerWidget {
  const _BalanceHero({
    required this.balance,
    required this.asOf,
    required this.income,
    required this.expense,
  });

  final String balance, asOf, income, expense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final typography = Theme.of(context).textTheme;
    final appearance = ref.watch(appearanceProvider).asData?.value;
    final hidden = BalanceVisibility.isHidden(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF222B2A),
        border: Border.all(color: const Color(0xFF3A4C48)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle(
          style: typography.bodyMedium!.copyWith(
            color: const Color(0xFFECF7F3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(child: Text(s.reportCurrentCash)),
                  if (appearance != null)
                    IconButton(
                      tooltip: hidden
                          ? s.reportShowBalance
                          : s.reportHideBalance,
                      color: const Color(0xFF43D1AC),
                      icon: Icon(
                        CakarIcons.resolve(hidden ? 'eye-off' : 'eye'),
                      ),
                      onPressed: () async {
                        try {
                          await ref.read(appearanceProvider.notifier).save((
                            locale: appearance.locale,
                            theme: appearance.theme,
                            hide: !hidden,
                          ));
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.settingsFailed)),
                            );
                          }
                        }
                      },
                    ),
                ],
              ),
              Text(
                BalanceVisibility.amount(context, balance),
                style: typography.displaySmall!.copyWith(
                  color: const Color(0xFFFFFFFF),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text('$asOf · ${s.reportArchivedIncluded}'),
              const Divider(color: Color(0xFF3A4C48)),
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  for (final (label, amount, color) in [
                    (s.catalogIncome, income, const Color(0xFF75E2B0)),
                    (s.catalogExpense, expense, const Color(0xFFFFB1B2)),
                  ])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label),
                        Text(
                          BalanceVisibility.amount(context, amount),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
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
  Widget build(BuildContext context) => CakarCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ...children,
      ],
    ),
  );
}
