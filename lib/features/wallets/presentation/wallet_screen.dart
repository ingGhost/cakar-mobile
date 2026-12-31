import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/connection_message.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/balance_visibility.dart';
import '../../../design_system/collection_loading.dart';
import '../../../design_system/cakar_content_state.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_view_model.dart';
import '../../transactions/presentation/transaction_form.dart' show pickWallet;
import '../data/wallet_repository.dart';
import 'wallet_movement_dialog.dart';
import 'wallet_action_gate.dart';
import 'wallet_view_model.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({this.open, super.key});

  final String? open;

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _includeArchived = false;
  int _page = 1;
  late String? _selected = widget.open;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(identityViewModelProvider);
        ref.invalidate(walletAccessProvider);
        ref.invalidate(walletListProvider);
        ref.invalidate(walletDetailProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final stage = ref.watch(identityViewModelProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.walletsTitle)),
      body: SafeArea(
        child: stage.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _closed(context, strings),
          data: (view) => view.stage == IdentityStage.profile
              ? _wallets(strings)
              : _closed(context, strings),
        ),
      ),
    );
  }

  Widget _closed(BuildContext context, AppLocalizations strings) => Center(
    child: TextButton(
      onPressed: () => context.go('/'),
      child: Text(strings.walletBackToAccount),
    ),
  );

  Widget _wallets(AppLocalizations strings) {
    // Keep successful pages alive while detail is open; returning should
    // preserve the filter, scroll position and request count.
    final requested = List.generate(
      _page,
      (index) => walletListProvider((
        includeArchived: _includeArchived,
        page: index + 1,
      )),
    );
    final pages = requested.map(ref.watch).toList();
    // Keep one access snapshot while list rows scroll out or detail loads.
    final access = ref.watch(walletAccessProvider).asData?.value;
    final selected = _selected;
    if (selected != null) {
      final detail = walletDetailProvider(selected);
      return ref
          .watch(detail)
          .when(
            loading: () => CollectionLoading(label: strings.walletLoading),
            error: (error, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _retry(strings, error, () => ref.invalidate(detail)),
                  TextButton(
                    onPressed: () => setState(() => _selected = null),
                    child: Text(strings.walletBack),
                  ),
                ],
              ),
            ),
            data: (data) => _detail(strings, data, access),
          );
    }
    final first = pages.first;
    if (!first.hasValue) {
      return first.hasError
          ? _retry(strings, first.error, () => ref.invalidate(requested.first))
          : CollectionLoading(label: strings.walletLoading);
    }
    final wallets = <String, Wallet>{
      for (final page in pages)
        for (final wallet in page.value?.wallets ?? const <Wallet>[])
          wallet.id: wallet,
    }.values.toList(growable: false);
    final last = pages.last;
    final columns =
        MediaQuery.sizeOf(context).width >= 350 &&
            MediaQuery.textScalerOf(context).scale(16) < 22
        ? 2
        : 1;
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _page = 1);
        try {
          ref.invalidate(requested.first);
          await ref.read(requested.first.future);
        } on Object {
          // The provider presents the retry state.
        }
      },
      child: ListView.builder(
        key: PageStorageKey(_includeArchived),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: (wallets.length / columns).ceil() + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CakarBalancePanel(
                  label: strings.walletTotal,
                  amount: first.value!.total,
                ),
                SwitchListTile(
                  title: Text(strings.walletIncludeArchived),
                  value: _includeArchived,
                  onChanged: (value) => setState(() {
                    _includeArchived = value;
                    _page = 1;
                  }),
                ),
                WalletActionGate(
                  action: 'create',
                  label: strings.walletNew,
                  child: FilledButton.icon(
                    icon: Icon(CakarIcons.resolve('plus')),
                    onPressed: () => _edit('create'),
                    label: Text(strings.walletNew),
                  ),
                ),
                if (wallets.any((wallet) => !wallet.archived)) ...[
                  const SizedBox(height: 8),
                  WalletActionGate(
                    action: 'transfer',
                    label: strings.walletTransfer,
                    child: OutlinedButton.icon(
                      icon: Icon(CakarIcons.resolve('arrow-left-right')),
                      label: Text(strings.walletTransfer),
                      onPressed: () async {
                        final source = await pickWallet(context);
                        if (source != null && mounted) {
                          await _movement(source, 'transfer', 'create');
                        }
                      },
                    ),
                  ),
                ],
              ],
            );
          }
          if (index == (wallets.length / columns).ceil() + 1) {
            final failed = pages.indexWhere((page) => page.hasError);
            return Column(
              children: [
                if (wallets.isEmpty && !last.isLoading && failed < 0)
                  CakarContentState(
                    icon: 'wallet',
                    message: strings.walletEmpty,
                  ),
                if (failed >= 0)
                  _retry(
                    strings,
                    pages[failed].error,
                    () => ref.invalidate(requested[failed]),
                  )
                else if (pages.any((page) => page.isLoading))
                  LinearProgressIndicator(semanticsLabel: strings.walletLoading)
                else if (last.value?.hasMore == true)
                  TextButton(
                    onPressed: () {
                      if (_page == requested.length) setState(() => _page++);
                    },
                    child: Text(strings.walletLoadMore),
                  ),
              ],
            );
          }
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                for (final wallet
                    in wallets.skip((index - 1) * columns).take(columns))
                  Expanded(
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey(wallet.id),
                        onTap: () => setState(() => _selected = wallet.id),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 8, 16),
                          child: Column(
                            spacing: 4,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CakarIconTile(
                                    CakarIcons.resolve(
                                      wallet.archived ? 'archive' : 'wallet',
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    key: ValueKey('wallet-open-${wallet.id}'),
                                    tooltip: strings.walletOpenDetail,
                                    onPressed: () =>
                                        setState(() => _selected = wallet.id),
                                    icon: Icon(
                                      CakarIcons.resolve('arrow-up-right'),
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                wallet.name,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              Text(
                                '${_type(strings, wallet.type)}${wallet.archived ? ' · ${strings.walletArchived}' : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                BalanceVisibility.amount(
                                  context,
                                  wallet.balance,
                                ),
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
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _retry(AppLocalizations strings, Object? error, VoidCallback retry) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(connectionMessage(error, strings) ?? strings.walletLoadFailed),
          TextButton(onPressed: retry, child: Text(strings.retryIdentity)),
        ],
      );

  Widget _detail(
    AppLocalizations strings,
    WalletDetail data,
    WalletAccess? access,
  ) {
    final wallet = data.wallet;
    return ListView.builder(
      key: PageStorageKey(wallet.id),
      padding: const EdgeInsets.all(16),
      itemCount: data.history.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _selected = null),
                  icon: Icon(CakarIcons.resolve('arrow-left')),
                  label: Text(strings.walletBack),
                ),
              ),
              CakarBalancePanel(
                label: wallet.name,
                amount: wallet.balance,
                caption: '${strings.walletOpeningDate}: ${wallet.openingDate}',
              ),
              const SizedBox(height: 12),
              if (!wallet.archived)
                Wrap(
                  spacing: 8,
                  children: [
                    WalletActionGate(
                      action: 'transfer',
                      label: strings.walletTransfer,
                      child: OutlinedButton.icon(
                        key: const ValueKey('wallet-new-transfer'),
                        onPressed: () =>
                            _movement(wallet, 'transfer', 'create'),
                        icon: Icon(CakarIcons.resolve('arrow-left-right')),
                        label: Text(strings.walletTransfer),
                      ),
                    ),
                    WalletActionGate(
                      action: 'adjustment',
                      label: strings.walletAdjustment,
                      child: OutlinedButton.icon(
                        key: const ValueKey('wallet-new-adjustment'),
                        onPressed: () =>
                            _movement(wallet, 'adjustment', 'create'),
                        icon: Icon(CakarIcons.resolve('sliders-horizontal')),
                        label: Text(strings.walletAdjustment),
                      ),
                    ),
                  ],
                ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _edit('update', data),
                    icon: Icon(CakarIcons.resolve('pencil')),
                    label: Text(strings.walletEdit),
                  ),
                  TextButton.icon(
                    onPressed: () => _edit('correct-opening', data),
                    icon: Icon(CakarIcons.resolve('undo-2')),
                    label: Text(strings.walletCorrect),
                  ),
                  if (wallet.archived)
                    WalletActionGate(
                      action: 'create',
                      label: strings.walletRestore,
                      child: TextButton.icon(
                        onPressed: () => _edit('restore', data),
                        icon: Icon(CakarIcons.resolve('archive-restore')),
                        label: Text(strings.walletRestore),
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: () => _edit('archive', data),
                      icon: Icon(CakarIcons.resolve('archive')),
                      label: Text(strings.walletArchive),
                    ),
                ],
              ),
              Text(
                strings.walletHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (data.history.isEmpty) Text(strings.walletHistoryEmpty),
            ],
          );
        }
        final item = data.history[index - 1];
        return ListTile(
          trailing:
              item['movement'] is Map<String, dynamic> &&
                  access?.allows(item['movement']['kind'] as String) == true
              ? _movementActions(
                  strings,
                  wallet,
                  item['movement'] as Map<String, dynamic>,
                )
              : null,
          leading: Icon(
            CakarIcons.resolve(
              item['reversal_of'] == null ? 'activity' : 'undo-2',
            ),
          ),
          title: Text(
            BalanceVisibility.amount(context, item['amount'] as String),
          ),
          subtitle: Text(
            '${item['effective_date']} · ${item['reversal_of'] != null ? strings.walletReversal : switch (item['type']) {
                    'opening' => strings.walletOpeningBalance,
                    'transfer' => strings.walletTransfer,
                    'adjustment' => strings.walletAdjustment,
                    _ => strings.walletMovement,
                  }}',
          ),
        );
      },
    );
  }

  Widget _movementActions(
    AppLocalizations s,
    Wallet wallet,
    Map<String, dynamic> movement,
  ) => PopupMenuButton<String>(
    tooltip: s.walletMovementActions,
    onSelected: (operation) =>
        _movement(wallet, movement['kind'] as String, operation, movement),
    itemBuilder: (_) => [
      PopupMenuItem(value: 'correct', child: Text(s.walletCorrectMovement)),
      PopupMenuItem(value: 'cancel', child: Text(s.walletCancelMovement)),
    ],
  );

  Future<void> _movement(
    Wallet wallet,
    String kind,
    String operation, [
    Map<String, dynamic>? original,
  ]) async {
    try {
      final repository = await ref.read(walletRepositoryProvider.future);
      final options = <String, String>{wallet.id: wallet.name};
      if (operation != 'cancel') {
        for (final id in [
          original?['wallet_id'],
          original?['destination_wallet_id'],
        ].whereType<String>()) {
          if (!options.containsKey(id)) {
            options[id] = (await repository.detail(id)).wallet.name;
          }
        }
      }
      if (!mounted) return;
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => WalletMovementDialog(
          repository: repository,
          wallet: wallet,
          options: options,
          kind: kind,
          operation: operation,
          original: original,
        ),
      );
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.walletSaveFailed),
          ),
        );
      }
    } on StateError {
      if (mounted) ref.invalidate(identityViewModelProvider);
    }
  }

  Future<void> _edit(String operation, [WalletDetail? current]) async {
    await editWallet(context, ref, operation, current: current);
  }
}

Future<Wallet?> editWallet(
  BuildContext context,
  WidgetRef ref,
  String operation, {
  WalletDetail? current,
}) async {
  final repository = await ref.read(walletRepositoryProvider.future);
  if (!context.mounted) return null;
  final saved = await showDialog<Wallet>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WalletDialog(
      repository: repository,
      operation: operation,
      current: current,
    ),
  );
  if (!context.mounted || saved == null) return null;
  if (const {'create', 'archive', 'restore'}.contains(operation)) {
    ref.invalidate(walletAccessProvider);
  }
  refreshFinancialActivity(ref);
  return saved;
}

String _type(AppLocalizations strings, String value) => switch (value) {
  'cash' => strings.walletCash,
  'bank' => strings.walletBank,
  'ewallet' => strings.walletEWallet,
  _ => strings.walletOther,
};

/// Reuse the wallet editor and its idempotent save path for M-07.
class FirstWalletForm extends ConsumerWidget {
  const FirstWalletForm({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final access = ref.watch(walletAccessProvider);
    final repository = ref.watch(walletRepositoryProvider);
    final repo = repository.asData?.value;
    if (access.asData?.value.allows('create') == true && repo != null) {
      return _WalletDialog(
        repository: repo,
        operation: 'create',
        current: null,
        onDone: onDone,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (access.hasError || repository.hasError)
          CakarContentState(
            icon: 'wallet',
            message: s.walletSaveFailed,
            action: TextButton(
              onPressed: () {
                ref.invalidate(walletRepositoryProvider);
                ref.invalidate(walletAccessProvider);
              },
              child: Text(s.retryIdentity),
            ),
          )
        else if (access.isLoading || repository.isLoading)
          LinearProgressIndicator(semanticsLabel: s.walletLoading)
        else
          Text(
            access.asData?.value.atLimit == true
                ? s.walletQuota
                : s.walletActionDenied,
          ),
        TextButton(onPressed: onDone, child: Text(s.onboardingSkip)),
      ],
    );
  }
}

class _WalletDialog extends ConsumerStatefulWidget {
  final VoidCallback? onDone;
  const _WalletDialog({
    this.onDone,
    required this.repository,
    required this.operation,
    required this.current,
  });

  final WalletRepository repository;
  final String operation;
  final WalletDetail? current;

  @override
  ConsumerState<_WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends ConsumerState<_WalletDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.current?.wallet.name);
  late final _amount = TextEditingController(
    text: widget.current?.openingBalance ?? '0',
  );
  late final _date = TextEditingController(
    text:
        widget.current?.wallet.openingDate ??
        businessToday(ref).toIso8601String().substring(0, 10),
  );
  final _reason = TextEditingController();
  late String _typeValue = widget.current?.wallet.type ?? 'cash';
  String? _confirmation;
  String? _key;
  Map<String, Object?>? _intent;
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [_name, _amount, _date, _reason]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final operation = widget.operation;
    final wallet = widget.current?.wallet;
    final data = <String, Object?>{
      if (wallet != null) 'revision': wallet.revision,
      if (const {
        'create',
        'update',
        'correct-opening',
      }.contains(operation)) ...{
        'name': _name.text.trim(),
        'type': _typeValue,
      },
      if (operation == 'create' || operation == 'correct-opening') ...{
        'opening_balance': _amount.text.trim(),
        'opening_date': _date.text.trim(),
      },
      if (operation == 'correct-opening') 'reason': _reason.text.trim(),
    };
    if (!mapEquals(data, _intent)) {
      _confirmation = null;
      _key = const Uuid().v4();
      _intent = data;
    }
    setState(() => _busy = true);
    try {
      final saved = await widget.repository.write(
        operation,
        data,
        _key!,
        id: wallet?.id,
        confirmation: _confirmation,
      );
      if (!mounted) return;
      if (widget.onDone case final done?) {
        ref.invalidate(walletAccessProvider);
        refreshFinancialActivity(ref);
        done();
      } else {
        Navigator.of(context).pop(saved);
      }
    } on DioException catch (error) {
      final body = error.response?.data;
      if (mounted) {
        if (error.response?.statusCode == 403) {
          ref.invalidate(walletAccessProvider);
        }
        setState(() {
          final code = body is Map ? body['code'] : null;
          _problem = code is String ? code : 'UNKNOWN';
          final token = body is Map ? body['confirmation_token'] : null;
          _confirmation = token is String ? token : null;
        });
      }
    } on StateError {
      if (mounted) setState(() => _problem = 'ACCOUNT_UNAVAILABLE');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final operation = widget.operation;
    final stage = ref.watch(identityViewModelProvider);
    if (stage.asData?.value.stage !=
        (widget.onDone == null
            ? IdentityStage.profile
            : IdentityStage.onboarding)) {
      return AlertDialog(
        content: Text(s.accountUnavailable),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancelDeletion),
          ),
        ],
      );
    }
    final title = switch (operation) {
      'create' => s.walletNew,
      'update' => s.walletEdit,
      'correct-opening' => s.walletCorrect,
      'restore' => s.walletRestore,
      _ => s.walletArchive,
    };
    final problem = switch (_problem) {
      'NEGATIVE_BALANCE_CONFIRMATION_REQUIRED' => s.walletNegativeWarning,
      'ARCHIVE_NONZERO_CONFIRMATION_REQUIRED' => s.walletArchiveWarning,
      'QUOTA_EXCEEDED' => s.walletQuota,
      'FEATURE_UNAVAILABLE' ||
      'ENTITLEMENT_REQUIRED' ||
      'QUOTA_UNAVAILABLE' => s.walletActionDenied,
      'REVISION_CONFLICT' => s.walletRevisionConflict,
      null => null,
      _ => s.walletSaveFailed,
    };
    final form = Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          if (const {
            'create',
            'update',
            'correct-opening',
          }.contains(operation)) ...[
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: s.walletName),
              maxLength: 120,
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? s.walletRequired : null,
            ),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(labelText: s.walletKindLabel),
              initialValue: _typeValue,
              isExpanded: true,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _typeValue = value!),
              items: ['cash', 'bank', 'ewallet', 'other']
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(_type(s, type)),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (operation == 'create' || operation == 'correct-opening') ...[
            TextFormField(
              controller: _amount,
              textAlign: TextAlign.center,
              style: CakarTheme.amountEntry(context),
              decoration: CakarTheme.amountDecoration(context)
                  .copyWith(labelText: s.walletOpeningBalance),
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              validator: (value) =>
                  RegExp(r'^(0|-?[1-9][0-9]{0,18})$')
                      .hasMatch(value?.trim() ?? '')
                  ? null
                  : s.walletInvalidAmount,
            ),
            TextFormField(
              controller: _date,
              decoration: InputDecoration(
                labelText: s.walletOpeningDate,
                hintText: 'YYYY-MM-DD',
              ),
              validator: (value) =>
                  RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value?.trim() ?? '')
                  ? null
                  : s.walletRequired,
            ),
          ],
          if (operation == 'correct-opening')
            TextFormField(
              controller: _reason,
              maxLength: 500,
              decoration: InputDecoration(labelText: s.walletReason),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? s.walletRequired : null,
            ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(problem),
            ),
        ],
      ),
    );
    if (widget.onDone case final done?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AbsorbPointer(absorbing: _busy, child: form),
          if (_busy) LinearProgressIndicator(semanticsLabel: s.walletLoading),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(
              _confirmation == null ? s.createAndGo : s.walletConfirm,
            ),
          ),
          TextButton(
            onPressed: _busy ? null : done,
            child: Text(s.onboardingSkip),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(title),
      scrollable: true,
      content: form,
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancelDeletion),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_confirmation != null ? s.walletConfirm : s.walletSave),
        ),
      ],
    );
  }
}
