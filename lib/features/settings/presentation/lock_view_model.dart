import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../identity/data/identity_repository.dart';
import '../data/device_settings.dart';

final lockOwnerProvider = StreamProvider<String?>((ref) async* {
  final identity = await ref.watch(identityRepositoryProvider.future);
  yield* identity.auth.authStateChanges().map((user) => user?.uid).distinct();
}, retry: (_, _) => null);

typedef DeviceLock = ({
  String? owner,
  bool enabled,
  bool locked,
  int seconds,
  bool exhausted,
});

final lockProvider = AsyncNotifierProvider<LockViewModel, DeviceLock>(
  LockViewModel.new,
  retry: (_, _) => null,
);

class LockViewModel extends AsyncNotifier<DeviceLock> {
  Stopwatch? _background;
  bool _busy = false;
  int _foregroundGeneration = 0;

  @override
  Future<DeviceLock> build() async {
    _background = null;
    final device = ref.watch(deviceSettingsProvider);
    final owner = await ref.watch(lockOwnerProvider.future);
    if (owner == null) {
      return (
        owner: null,
        enabled: false,
        locked: false,
        seconds: 0,
        exhausted: false,
      );
    }
    final status = await device.status(owner);
    return _view(owner, status, locked: status.enabled);
  }

  DeviceLock _view(String owner, PinStatus status, {required bool locked}) => (
    owner: owner,
    enabled: status.enabled,
    locked: locked,
    seconds: status.seconds,
    exhausted: status.exhausted,
  );

  void background() {
    _foregroundGeneration++;
    _background ??= Stopwatch()..start();
    final current = state.asData?.value;
    if (current != null && current.enabled && current.seconds == 0) {
      _requirePin(current);
    }
  }

  void resume() {
    final elapsed = _background?.elapsed;
    _background = null;
    final current = state.asData?.value;
    if (current != null &&
        current.enabled &&
        elapsed != null &&
        elapsed >= Duration(seconds: current.seconds)) {
      _requirePin(current);
    }
  }

  void _requirePin(DeviceLock current) {
    state = AsyncData((
      owner: current.owner,
      enabled: true,
      locked: true,
      seconds: current.seconds,
      exhausted: current.exhausted,
    ));
  }

  Future<String> unlock(String pin) async {
    final current = state.asData?.value;
    final owner = current?.owner;
    if (_busy ||
        current == null ||
        owner == null ||
        current.exhausted ||
        !_pin.hasMatch(pin)) {
      return 'incorrect';
    }
    _busy = true;
    final generation = _foregroundGeneration;
    try {
      final status = await ref.read(deviceSettingsProvider).verify(owner, pin);
      if (!ref.mounted || ref.read(lockOwnerProvider).asData?.value != owner) {
        return 'unavailable';
      }
      // A background transition during verification must not authorize a later foreground session.
      if (status == 'unlocked' &&
          _background == null &&
          generation == _foregroundGeneration) {
        state = AsyncData((
          owner: owner,
          enabled: true,
          locked: false,
          seconds: current.seconds,
          exhausted: false,
        ));
      } else if (status == 'reauthenticate') {
        state = AsyncData((
          owner: owner,
          enabled: true,
          locked: true,
          seconds: current.seconds,
          exhausted: true,
        ));
      }
      return status ?? 'unavailable';
    } finally {
      _busy = false;
    }
  }

  Future<void> change({
    required String password,
    String? newPin,
    int seconds = 0,
  }) async {
    final owner = ref.read(lockOwnerProvider).asData?.value;
    if (owner == null ||
        _busy ||
        password.isEmpty ||
        (newPin != null && !_pin.hasMatch(newPin))) {
      throw StateError('Reauthentication required.');
    }
    _busy = true;
    try {
      final repository = await ref.read(identityRepositoryProvider.future);
      final user = repository.auth.currentUser;
      final email = user?.email;
      if (user == null || user.uid != owner || email == null) {
        throw StateError('Session changed.');
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
      if (!ref.mounted || repository.auth.currentUser?.uid != owner) {
        throw StateError('Session changed.');
      }
      final store = ref.read(deviceSettingsProvider);
      if (newPin == null) {
        await store.clear(owner);
      } else {
        await store.setPin(owner, newPin, seconds);
      }
      if (ref.mounted && repository.auth.currentUser?.uid == owner) {
        final status = await store.status(owner);
        if (ref.mounted && repository.auth.currentUser?.uid == owner) {
          state = AsyncData(
            _view(owner, status, locked: status.enabled && _background != null),
          );
        }
      }
    } finally {
      _busy = false;
    }
  }

  static final _pin = RegExp(r'^[0-9]{6}$');
}
