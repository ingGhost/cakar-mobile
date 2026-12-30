import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/collection_loading.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_status_pill.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/presentation/bill_screen.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../reports/presentation/dashboard_view_model.dart';
import '../data/debt_repository.dart';
import 'debt_form.dart';
import 'payment_form.dart';
import 'debt_view_model.dart';

String loanLabel(AppLocalizations s, String value) => switch (value) {
  'payable' => s.debtPayable,
  'receivable' => s.debtReceivable,
  'settled' => s.debtSettled,
  'partial' => s.debtPartial,
  'overdue' => s.debtOverdue,
  'unpaid' => s.debtUnpaid,
  _ => s.debtTitle,
};
String loanIcon(String kind) =>
    kind == 'payable' ? 'arrow-down-left' : 'arrow-up-right';

class DebtScreen extends ConsumerStatefulWidget {
  const DebtScreen({super.key});
  @override
  ConsumerState<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends ConsumerState<DebtScreen> {
  String kind = 'payable';
  String? status;
  int page = 1;

  Future<void> open(String id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => DebtDetail(id)),
    );
    if (mounted) ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final provider = loansProvider((kind: kind, status: status, page: page));
    return Scaffold(
      appBar: AppBar(
        title: Text(s.debtTitle),
        actions: [
          IconButton(
            tooltip: s.retryIdentity,
            onPressed: () {
              ref.invalidate(provider);
              ref.invalidate(dashboardProvider);
            },
            icon: Icon(CakarIcons.resolve('refresh-cw')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: Icon(CakarIcons.resolve('plus')),
        label: Text(s.debtAdd),
        onPressed: () async {
          final created = await Navigator.push<Loan>(
            context,
            MaterialPageRoute(builder: (_) => DebtForm(kind)),
          );
          if (created != null && mounted) {
            setState(() {
              kind = created.kind;
              page = 1;
              status = null;
            });
            await open(created.id);
          }
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final k in ['payable', 'receivable'])
                  ChoiceChip(
                    avatar: Icon(CakarIcons.resolve(loanIcon(k))),
                    label: Text(loanLabel(s, k)),
                    selected: k == kind,
                    onSelected: (_) => setState(() {
                      kind = k;
                      page = 1;
                    }),
                  ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 8,
                children: [
                  for (final v in ['unpaid', 'partial', 'settled', 'overdue'])
                    FilterChip(
                      label: Text(loanLabel(s, v)),
                      selected: v == status,
                      onSelected: (on) => setState(() {
                        status = on ? v : null;
                        page = 1;
                      }),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ref
                  .watch(provider)
                  .when(
                    loading: () => CollectionLoading(label: s.debtTitle),
                    error: (_, _) => _Retry(() => ref.invalidate(provider)),
                    data: (list) => ListView.builder(
                      key: ValueKey((kind, status, page)),
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                      itemCount: list.rows.length + 2,
                      itemBuilder: (context, i) {
                        if (i == 0) return const _DebtTotals();
                        if (i > list.rows.length) {
                          return Column(
                            children: [
                              if (list.rows.isEmpty)
                                CakarContentState(
                                  icon: 'hand-coins',
                                  message: s.debtEmpty,
                                ),
                              _Pages(
                                page,
                                list.more,
                                (p) => setState(() => page = p),
                              ),
                            ],
                          );
                        }
                        final loan = list.rows[i - 1];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              CakarIcons.resolve(loanIcon(loan.kind)),
                            ),
                            title: Text(loan.party),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Text(
                                  '${s.debtRemaining} ${BalanceVisibility.amount(context, loan.remaining)}',
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    CakarStatusPill(
                                      loanLabel(s, loan.status),
                                      tone: loan.status == 'settled'
                                          ? CakarStatusTone.positive
                                          : CakarStatusTone.neutral,
                                    ),
                                    if (loan.overdue)
                                      CakarStatusPill(
                                        s.debtOverdue,
                                        tone: CakarStatusTone.warning,
                                      ),
                                    if (loan.due case final due?) Text(due),
                                  ],
                                ),
                              ],
                            ),
                            onTap: () => open(loan.id),
                          ),
                        );
                      },
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DebtTotals extends ConsumerWidget {
  const _DebtTotals();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(dashboardProvider(null)).asData?.value;
    if (totals == null) return const SizedBox.shrink();
    final s = AppLocalizations.of(context)!;
    final theme = Theme.of(context).textTheme;
    return CakarCard(
      child: Wrap(
        spacing: 24,
        runSpacing: 8,
        children: [
          for (final (label, total) in [
            (s.debtPayable, totals.payable),
            (s.debtReceivable, totals.receivable),
          ])
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text('${s.debtRemaining} · $label'),
                Text(
                  BalanceVisibility.amount(context, total),
                  style: theme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry(this.retry);
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      onPressed: retry,
      icon: Icon(CakarIcons.resolve('refresh-cw')),
      label: Text(AppLocalizations.of(context)!.retryIdentity),
    ),
  );
}

class _Pages extends StatelessWidget {
  const _Pages(this.page, this.more, this.go);
  final int page;
  final bool more;
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Wrap(
      children: [
        if (page > 1)
          TextButton(
            onPressed: () => go(page - 1),
            child: Text(s.walletPrevious),
          ),
        if (more)
          TextButton(onPressed: () => go(page + 1), child: Text(s.walletNext)),
      ],
    );
  }
}

class DebtDetail extends ConsumerStatefulWidget {
  const DebtDetail(this.id, {super.key});
  final String id;
  @override
  ConsumerState<DebtDetail> createState() => _DebtDetailState();
}

class _DebtDetailState extends ConsumerState<DebtDetail> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final detail = loanProvider(widget.id);
    final history = paymentsProvider((id: widget.id, page: page));
    return Scaffold(
      appBar: AppBar(
        title: Text(s.debtTitle),
        actions: [
          IconButton(
            tooltip: s.retryIdentity,
            onPressed: () {
              ref.invalidate(detail);
              ref.invalidate(history);
            },
            icon: Icon(CakarIcons.resolve('refresh-cw')),
          ),
        ],
      ),
      body: SafeArea(
        child: ref
            .watch(detail)
            .when(
              loading: () => CollectionLoading(label: s.debtTitle),
              error: (_, _) => _Retry(() => ref.invalidate(detail)),
              data: (loan) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    loan.party,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    [
                      loanLabel(s, loan.kind),
                      loanLabel(s, loan.status),
                      if (loan.overdue) s.debtOverdue,
                    ].join(' · '),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.debtRemaining),
                          Text(
                            BalanceVisibility.amount(context, loan.remaining),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            '${s.debtPrincipal} ${BalanceVisibility.amount(context, loan.principal)}',
                          ),
                          Text(
                            '${s.debtPaid} ${BalanceVisibility.amount(context, loan.paid)}',
                          ),
                          if (loan.due != null)
                            Text('${s.debtDue} ${loan.due}'),
                        ],
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (loan.status != 'settled')
                        FilledButton.icon(
                          onPressed: () => Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PaymentForm(loan),
                            ),
                          ),
                          icon: Icon(CakarIcons.resolve('hand-coins')),
                          label: Text(
                            loan.kind == 'payable' ? s.debtPay : s.debtCollect,
                          ),
                        ),
                      TextButton.icon(
                        onPressed: () => Navigator.push<Loan>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DebtForm(loan.kind, prior: loan),
                          ),
                        ),
                        icon: Icon(CakarIcons.resolve('pencil')),
                        label: Text(s.catalogEdit),
                      ),
                      if (loan.paid == '0')
                        TextButton.icon(
                          onPressed: () async {
                            final removed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PaymentForm(loan, cancelLoan: true),
                              ),
                            );
                            if (context.mounted && removed == true) {
                              Navigator.pop(context);
                            }
                          },
                          icon: Icon(CakarIcons.resolve('undo-2')),
                          label: Text(s.debtCancel),
                        ),
                    ],
                  ),
                  if (loan.note != null) Text(loan.note!),
                  ListTile(
                    leading: Icon(CakarIcons.resolve(loanIcon(loan.kind))),
                    title: Text(
                      loan.origin == 'new' ? s.debtNew : s.debtExisting,
                    ),
                    subtitle: Text(
                      '${loan.date} · ${BalanceVisibility.amount(context, loan.principal)}',
                    ),
                  ),
                  Text(
                    s.debtHistory,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ref
                      .watch(history)
                      .when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => _Retry(() => ref.invalidate(history)),
                        data: (list) => Column(
                          children: [
                            if (list.rows.isEmpty) Text(s.debtNoPayment),
                            for (final item in list.rows)
                              ListTile(
                                leading: Icon(CakarIcons.resolve('coins')),
                                trailing: Icon(
                                  CakarIcons.resolve(
                                    item.billOccurrenceId == null
                                        ? 'pencil'
                                        : 'calendar-check',
                                  ),
                                  semanticLabel: item.billOccurrenceId == null
                                      ? s.catalogEdit
                                      : s.billTitle,
                                ),
                                onTap: () => Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        item.billOccurrenceId == null
                                        ? PaymentForm(loan, prior: item)
                                        : BillDetail(item.billOccurrenceId!),
                                  ),
                                ),
                                title: Text(
                                  BalanceVisibility.amount(
                                    context,
                                    item.principal,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.date} · ${s.debtFee} ${BalanceVisibility.amount(context, item.fee)}',
                                ),
                              ),
                            _Pages(
                              page,
                              list.more,
                              (p) => setState(() => page = p),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
      ),
    );
  }
}
