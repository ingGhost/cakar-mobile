import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_form.dart';
import '../data/bill_repository.dart';
import 'bill_payment_form.dart';
import 'bill_screen.dart';
import 'bill_view_model.dart';
import 'payoff_screen.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleState();
}

class _ScheduleState extends ConsumerState<ScheduleScreen> {
  int page = 1;
  bool busy = false;

  Future<void> act(Schedule schedule, String action, String label) async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    final ok = await billReview(
      context,
      label,
      '${schedule.name}\n${s.billFuture}',
    );
    if (!mounted || !ok) return;
    setState(() => busy = true);
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      await repo.change(schedule, action, {});
      if (mounted) refreshBills(ref);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(billError(s, e))));
        ref.invalidate(schedulesProvider);
      }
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
    final provider = schedulesProvider(page);
    return Scaffold(
      appBar: AppBar(title: Text(s.billManage)),
      body: SafeArea(
        child: ref
            .watch(provider)
            .when(
              loading: () => CollectionLoading(label: s.billManage),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: Text(s.retryIdentity),
                ),
              ),
              data: (result) => AbsorbPointer(
                absorbing: busy,
                child: ListView.builder(
                  key: ValueKey(page),
                  padding: const EdgeInsets.all(12),
                  itemCount: result.items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == result.items.length) {
                      return Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          if (result.items.isEmpty) Text(s.billEmpty),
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
                      );
                    }
                    final row = result.items[i];
                    final kind = switch (row.kind) {
                      'one_time' => s.billOnce,
                      'recurring' => s.billRepeat,
                      'installment' => s.billInstallment,
                      _ => null,
                    };
                    final paused = row.status == 'paused';
                    final status = switch (row.status) {
                      'completed' => s.debtSettled,
                      'ended' => s.billEnded,
                      'paused' => s.billPaused,
                      _ => s.billActive,
                    };
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: Icon(
                                CakarIcons.resolve('calendar-range'),
                              ),
                              title: Text(row.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    [
                                      kind,
                                      status,
                                    ].whereType<String>().join(' · '),
                                  ),
                                  Text(
                                    [
                                      row.start,
                                      row.end,
                                    ].whereType<String>().join(' – '),
                                  ),
                                  Text(
                                    s.billViewPeriods,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                  ),
                                ],
                              ),
                              onTap: () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BillScreen.fromSchedule(row),
                                ),
                              ),
                            ),
                            if (busy) const LinearProgressIndicator(),
                            if (paused || row.status == 'active')
                              Wrap(
                                children: [
                                  TextButton(
                                    onPressed: () => Navigator.push<void>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ScheduleEdit(row),
                                      ),
                                    ),
                                    child: Text(s.billFutureEdit),
                                  ),
                                  if (row.kind == 'recurring') ...[
                                    TextButton(
                                      onPressed: () => act(
                                        row,
                                        paused ? 'resume' : 'pause',
                                        paused ? s.billResume : s.billPause,
                                      ),
                                      child: Text(
                                        paused ? s.billResume : s.billPause,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          act(row, 'end', s.billStop),
                                      child: Text(s.billStop),
                                    ),
                                  ],
                                  if (row.kind == 'installment')
                                    FilledButton(
                                      onPressed: () => Navigator.push<void>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PayoffScreen(row),
                                        ),
                                      ),
                                      child: Text(s.billPayoff),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
      ),
    );
  }
}

class ScheduleEdit extends ConsumerStatefulWidget {
  const ScheduleEdit(this.schedule, {super.key});
  final Schedule schedule;
  @override
  ConsumerState<ScheduleEdit> createState() => _EditState();
}

class _EditState extends ConsumerState<ScheduleEdit> {
  late final name = TextEditingController(text: widget.schedule.name),
      note = TextEditingController(text: widget.schedule.note),
      estimate = TextEditingController(text: widget.schedule.estimate),
      day = TextEditingController(text: widget.schedule.day?.toString()),
      end = TextEditingController(text: widget.schedule.end);
  late String? wallet = widget.schedule.wallet;
  CatalogItem? category;
  String? walletName, error;
  bool busy = false;

  @override
  void dispose() {
    for (final c in [name, note, estimate, day, end]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    final due = int.tryParse(day.text);
    if (name.text.trim().isEmpty ||
        (day.text.isNotEmpty && (due == null || due < 1 || due > 31)) ||
        (estimate.text.isNotEmpty &&
            !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(estimate.text)) ||
        (end.text.isNotEmpty &&
            !RegExp(r'^[0-9]{4}-(0[1-9]|1[012])$').hasMatch(end.text))) {
      setState(() => error = s.billInvalid);
      return;
    }
    if (!await billReview(context, s.billFutureEdit, s.billFuture) ||
        !mounted) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = await ref.read(billRepositoryProvider.future);
      await repo.change(widget.schedule, 'edit', {
        'name': name.text.trim(),
        'category_id': category?.id ?? widget.schedule.category,
        'wallet_id': wallet,
        'estimate': estimate.text.isEmpty ? null : estimate.text,
        'note': note.text.trim().isEmpty ? null : note.text.trim(),
        'due_day': due,
        if (widget.schedule.kind == 'recurring')
          'end_month': end.text.isEmpty ? null : end.text,
      });
      if (mounted) {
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
    ref.watch(billRepositoryProvider);
    final s = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.billFutureEdit)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s.billFuture),
                TextField(
                  controller: name,
                  maxLength: 200,
                  decoration: InputDecoration(labelText: s.billName),
                ),
                ListTile(
                  title: Text(category?.name ?? s.trxCategory),
                  subtitle: category == null ? Text(s.billKeep) : null,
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
                  title: Text(walletName ?? s.billWallet),
                  subtitle: walletName == null && wallet != null
                      ? Text(s.billKeep)
                      : null,
                  trailing: wallet == null
                      ? null
                      : IconButton(
                          tooltip: s.billRemoveWallet,
                          icon: Icon(CakarIcons.resolve('x')),
                          onPressed: () => setState(() {
                            wallet = null;
                            walletName = null;
                          }),
                        ),
                  onTap: () async {
                    final item = await pickWallet(context);
                    if (mounted && item != null) {
                      setState(() {
                        wallet = item.id;
                        walletName = item.name;
                      });
                    }
                  },
                ),
                TextField(
                  controller: estimate,
                  textAlign: TextAlign.center,
                  style: CakarTheme.amountEntry(context),
                  maxLength: 19,
                  keyboardType: TextInputType.number,
                  decoration: CakarTheme.amountDecoration(context)
                      .copyWith(labelText: s.billEstimate, prefixText: 'Rp '),
                ),
                TextField(
                  controller: day,
                  maxLength: 2,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.billDay),
                ),
                if (widget.schedule.kind == 'recurring')
                  TextField(
                    controller: end,
                    maxLength: 7,
                    decoration: InputDecoration(
                      labelText: s.billEnd,
                      hintText: 'YYYY-MM',
                    ),
                  ),
                TextField(
                  controller: note,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: s.trxNote),
                ),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error!)),
                if (busy) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(s.walletSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
