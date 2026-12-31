import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/connection_message.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/cakar_status_pill.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/presentation/bill_screen.dart';
import '../../bills/presentation/bill_view_model.dart';
import '../../settings/presentation/appearance_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../data/dashboard_repository.dart';
import 'dashboard_view_model.dart';
import 'obligation_breakdown.dart';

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
      ...result.when(
        skipLoadingOnRefresh: false,
        loading: () => [
          CakarCard(child: CakarCardLoading(label: s.authLoading)),
        ],
        error: (error, _) => [
          CakarContentState(
            icon: 'refresh-cw',
            message: connectionMessage(error, s) ?? s.reportUnavailable,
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    alignment: Alignment.centerLeft,
                  ),
                  icon: Icon(CakarIcons.resolve('calendar-days')),
                  onPressed: () => pick(row.month),
                  label: Text(
                    MaterialLocalizations.of(context)
                        .formatMonthYear(DateTime.parse('${row.month}-01')),
                  ),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context)
                    .refreshIndicatorSemanticLabel,
                icon: Icon(CakarIcons.resolve('refresh-cw')),
                onPressed: () => ref.invalidate(provider),
              ),
            ],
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
          _AvailableBalanceCard(
            row: row,
            onOpenReports: GoRouter.maybeOf(context) == null
                ? null
                : () async {
                    await GoRouter.of(context)
                        .push('/reports?month=${row.month}');
                    if (mounted) ref.invalidate(dashboardProvider);
                  },
          ),
          if (GoRouter.maybeOf(context) case final router?)
            _DashboardTiles(
              spacing: 8,
              children: [
                for (final (icon, label, location) in [
                  ('wallet', s.walletsTitle, '/wallets'),
                  ('hand-coins', s.debtTitle, '/debts'),
                  ('chart-pie', s.reportsTitle, '/reports?month=${row.month}'),
                ])
                  _ShortcutTile(
                    icon: icon,
                    label: label,
                    onTap: () async {
                      await router.push(location);
                      if (mounted) ref.invalidate(dashboardProvider);
                    },
                  ),
              ],
            ),
          if (GoRouter.maybeOf(context) != null) ...[
            const _WalletPreview(),
            _BillPreview(row.currentMonth),
          ],
          _DashboardSection(s.debtTitle, [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                for (final (label, amount) in [
                  (s.debtPayable, row.payable),
                  (s.debtReceivable, row.receivable),
                ])
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        Text(
                          BalanceVisibility.amount(context, amount),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (GoRouter.maybeOf(context) case final router?)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    await router.push('/debts');
                    if (mounted) ref.invalidate(dashboardProvider);
                  },
                  icon: Icon(CakarIcons.resolve('arrow-up-right'), size: 16),
                  label: Text(s.debtTitle),
                ),
              ),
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
      padding: EdgeInsets.fromLTRB(16, widget.header == null ? 16 : 0, 16, 16),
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
            error: (error, _) => [
              Text(connectionMessage(error, s) ?? s.walletLoadFailed),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ],
            data: (page) => [
              if (page.wallets.isEmpty) Text(s.walletEmpty),
              if (page.wallets.isNotEmpty)
                _DashboardTiles(
                  spacing: 10,
                  children: [
                    for (final wallet in page.wallets.take(2))
                      _WalletMiniCard(
                        name: wallet.name,
                        balance: BalanceVisibility.amount(
                          context,
                          wallet.balance,
                        ),
                        onTap: () => context.push('/wallets?open=${wallet.id}'),
                      ),
                  ],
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
            error: (error, _) => [
              Text(connectionMessage(error, s) ?? s.reportUnavailable),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ],
            data: (page) {
              final known = page.items.where((i) => i.target != null).toList();
              final paidCount = known.where((i) => i.status == 'paid').length;
              final progress = known.isEmpty ? 0.0 : paidCount / known.length;
              return [
                // Never infer a monthly completion ratio from a partial page.
                if (!page.more &&
                    known.isNotEmpty &&
                    known.length == page.items.length) ...[
                  Row(
                    children: [
                      Expanded(child: _Amount(s.billLeft, page.remaining)),
                      CakarStatusPill(
                        '${s.billPaid} $paidCount/${known.length}',
                        tone: paidCount == known.length
                            ? CakarStatusTone.positive
                            : CakarStatusTone.warning,
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      semanticsLabel: s.billPaid,
                      minHeight: 6,
                    ),
                  ),
                ] else
                  _Amount(s.billLeft, page.remaining),
                if (page.unknown > 0)
                  Text(
                    '${s.billUnknown} ${page.unknown}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (page.items.isEmpty) Text(s.billEmpty),
                for (final item in page.items.take(2))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(CakarIcons.resolve('calendar-check')),
                    title: Text(item.name),
                    subtitle: Text(
                      '${billStatus(s, item)} · ${billAmount(context, s, item)}',
                    ),
                    trailing: Icon(
                      CakarIcons.resolve('arrow-up-right'),
                      size: 16,
                    ),
                    onTap: () => context.push('/reminder/bill/${item.id}'),
                  ),
              ];
            },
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
        gradient: cakarBalanceGradient,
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
            spacing: 4,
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
              const SizedBox(height: 8),
              const Divider(color: Color(0xFF3A4C48)),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  for (final (icon, label, amount, color) in [
                    (
                      'arrow-up-right',
                      s.catalogIncome,
                      income,
                      const Color(0xFF75E2B0),
                    ),
                    (
                      'arrow-down-left',
                      s.catalogExpense,
                      expense,
                      const Color(0xFFFFB1B2),
                    ),
                  ])
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Row(
                            spacing: 4,
                            children: [
                              Icon(
                                CakarIcons.resolve(icon),
                                size: 14,
                                color: color,
                              ),
                              Flexible(child: Text(label)),
                            ],
                          ),
                          Text(
                            BalanceVisibility.amount(context, amount),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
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

class _AvailableBalanceCard extends StatelessWidget {
  const _AvailableBalanceCard({required this.row, this.onOpenReports});

  final Dashboard row;
  final VoidCallback? onOpenReports;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          s.reportAvailable,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        row.currentMonth,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        BalanceVisibility.amount(context, row.available),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (onOpenReports != null)
                  IconButton.outlined(
                    tooltip: s.reportsTitle,
                    onPressed: onOpenReports,
                    icon: Icon(CakarIcons.resolve('chart-pie')),
                  ),
              ],
            ),
            const Divider(),
            ObligationBreakdown(row),
          ],
        ),
      ),
    );
  }
}

class _DashboardTiles extends StatelessWidget {
  const _DashboardTiles({required this.children, required this.spacing});
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(16) >= 24) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: children,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [for (final child in children) Expanded(child: child)],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  Icon(
                    CakarIcons.resolve(icon),
                    size: 20,
                    color: scheme.secondary,
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletMiniCard extends StatelessWidget {
  const _WalletMiniCard({
    required this.name,
    required this.balance,
    required this.onTap,
  });

  final String name, balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Icon(
                        CakarIcons.resolve('wallet'),
                        size: 16,
                        color: scheme.secondary,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      CakarIcons.resolve('arrow-up-right'),
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  balance,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
