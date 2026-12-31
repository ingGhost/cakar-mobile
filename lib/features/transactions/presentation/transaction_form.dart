import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/connection_message.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../wallets/data/wallet_repository.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../../wallets/presentation/wallet_action_gate.dart';
import '../../wallets/presentation/wallet_screen.dart' show editWallet;
import '../data/transaction_repository.dart';
import 'transaction_view_model.dart';
import 'receipt_editor.dart';

String dayKey(DateTime date) => date.toIso8601String().substring(0, 10);

Future<CatalogItem?> pickCatalog(BuildContext context, CatalogKind kind) =>
    Navigator.push<CatalogItem>(
      context,
      MaterialPageRoute(builder: (_) => CatalogScreen(pick: kind)),
    );

Future<Wallet?> pickWallet(
  BuildContext context, {
  bool includeArchived = false,
}) => showModalBottomSheet<Wallet>(
  context: context,
  useSafeArea: true,
  builder: (_) => _WalletPicker(includeArchived),
);

class _WalletPicker extends ConsumerStatefulWidget {
  const _WalletPicker(this.archived);
  final bool archived;
  @override
  ConsumerState<_WalletPicker> createState() => _WalletPickerState();
}

class _WalletPickerState extends ConsumerState<_WalletPicker> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final provider = walletListProvider((
      includeArchived: widget.archived,
      page: page,
    ));
    return SafeArea(
      child: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(s.retryIdentity),
              ),
            ),
            data: (list) => ListView(
              children: [
                if (!widget.archived)
                  WalletActionGate(
                    action: 'create',
                    label: s.walletNew,
                    child: ListTile(
                      leading: Icon(CakarIcons.resolve('plus')),
                      title: Text(s.walletNew),
                      onTap: () async {
                        final saved = await editWallet(context, ref, 'create');
                        if (context.mounted && saved != null) {
                          Navigator.pop(context, saved);
                        }
                      },
                    ),
                  ),
                if (page > 1)
                  TextButton(
                    onPressed: () => setState(() => page--),
                    child: Text(s.walletPrevious),
                  ),
                if (list.wallets.isEmpty) Center(child: Text(s.trxNeedWallet)),
                for (final wallet in list.wallets)
                  ListTile(
                    leading: CakarIconTile(CakarIcons.resolve('wallet')),
                    trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                    title: Text(wallet.name),
                    subtitle: Text(
                      BalanceVisibility.amount(context, wallet.balance),
                    ),
                    onTap: () => Navigator.pop(context, wallet),
                  ),
                if (list.hasMore)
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

class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({
    this.prior,
    this.initialKind = CatalogKind.expense,
    this.cancel = false,
    super.key,
  });
  final CatalogKind initialKind;
  final Entry? prior;
  final bool cancel;
  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  late final amount = TextEditingController(text: widget.prior?.amount);
  late final note = TextEditingController(text: widget.prior?.note);
  late final place = TextEditingController(text: widget.prior?.merchantName);
  late final CatalogKind initialKind = widget.prior == null
      ? widget.initialKind
      : widget.prior!.kind == 'income'
      ? CatalogKind.income
      : CatalogKind.expense;
  late CatalogKind kind = initialKind;
  late final DateTime initialDate = widget.prior == null
      ? businessToday(ref)
      : DateTime.parse(widget.prior!.day);
  late DateTime day = initialDate;
  String? suggestedWallet;
  late String? wallet = widget.prior?.wallet,
      walletName = widget.prior?.walletName;
  late String? merchant = widget.prior?.merchant;
  late CatalogItem? category = widget.prior == null
      ? null
      : CatalogItem(
          id: widget.prior!.category!,
          name: widget.prior!.categoryName!,
          kind: kind,
          icon: widget.prior!.icon ?? 'tag',
          archived: false,
        );
  bool busy = false;
  Uint8List? draft;
  String? error;
  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    place.dispose();
    super.dispose();
  }

  Future<void> _leaveDraft() async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.trxDiscardAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(s.cancelDeletion),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(s.trxDiscard),
          ),
        ],
      ),
    );
    if (mounted && discard == true) Navigator.pop(context);
  }

  bool get _dirty =>
      !widget.cancel &&
      (amount.text != (widget.prior?.amount ?? '') ||
          note.text != (widget.prior?.note ?? '') ||
          place.text != (widget.prior?.merchantName ?? '') ||
          category?.id != widget.prior?.category ||
          draft != null ||
          kind != initialKind ||
          merchant != widget.prior?.merchant ||
          wallet != (widget.prior?.wallet ?? suggestedWallet) ||
          dayKey(day) != dayKey(initialDate));

  Future<void> submit() async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    if (!widget.cancel) {
      if (!RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(amount.text)) {
        setState(() => error = s.walletInvalidAmount);
        return;
      }
      if (wallet == null || category == null) {
        setState(() => error = s.walletRequired);
        return;
      }
    }
    final input = <String, Object?>{
      if (!widget.cancel) ...{
        'kind': kind.name,
        'amount': amount.text,
        'wallet_id': wallet,
        'category_id': category!.id,
        'effective_date': dayKey(day),
        if (merchant == null && place.text.trim().isNotEmpty)
          'merchant_name': place.text.trim()
        else
          'merchant_id': merchant,
        'note': note.text.trim().isEmpty ? null : note.text.trim(),
      },
    };
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repository = await ref.read(transactionRepositoryProvider.future);
      if (!mounted) return;
      Future<Entry> send(String? proof) => repository.write(
        input,
        prior: widget.prior,
        cancel: widget.cancel,
        confirmation: proof,
      );
      Entry saved;
      try {
        saved = await send(null);
      } on DioException catch (e) {
        final body = e.response?.data;
        if (body is! Map ||
            body['code'] != 'NEGATIVE_BALANCE_CONFIRMATION_REQUIRED' ||
            body['confirmation_token'] is! String) {
          rethrow;
        }
        if (!mounted) return;
        final accept = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(s.walletNegativeWarning),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(s.cancelDeletion),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(s.trxConfirm),
              ),
            ],
          ),
        );
        if (!mounted || accept != true) return;
        saved = await send(body['confirmation_token'] as String);
      }
      if (!mounted) return;
      refreshFinancialActivity(ref);
      ref.invalidate(suggestionsProvider);
      if (draft != null) {
        Navigator.pushReplacement<bool, bool>(
          context,
          MaterialPageRoute(
            builder: (_) => ReceiptEditor(saved, upload: draft),
          ),
          result: true,
        );
        return;
      }
      Navigator.pop(context, true);
    } catch (e) {
      final data = e is DioException ? e.response?.data : null;
      if (mounted) {
        setState(
          () => error = switch (data is Map ? data['code'] : null) {
            'REVISION_CONFLICT' => s.trxChanged,
            'SOURCE_CORRECTION_REQUIRED' => s.trxSource,
            _ =>
              connectionMessage(e, s) == null ? s.trxFailed : s.trxUnconfirmed,
          },
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void usePlace(CatalogItem? result) => setState(() {
    merchant = result?.id;
    place.text = result?.name ?? '';
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    ref.watch(transactionRepositoryProvider);
    final suggestions = widget.cancel
        ? null
        : ref.watch(suggestionsProvider(kind)).asData?.value;
    if (wallet == null && suggestions?.walletId != null) {
      final last = ref
          .watch(walletDetailProvider(suggestions!.walletId!))
          .asData
          ?.value
          .wallet;
      if (last != null && !last.archived) {
        suggestedWallet = wallet = last.id;
        walletName = last.name;
      }
    }
    return PopScope(
      canPop: !busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy && _dirty) _leaveDraft();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.cancel
                ? s.trxDelete
                : widget.prior == null
                ? s.trxNew
                : s.catalogEdit,
          ),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.cancel) ...[
                  Text(s.trxCancelAsk),
                  if (widget.prior?.receipt != null) Text(s.receiptCancel),
                  Text(
                    '${widget.prior!.day} · ${widget.prior!.categoryName} · ${BalanceVisibility.amount(context, widget.prior!.amount)}',
                  ),
                ] else ...[
                  CakarChoicePair<CatalogKind>(
                    selected: kind,
                    choices: (CatalogKind.expense, CatalogKind.income),
                    label: (option) => option.label(s),
                    icon: (option) => CakarIcons.resolve(option.symbol),
                    onSelected: (option) => setState(() {
                      kind = option;
                      category = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amount,
                    onChanged: (_) => setState(() {}),
                    textAlign: TextAlign.center,
                    style: CakarTheme.amountEntry(context),
                    keyboardType: TextInputType.number,
                    maxLength: 19,
                    decoration: CakarTheme.amountDecoration(context).copyWith(
                      labelText: s.trxAmount,
                      prefixText: 'Rp ',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    tileColor: Theme.of(context).colorScheme.surface,
                    trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                    leading: Icon(
                      CakarIcons.resolve(
                        category?.icon ?? 'tag',
                        fallback: CakarIconFallback.category,
                      ),
                    ),
                    title: Text(category?.name ?? s.trxCategory),
                    subtitle: category == null ? null : Text(s.trxCategory),
                    onTap: () async {
                      final selected = await pickCatalog(context, kind);
                      if (selected != null && mounted) {
                        setState(() => category = selected);
                      }
                    },
                  ),
                  if (suggestions != null)
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final c in suggestions.categories)
                          ActionChip(
                            avatar: Icon(
                              CakarIcons.resolve(
                                c.icon,
                                fallback: CakarIconFallback.category,
                              ),
                            ),
                            label: Text(c.name),
                            onPressed: () => setState(() => category = c),
                          ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    tileColor: Theme.of(context).colorScheme.surface,
                    trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                    leading: Icon(CakarIcons.resolve('wallet')),
                    title: Text(walletName ?? s.trxWallet),
                    subtitle: walletName == null ? null : Text(s.trxWallet),
                    onTap: () async {
                      final selected = await pickWallet(context);
                      if (selected != null && mounted) {
                        setState(() {
                          wallet = selected.id;
                          walletName = selected.name;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    tileColor: Theme.of(context).colorScheme.surface,
                    trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                    leading: Icon(CakarIcons.resolve('calendar-days')),
                    title: Text(dayKey(day)),
                    subtitle: Text(s.trxDay),
                    onTap: () async {
                      final next = await showDatePicker(
                        context: context,
                        initialDate: day,
                        firstDate: DateTime(1),
                        lastDate: businessToday(ref),
                      );
                      if (next != null && mounted) setState(() => day = next);
                    },
                  ),
                  ExpansionTile(
                    title: Text(s.trxOptional),
                    initiallyExpanded: widget.prior != null,
                    children: [
                      TextField(
                        controller: place,
                        maxLength: 200,
                        onChanged: (_) => setState(() => merchant = null),
                        decoration: InputDecoration(
                          labelText: s.trxPlace,
                          suffixIcon: IconButton(
                            tooltip: s.catalogPlace,
                            icon: Icon(CakarIcons.resolve('store')),
                            onPressed: () async {
                              final picked = await pickCatalog(
                                context,
                                CatalogKind.merchant,
                              );
                              if (mounted && picked != null) usePlace(picked);
                            },
                          ),
                        ),
                      ),
                      if (suggestions != null)
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final item in suggestions.places)
                              ActionChip(
                                avatar: Icon(CakarIcons.resolve('store')),
                                label: Text(item.name),
                                onPressed: () => usePlace(item),
                              ),
                          ],
                        ),
                      TextField(
                        controller: note,
                        onChanged: (_) => setState(() {}),
                        maxLength: 2000,
                        maxLines: 3,
                        decoration: InputDecoration(labelText: s.trxNote),
                      ),
                      PhotoChoice(
                        bytes: draft,
                        select: (bytes) => setState(() => draft = bytes),
                      ),
                    ],
                  ),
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
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: busy ? null : submit,
                  icon: Icon(
                    CakarIcons.resolve(widget.cancel ? 'undo-2' : 'check'),
                  ),
                  label: Text(widget.cancel ? s.trxDelete : s.walletSave),
                ),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
