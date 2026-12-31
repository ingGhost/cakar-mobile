import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../design_system/bootstrap_status.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/data/identity_repository.dart';
import 'lock_view_model.dart';

class DeviceLockGate extends ConsumerStatefulWidget {
  const DeviceLockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<DeviceLockGate> createState() => _DeviceLockGateState();
}

class _DeviceLockGateState extends ConsumerState<DeviceLockGate> {
  late final AppLifecycleListener _lifecycle;
  bool hidden = false;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(lockProvider.notifier).background();
        if (mounted) setState(() => hidden = true);
      },
      onResume: () {
        ref.read(lockProvider.notifier).resume();
        if (mounted) setState(() => hidden = false);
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
    final lock = ref.watch(lockProvider);
    if (lock.asData?.value case final current?) {
      if (!current.locked && !(hidden && current.enabled)) return widget.child;
      if (current.locked) {
        return _GateForm(
          key: ValueKey(current.owner),
          exhausted: current.exhausted,
        );
      }
    }
    if (lock.hasError) {
      if (ref.watch(lockOwnerProvider).asData?.value case final owner?) {
        return _GateForm(key: ValueKey(owner), exhausted: true);
      }
      // Bootstrap remains responsible for displaying login and identity errors.
      if (ref.watch(lockOwnerProvider).hasError) return widget.child;
    }
    return const BootstrapProgress();
  }
}

class _GateForm extends ConsumerStatefulWidget {
  const _GateForm({super.key, required this.exhausted});
  final bool exhausted;

  @override
  ConsumerState<_GateForm> createState() => _GateFormState();
}

class _GateFormState extends ConsumerState<_GateForm> {
  String pin = "";
  final password = TextEditingController();
  bool reset = false, busy = false;
  String? error;

  @override
  void dispose() {
    pin = "";
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool recover) async {
    if (busy || (!recover && pin.length != 6)) return;
    final s = AppLocalizations.of(context)!;
    setState(() {
      busy = true;
      error = null;
    });
    final model = ref.read(lockProvider.notifier);
    try {
      if (recover) {
        final value = password.text;
        password.clear();
        await model.change(password: value);
      } else {
        final value = pin;
        pin = '';
        final result = await model.unlock(value);
        if (mounted && result != 'unlocked') {
          setState(
            () => error = result == 'incorrect' ? s.pinIncorrect : s.pinReauth,
          );
        }
      }
    } catch (_) {
      if (mounted) setState(() => error = s.pinUnable);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final recover = widget.exhausted || reset;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const Center(child: CakarBrandMark(wordmark: true)),
                const SizedBox(height: 20),
                Text(
                  s.pinLocked,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                if (recover) ...[
                  Text(s.pinReauth),
                  const SizedBox(height: 12),
                  TextField(
                    controller: password,
                    enabled: !busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(labelText: s.passwordLabel),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: busy ? null : () => submit(true),
                    child: Text(s.pinReset),
                  ),
                ] else ...[
                  Text(s.enterPinTitle, textAlign: TextAlign.center),
                  Semantics(
                    liveRegion: true,
                    label: s.pinFilled(pin.length),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 10,
                        children: [
                          for (var index = 0; index < 6; index++)
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                color: index < pin.length
                                    ? Theme.of(context).colorScheme.secondary
                                    : Colors.transparent,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  for (final row in ['123', '456', '789', '<0>'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final digit in row.split(''))
                            Expanded(
                              child: switch (digit) {
                                '<' => IconButton.outlined(
                                  tooltip: s.removePinDigit,
                                  onPressed: busy || pin.isEmpty
                                      ? null
                                      : () => setState(
                                          () => pin = pin.substring(
                                            0,
                                            pin.length - 1,
                                          ),
                                        ),
                                  icon: Icon(CakarIcons.resolve('arrow-left')),
                                ),
                                '>' => IconButton.filled(
                                  tooltip: s.pinUnlock,
                                  onPressed: busy || pin.length != 6
                                      ? null
                                      : () => submit(false),
                                  icon: Icon(CakarIcons.resolve('check')),
                                ),
                                _ => OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .surface,
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: busy || pin.length >= 6
                                      ? null
                                      : () => setState(() {
                                          pin += digit;
                                          error = null;
                                        }),
                                  child: Text(digit),
                                ),
                              },
                            ),
                        ],
                      ),
                    ),
                ],
                if (busy)
                  LinearProgressIndicator(semanticsLabel: s.authLoading),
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
                if (!recover)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            reset = true;
                            error = null;
                            pin = '';
                          }),
                    child: Text(s.pinReset),
                  ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final repository = await ref.read(
                            identityRepositoryProvider.future,
                          );
                          await repository.auth.signOut();
                        },
                  child: Text(s.signOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
