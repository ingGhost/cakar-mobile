import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../design_system/balance_visibility.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_view_model.dart';
import '../data/wallet_repository.dart';
import 'wallet_view_model.dart';

class WalletMovementDialog extends ConsumerStatefulWidget {
  const WalletMovementDialog({
    required this.repository,
    required this.wallet,
    required this.options,
    required this.kind,
    required this.operation,
    this.original,
    super.key,
  });

  final WalletRepository repository;
  final Wallet wallet;
  final Map<String, String> options;
  final String kind;
  final String operation;
  final Map<String, dynamic>? original;

  @override
  ConsumerState<WalletMovementDialog> createState() =>
      _WalletMovementDialogState();
}

class _WalletMovementDialogState extends ConsumerState<WalletMovementDialog> {
  final _form = GlobalKey<FormState>();
  late final _options = Map<String, String>.of(widget.options);
  int _optionsPage = 1;
  bool _optionsMore = true;
  bool _optionsLoading = false;
  bool _optionsFailed = false;

  @override
  void initState() {
    super.initState();
    if (_transfer && !_cancel) _loadOptions();
  }

  Future<void> _loadOptions() async {
    if (_optionsLoading || !_optionsMore) return;
    setState(() {
      _optionsLoading = true;
      _optionsFailed = false;
    });
    try {
      final batch = await widget.repository.list(page: _optionsPage);
      if (!mounted) return;
      setState(() {
        _options.addEntries(
          batch.wallets.map((wallet) => MapEntry(wallet.id, wallet.name)),
        );
        _optionsPage++;
        _optionsMore = batch.hasMore;
      });
    } on Object {
      if (mounted) setState(() => _optionsFailed = true);
    } finally {
      if (mounted) setState(() => _optionsLoading = false);
    }
  }

  late String _origin =
      widget.original?['wallet_id'] as String? ?? widget.wallet.id;
  late String? _destination =
      widget.original?['destination_wallet_id'] as String?;
  late final _amount = TextEditingController(
    text: widget.original?[_transfer ? 'amount' : 'actual_balance'] as String?,
  );
  late final _fee = TextEditingController(
    text: widget.original?['fee'] as String? ?? '0',
  );
  late final _note = TextEditingController(
    text: _transfer ? (widget.original?['note'] as String?) : null,
  );
  late final _date = TextEditingController(
    text:
        widget.original?['effective_date'] as String? ??
        businessToday(ref).toIso8601String().substring(0, 10),
  );
  final _reason = TextEditingController();
  String? _confirmation;
  Map<String, Object?>? _intent;
  Map<String, dynamic>? _preview;
  String? _key;
  String? _problem;
  bool _busy = false;
  bool _review = false;

  bool get _transfer => widget.kind == 'transfer';
  bool get _cancel => widget.operation == 'cancel';
  bool get _confirming => !_cancel && (_review || _confirmation != null);

  @override
  void dispose() {
    for (final controller in [_amount, _fee, _note, _date, _reason]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _backToForm() {
    setState(() {
      _review = false;
      _preview = null;
      _confirmation = null;
      _problem = null;
    });
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final data = <String, Object?>{
      if (widget.original != null) 'revision': widget.original!['revision'],
      if (!_cancel) 'effective_date': _date.text.trim(),
      if (!_cancel && _transfer) ...{
        'origin_wallet_id': _origin,
        'destination_wallet_id': _destination,
        'amount': _amount.text.trim(),
        'fee': _fee.text.trim().isEmpty ? '0' : _fee.text.trim(),
        'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
      },
      if (!_cancel && !_transfer) ...{
        'wallet_id': _origin,
        'actual_balance': _amount.text.trim(),
      },
      if (!_transfer || widget.operation != 'create')
        'reason': _reason.text.trim(),
    };
    final changed = !mapEquals(_intent, data);
    if (changed) {
      _intent = data;
      _key = const Uuid().v4();
      _confirmation = null;
      _preview = null;
      _problem = null;
    }
    if (_transfer && !_cancel && (changed || !_review)) {
      setState(() => _review = true);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.move(
        widget.kind,
        widget.operation,
        data,
        _key!,
        id: widget.original?['id'] as String?,
        confirmation: _confirmation,
      );
      if (!mounted) return;
      refreshFinancialActivity(ref);
      Navigator.of(context).pop(true);
    } on DioException catch (failure) {
      if (!mounted) return;
      final response = failure.response?.data;
      if (failure.response?.statusCode == 403) {
        ref.invalidate(walletAccessProvider);
      }
      setState(() {
        final token = response is Map ? response['confirmation_token'] : null;
        _confirmation = token is String ? token : null;
        final preview = response is Map ? response['preview'] : null;
        _preview = preview is Map<String, dynamic> ? preview : null;
        final code = response is Map ? response['code'] : null;
        _problem = code is String ? code : 'UNKNOWN';
      });
    } on StateError {
      if (mounted) setState(() => _problem = 'ACCOUNT_UNAVAILABLE');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final stage = ref.watch(identityViewModelProvider);
    if (stage.asData?.value.stage != IdentityStage.profile) {
      return AlertDialog(
        content: Text(s.accountUnavailable),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancelDeletion),
          ),
        ],
      );
    }
    final title = _cancel
        ? s.walletCancelMovement
        : widget.operation == 'correct'
        ? s.walletCorrectMovement
        : _transfer
        ? s.walletTransfer
        : s.walletAdjustment;
    final preview = _preview;
    final language = Localizations.localeOf(context).languageCode;
    String amount(Object? value) => rupiahText(value.toString(), language);
    // Display the entered amounts only. Balances come from the server.
    String transferOut(Map<String, Object?> intent) {
      final principal = BigInt.parse(intent['amount'] as String);
      final fee = BigInt.parse(intent['fee'] as String);
      return amount(principal + fee);
    }

    final message = switch (_problem) {
      'ADJUSTMENT_CONFIRMATION_REQUIRED' =>
        preview?['negative_balance_warning'] == true
            ? s.walletNegativeWarning
            : null,
      'NEGATIVE_BALANCE_CONFIRMATION_REQUIRED' => s.walletNegativeWarning,
      'FEATURE_UNAVAILABLE' ||
      'ENTITLEMENT_REQUIRED' ||
      'QUOTA_UNAVAILABLE' => s.walletActionDenied,
      'REVISION_CONFLICT' => s.walletRevisionConflict,
      'NO_BALANCE_CHANGE' => s.walletNoBalanceChange,
      'WALLET_ARCHIVED' => s.walletArchived,
      null => null,
      _ => s.walletSaveFailed,
    };
    return AlertDialog(
      title: Text(title),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_cancel) Text(s.walletCancelMovementWarning),
            if (!_cancel && !_confirming) ...[
              if (_transfer || _options.length > 1)
                _picker(
                  s,
                  _transfer ? s.walletOrigin : s.walletsTitle,
                  _origin,
                  (value) => _origin = value,
                )
              else
                _walletLabel(s.walletsTitle, widget.wallet.name, 'wallet'),
              if (_transfer)
                _picker(
                  s,
                  s.walletDestination,
                  _destination,
                  (value) => _destination = value,
                ),
              if (_transfer && _optionsLoading)
                LinearProgressIndicator(semanticsLabel: s.walletLoading)
              else if (_transfer && _optionsMore)
                TextButton(
                  onPressed: _busy ? null : _loadOptions,
                  child: Text(
                    _optionsFailed ? s.retryIdentity : s.walletLoadMore,
                  ),
                ),
              TextFormField(
                controller: _amount,
                textAlign: TextAlign.center,
                style: CakarTheme.amountEntry(context),
                decoration: CakarTheme.amountDecoration(context).copyWith(
                  labelText: _transfer
                      ? s.walletMovementAmount
                      : s.walletActualBalance,
                ),
                keyboardType: TextInputType.numberWithOptions(
                  signed: !_transfer,
                ),
                validator: (value) {
                  final pattern = _transfer
                      ? r'^[1-9][0-9]{0,18}$'
                      : r'^(0|-?[1-9][0-9]{0,18})$';
                  return RegExp(pattern).hasMatch(value?.trim() ?? '')
                      ? null
                      : s.walletInvalidAmount;
                },
              ),
              if (_transfer)
                TextFormField(
                  controller: _fee,
                  decoration: InputDecoration(labelText: s.walletFee),
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      RegExp(r'^(0|[1-9][0-9]{0,18})?$')
                          .hasMatch(value?.trim() ?? '')
                      ? null
                      : s.walletInvalidAmount,
                ),
              TextFormField(
                controller: _date,
                decoration: InputDecoration(
                  labelText: s.walletEffectiveDate,
                  hintText: 'YYYY-MM-DD',
                ),
                validator: (value) =>
                    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value?.trim() ?? '')
                    ? null
                    : s.walletRequired,
              ),
              if (_transfer)
                TextFormField(
                  controller: _note,
                  decoration: InputDecoration(labelText: s.walletNote),
                  maxLength: 2000,
                ),
            ],
            if (!_confirming && (!_transfer || widget.operation != 'create'))
              TextFormField(
                controller: _reason,
                decoration: InputDecoration(
                  labelText: s.walletReason,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                ),
                maxLength: 200,
                validator: (value) =>
                    !_cancel && (value?.trim().isEmpty ?? true)
                    ? s.walletRequired
                    : null,
              ),
            if (_confirming)
              if (_intent case final Map<String, Object?> intent)
                CakarCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.walletReviewMovement,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      if (_transfer) ...[
                        _walletLabel(
                          s.walletOrigin,
                          _options[intent['origin_wallet_id']] ??
                              widget.wallet.name,
                          'arrow-up-right',
                        ),
                        _walletLabel(
                          s.walletDestination,
                          _options[intent['destination_wallet_id']] ??
                              intent['destination_wallet_id'].toString(),
                          'arrow-down-left',
                        ),
                        const Divider(),
                        Text(
                          '${s.walletMovementAmount}: ${amount(intent['amount'])}',
                        ),
                        Text('${s.walletFee}: ${amount(intent['fee'])}'),
                        Text(
                          '${s.walletTransferOut}: ${transferOut(intent)}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          "${s.walletTransferIn}: ${amount(intent['amount'])}",
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ] else ...[
                        _walletLabel(
                          s.walletsTitle,
                          _options[intent['wallet_id']] ?? widget.wallet.name,
                          'wallet',
                        ),
                        const Divider(),
                        if (preview?['delta'] != null) ...[
                          Text(
                            '${s.walletRecordedBalance}: ${amount(preview!['recorded_balance'])}',
                          ),
                          Text(
                            '${s.walletActualBalance}: ${amount(preview['actual_balance'])}',
                          ),
                          Text('${s.walletDelta}: ${amount(preview['delta'])}'),
                        ],
                      ],
                      Text(
                        '${s.walletEffectiveDate}: ${intent['effective_date']}',
                      ),
                      if (intent['note'] case final String note)
                        Text('${s.walletNote}: $note'),
                      if (intent['reason'] case final String reason)
                        Text('${s.walletReason}: $reason'),
                    ],
                  ),
                ),
            if (_busy) LinearProgressIndicator(semanticsLabel: s.walletLoading),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(message),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(s.cancelDeletion),
        ),
        if (_confirming)
          TextButton(
            onPressed: _busy ? null : _backToForm,
            child: Text(s.catalogBack),
          ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            _confirmation != null || _review || _cancel
                ? s.walletConfirm
                : s.walletReviewMovement,
          ),
        ),
      ],
    );
  }

  Widget _walletLabel(String title, String wallet, String icon) => Row(
    children: [
      ExcludeSemantics(child: Icon(CakarIcons.resolve(icon))),
      const SizedBox(width: 8),
      Expanded(child: Text('$title: $wallet')),
    ],
  );

  Widget _picker(
    AppLocalizations strings,
    String label,
    String? current,
    void Function(String) select,
  ) => DropdownButtonFormField<String>(
    initialValue: current,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: _options.entries
        .map(
          (wallet) =>
              DropdownMenuItem(value: wallet.key, child: Text(wallet.value)),
        )
        .toList(),
    onChanged: _busy
        ? null
        : (value) {
            if (value != null) setState(() => select(value));
          },
    validator: (value) => value == null
        ? strings.walletRequired
        : value == _origin && label == strings.walletDestination
        ? strings.walletDifferent
        : null,
  );
}
