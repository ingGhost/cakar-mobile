import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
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
    final s = AppLocalizations.of(context)!;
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
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(semanticsLabel: s.authLoading),
      ),
    );
  }
}

class _GateForm extends ConsumerStatefulWidget {
  const _GateForm({super.key, required this.exhausted});
  final bool exhausted;

  @override
  ConsumerState<_GateForm> createState() => _GateFormState();
}

class _GateFormState extends ConsumerState<_GateForm> {
  final pin = TextEditingController(), password = TextEditingController();
  bool reset = false, busy = false;
  String? error;

  @override
  void dispose() {
    pin.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool recover) async {
    if (busy) return;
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
        final value = pin.text;
        pin.clear();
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
                Icon(CakarIcons.resolve('lock'), size: 32),
                Text(
                  s.pinLocked,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                if (recover) Text(s.pinReauth),
                if (recover)
                  TextField(
                    controller: password,
                    enabled: !busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(labelText: s.passwordLabel),
                  )
                else
                  TextField(
                    controller: pin,
                    enabled: !busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: s.pinCode),
                  ),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error!)),
                FilledButton(
                  onPressed: busy ? null : () => submit(recover),
                  child: Text(recover ? s.pinReset : s.pinUnlock),
                ),
                if (!recover)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            reset = true;
                            error = null;
                            pin.clear();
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
