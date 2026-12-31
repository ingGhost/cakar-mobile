import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/load_retry.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/collection_loading.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/cakar_status_pill.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../data/bill_repository.dart';
import 'bill_form.dart';
import 'bill_payment_form.dart';
import 'bill_view_model.dart';
import 'schedule_screen.dart';
import 'payoff_screen.dart';

String billStatus(AppLocalizations s, Occurrence row) => [
  switch (row.status) {
    'paid' => s.debtSettled,
    'partial' => s.debtPartial,
    _ => s.debtUnpaid,
  },
  if (row.overdue) s.debtOverdue,
].join(' · ');
String billAmount(BuildContext context, AppLocalizations s, Occurrence row) =>
    row.left == null
    ? s.billUnknown
    : '${row.target == null ? s.billEstimate : s.billLeft} ${BalanceVisibility.amount(context, row.left!)}';

class BillScreen extends ConsumerStatefulWidget {
  const BillScreen({super.key, this.template, this.selectedPeriod})
    : schedule = null;
  BillScreen.fromSchedule(Schedule source, {super.key})
    : schedule = source,
      template = source.id,
      selectedPeriod = null;
  final String? template, selectedPeriod;
  final Schedule? schedule;
  @override
  ConsumerState<BillScreen> createState() => _BillScreenState();
}

class _BillScreenState extends ConsumerState<BillScreen> {
  late DateTime month = businessToday(ref);
  int page = 1;
  bool arrears = false;
  Widget _summary(AppLocalizations s, BillPage data, String period) {
    final all = widget.template != null;
    final first = data.items.firstOrNull;
    if (all && first != null && first.count != null && first.count! > 0) {
      final count = first.count!;
      final current = data.items
          .where((o) => o.period == (widget.selectedPeriod ?? period))
          .firstOrNull;
      return Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: cakarBalanceGradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              widget.schedule?.name ?? first.name,
              style: Theme.of(context).textTheme.titleMedium!
                  .copyWith(color: Colors.white),
            ),
            if (current?.position != null)
              Text(
                '${current!.period} · ${current.position}/$count',
                style: Theme.of(context).textTheme.titleLarge!
                    .copyWith(color: Colors.white),
              ),
            LinearProgressIndicator(
              value: first.settled / count,
              semanticsLabel: s.debtSettled,
              color: const Color(0xFF43D1AC),
              backgroundColor: const Color(0xFF3A4C48),
              borderRadius: BorderRadius.circular(8),
              minHeight: 7,
            ),
            Text(
              '${s.debtSettled} ${first.settled}/$count',
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: Colors.white),
            ),
          ],
        ),
      );
    }
    final paidCount = data.items.where((item) => item.status == 'paid').length;
    final complete =
        !all && !arrears && page == 1 && !data.more && data.items.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  all
                      ? s.billSchedule
                      : arrears
                      ? s.billArrears
                      : s.billChecklist,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (complete)
                  CakarStatusPill(
                    '$paidCount/${data.items.length} ${s.debtSettled}',
                    tone: CakarStatusTone.positive,
                  ),
              ],
            ),
            if (complete)
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: paidCount / data.items.length,
                  semanticsLabel: s.debtSettled,
                  minHeight: 7,
                  color: Theme.of(context).colorScheme.tertiary,
                  backgroundColor: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                for (final (label, value, color) in [
                  (
                    s.billPaid,
                    data.paid,
                    Theme.of(context).colorScheme.secondary,
                  ),
                  (
                    s.billLeft,
                    data.remaining,
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        BalanceVisibility.amount(context, value),
                        style: Theme.of(context).textTheme.titleMedium!
                            .copyWith(color: color),
                      ),
                    ],
                  ),
              ],
            ),
            Text(
              '${s.billTotal} ${BalanceVisibility.amount(context, data.total)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (data.estimated > 0 || data.unknown > 0)
              Text(
                '${s.billEstimate} ${data.estimated} · ${s.billUnknown} ${data.unknown}',
              ),
            if (arrears) Text(s.billIncludes),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final all = widget.template != null;
    final period = dayKey(month).substring(0, 7);
    final provider = checklistProvider((
      month: all ? null : period,
      arrears: arrears,
      template: widget.template,
      page: page,
    ));
    return Scaffold(
      appBar: AppBar(
        title: Text(all ? s.billSchedule : s.billTitle),
        actions: [
          if (!all)
            IconButton(
              tooltip: s.billManage,
              icon: Icon(CakarIcons.resolve('calendar-range')),
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const ScheduleScreen()),
              ),
            ),
          IconButton(
            tooltip: s.retryIdentity,
            onPressed: () {
              if (widget.template case final id?) {
                ref.invalidate(scheduleDetailProvider(id));
              }
              ref.invalidate(provider);
            },
            icon: Icon(CakarIcons.resolve('refresh-cw')),
          ),
        ],
      ),
      bottomNavigationBar: all
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: FilledButton.icon(
                label: Text(s.billAdd),
                icon: Icon(CakarIcons.resolve('plus')),
                onPressed: () async {
                  final created = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => BillForm(month: month)),
                  );
                  if (context.mounted && created != null) {
                    await Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BillScreen(template: created),
                      ),
                    );
                  }
                },
              ),
            ),
      body: SafeArea(
        child: Column(
          children: [
            if (!all)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    for (final offset in [-1, 0, 1])
                      TextButton.icon(
                        onPressed: () async {
                          final picked = offset == 0
                              ? await showDatePicker(
                                  context: context,
                                  initialDate: month,
                                  firstDate: DateTime(1),
                                  lastDate: DateTime(9999, 12, 31),
                                )
                              : DateTime(month.year, month.month + offset);
                          if (picked != null &&
                              mounted &&
                              picked.year >= 1 &&
                              picked.year <= 9999) {
                            setState(() {
                              month = picked;
                              page = 1;
                            });
                          }
                        },
                        icon: RotatedBox(
                          quarterTurns: offset > 0 ? 2 : 0,
                          child: Icon(
                            CakarIcons.resolve(
                              offset == 0 ? 'calendar-days' : 'arrow-left',
                            ),
                          ),
                        ),
                        label: Text(
                          offset == 0
                              ? MaterialLocalizations.of(context)
                                    .formatMonthYear(month)
                              : offset < 0
                              ? s.walletPrevious
                              : s.walletNext,
                        ),
                      ),
                    FilterChip(
                      label: Text(s.billArrears),
                      selected: arrears,
                      onSelected: (value) => setState(() {
                        arrears = value;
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
                    loading: () => CollectionLoading(label: s.billTitle),
                    error: (error, _) => LoadRetry(
                      error: error,
                      retry: () => ref.invalidate(provider),
                    ),
                    data: (data) => ListView.builder(
                      key: ValueKey((period, arrears, page)),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: data.items.length + 2,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _summary(s, data, period);
                        }
                        if (index > data.items.length) {
                          return Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              if (data.items.isEmpty)
                                CakarContentState(
                                  icon: 'calendar-check',
                                  message: s.billEmpty,
                                ),
                              if (widget.template case final id?
                                  when data.items.isNotEmpty &&
                                      data.items.first.kind == 'installment' &&
                                      data.items.first.count != null &&
                                      data.items.first.settled <
                                          data.items.first.count!)
                                SizedBox(
                                  width: double.infinity,
                                  child: _PayoffLink(
                                    id,
                                    data.items,
                                    widget.schedule,
                                  ),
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
                          );
                        }
                        final item = data.items[index - 1];
                        return Card(
                          child: ListTile(
                            leading: Checkbox(
                              semanticLabel:
                                  '${item.status == 'paid' ? s.debtSettled : s.billPay} · ${item.name} · ${item.period}',
                              tristate: true,
                              value: item.status == 'partial'
                                  ? null
                                  : item.status == 'paid',
                              onChanged: item.status == 'paid'
                                  ? null
                                  : (_) => Navigator.push<void>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => BillPaymentForm(item),
                                      ),
                                    ),
                            ),
                            title: Text(
                              '${item.name}${item.count == null ? '' : ' · ${item.position}/${item.count}'}',
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Text(
                                  '${item.period} · ${billAmount(context, s, item)}${item.due == null ? '' : ' · ${item.due}'}',
                                ),
                                CakarStatusPill(
                                  billStatus(s, item),
                                  tone: item.overdue
                                      ? CakarStatusTone.warning
                                      : item.status == 'paid'
                                      ? CakarStatusTone.positive
                                      : CakarStatusTone.neutral,
                                ),
                              ],
                            ),
                            onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BillDetail(item.id),
                              ),
                            ),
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

class _PayoffLink extends ConsumerWidget {
  const _PayoffLink(this.id, this.rows, this.loaded);
  final String id;
  final List<Occurrence> rows;
  final Schedule? loaded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    Widget action(Schedule schedule) {
      if (schedule.id != id ||
          schedule.kind != 'installment' ||
          rows.any(
            (row) =>
                row.template != id ||
                row.templateRevision != schedule.revision ||
                row.count != schedule.count,
          )) {
        return Text(s.billChanged);
      }
      if (!['active', 'paused'].contains(schedule.status)) {
        return const SizedBox.shrink();
      }
      return FilledButton(
        onPressed: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => PayoffScreen(schedule)),
        ),
        child: Text(s.billPayoff),
      );
    }

    if (loaded case final schedule?
        when schedule.revision == rows.first.templateRevision) {
      return action(schedule);
    }
    final provider = scheduleDetailProvider(id);
    return ref
        .watch(provider)
        .when(
          skipLoadingOnRefresh: false,
          data: action,
          loading: () => LinearProgressIndicator(semanticsLabel: s.billPayoff),
          error: (error, _) =>
              LoadRetry(error: error, retry: () => ref.invalidate(provider)),
        );
  }
}

class BillDetail extends ConsumerWidget {
  const BillDetail(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold();
    }
    final provider = occurrenceProvider(id);
    return Scaffold(
      appBar: AppBar(title: Text(s.billTitle)),
      body: SafeArea(
        child: ref
            .watch(provider)
            .when(
              loading: () => CollectionLoading(label: s.billTitle),
              error: (error, _) => LoadRetry(
                error: error,
                retry: () => ref.invalidate(provider),
              ),
              data: (row) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (row.left != null)
                    CakarBalancePanel(
                      label: row.name,
                      amount: row.left!,
                      caption: row.target == null ? s.billEstimate : s.billLeft,
                    )
                  else
                    Text(
                      row.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  const SizedBox(height: 16),
                  Text('${row.period} · ${billStatus(s, row)}'),
                  if (row.note != null) Text(row.note!),
                  if (row.count != null)
                    Text(
                      '${row.position}/${row.count} · ${s.debtSettled} ${row.settled}/${row.count}',
                    ),
                  if (row.due != null) Text('${s.debtDue} ${row.due}'),
                  const SizedBox(height: 16),
                  if (row.left == null)
                    Text(
                      billAmount(context, s, row),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  if (row.target != null)
                    Text(
                      '${s.billEstimate} ${row.estimate == null ? s.billUnknown : BalanceVisibility.amount(context, row.estimate!)}',
                    ),
                  Text(
                    '${s.billTarget} ${row.target == null ? s.billUnknown : BalanceVisibility.amount(context, row.target!)}',
                  ),
                  Text(
                    '${s.billPaid} ${BalanceVisibility.amount(context, row.paid)}',
                  ),
                  if (row.status != 'paid')
                    FilledButton.icon(
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(builder: (_) => BillPaymentForm(row)),
                      ),
                      icon: Icon(CakarIcons.resolve('calendar-check')),
                      label: Text(s.billPay),
                    ),
                  BillPaymentHistory(row),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BillForm(
                          month: DateTime.parse('${row.period}-01'),
                          prior: row,
                        ),
                      ),
                    ),
                    icon: Icon(CakarIcons.resolve('pencil')),
                    label: Text(s.billEdit),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BillScreen(
                          template: row.template,
                          selectedPeriod: row.period,
                        ),
                      ),
                    ),
                    icon: Icon(CakarIcons.resolve('calendar-range')),
                    label: Text(s.billSchedule),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}
