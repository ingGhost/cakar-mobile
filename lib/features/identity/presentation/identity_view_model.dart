import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_access.dart';
import '../data/identity_repository.dart';

enum IdentityStage {
  login,
  verify,
  onboarding,
  profile,
  maintenance,
  updateRequired,
}

typedef IdentityView = ({
  IdentityStage stage,
  String? displayName,
  bool registrationAllowed,
  String? email,
  String? timezone,
  bool signedIn,
  AppAccessConfig access,
});

DateTime businessDateAt(DateTime instant, String timezone) {
  if (!tz.timeZoneDatabase.isInitialized) tz.initializeTimeZones();
  final local = tz.TZDateTime.from(instant, tz.getLocation(timezone));
  return DateTime(local.year, local.month, local.day);
}

DateTime businessToday(WidgetRef ref) {
  final profile = ref.read(identityViewModelProvider).value;
  return businessDateAt(DateTime.now(), profile?.timezone ?? 'Asia/Jakarta');
}

final identityViewModelProvider =
    AsyncNotifierProvider<IdentityViewModel, IdentityView>(
      IdentityViewModel.new,
      retry: (_, _) => null,
    );

// Auth refreshes invalidate the identity model. Keep the client-side
// cooldown alive across those rebuilds. Firebase enforces server limits.
final verificationCooldownProvider =
    NotifierProvider<VerificationCooldown, int>(VerificationCooldown.new);

class VerificationCooldown extends Notifier<int> {
  Timer? _timer;
  @override
  int build() {
    ref.onDispose(() => _timer?.cancel());
    return 0;
  }

  void start() {
    _timer?.cancel();
    state = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      state = (60 - timer.tick).clamp(0, 60);
      if (state == 0) timer.cancel();
    });
  }
}

class IdentityViewModel extends AsyncNotifier<IdentityView> {
  String? _newOwner;
  bool _knownSignedIn = false;
  bool get hasSession => _knownSignedIn;
  static const _deadline = Duration(seconds: 15);

  @override
  Future<IdentityView> build() {
    final loadAccess = ref.watch(appAccessLoaderProvider);
    final cancel = CancelToken();
    final measure = Stopwatch()..start();
    StreamSubscription<User?>? changes;
    ref.onDispose(() {
      cancel.cancel();
      unawaited(changes?.cancel());
    });
    Future<IdentityView> boot() async {
      final access = await loadAccess();
      if (cancel.isCancelled) throw TimeoutException('Bootstrap cancelled.');
      final blocked = _blocked(access, _knownSignedIn);
      if (blocked != null) return blocked;

      final repository = await ref.read(identityRepositoryProvider.future);
      final restored = await repository.auth.authStateChanges().first;
      if (cancel.isCancelled) throw TimeoutException('Bootstrap cancelled.');
      _knownSignedIn = restored != null;
      var uid = restored?.uid;
      changes = repository.auth.authStateChanges().listen((user) {
        if (user?.uid == uid) return;
        uid = user?.uid;
        _knownSignedIn = user != null;
        if (ref.mounted && !state.isLoading) ref.invalidateSelf();
      });
      return _load(repository, access, cancel: cancel);
    }

    return boot()
        .timeout(
          _deadline,
          onTimeout: () {
            cancel.cancel();
            unawaited(changes?.cancel());
            throw TimeoutException('Bootstrap deadline.');
          },
        )
        .then(
          (view) {
            if (kDebugMode) {
              debugPrint(
                'CAKAR boot ${view.stage.name} ${measure.elapsedMilliseconds}ms',
              );
            }
            return view;
          },
          onError: (Object error, StackTrace stack) {
            if (kDebugMode) {
              debugPrint(
                'CAKAR boot failed ${error.runtimeType} ${measure.elapsedMilliseconds}ms',
              );
            }
            Error.throwWithStackTrace(error, stack);
          },
        );
  }

  Future<IdentityView> _load(
    IdentityRepository repository,
    AppAccessConfig access, {
    CancelToken? cancel,
  }) async {
    final user = repository.auth.currentUser;
    final blocked = _blocked(access, user != null);
    if (blocked != null) return blocked;
    if (user == null) {
      _newOwner = null;
      return (
        stage: IdentityStage.login,
        registrationAllowed: access.registrationAllowed,
        email: null,
        timezone: null,
        displayName: null,
        signedIn: false,
        access: access,
      );
    }
    if (!user.emailVerified) {
      return (
        stage: IdentityStage.verify,
        registrationAllowed: false,
        email: user.email,
        timezone: null,
        displayName: null,
        signedIn: true,
        access: access,
      );
    }
    try {
      final profile = await repository.profile(user, cancelToken: cancel);
      if (cancel?.isCancelled == true) {
        throw TimeoutException('Bootstrap cancelled.');
      }
      if (profile.provisioned) _newOwner = user.uid;
      return (
        stage: _newOwner == user.uid
            ? IdentityStage.onboarding
            : IdentityStage.profile,
        registrationAllowed: false,
        email: profile.email,
        timezone: profile.timezone,
        displayName: profile.displayName,
        signedIn: true,
        access: access,
      );
    } on FirebaseAuthException catch (error) {
      const expired = {
        'invalid-user-token',
        'user-token-expired',
        'user-disabled',
        'user-not-found',
      };
      if (!expired.contains(error.code) || cancel?.isCancelled == true) rethrow;
      if (repository.auth.currentUser?.uid == user.uid) {
        await repository.auth.signOut();
      }
      if (repository.auth.currentUser != null) rethrow;
      return _load(repository, access, cancel: cancel);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 &&
          cancel?.isCancelled != true &&
          repository.auth.currentUser?.uid == user.uid) {
        await repository.auth.signOut();
        return _load(repository, access, cancel: cancel);
      }
      final problem = error.response?.data;
      if (cancel?.isCancelled != true &&
          problem is Map &&
          const {
            'MAINTENANCE_MODE',
            'APP_UPDATE_REQUIRED',
          }.contains(problem['code'])) {
        final latest = _blocked(
          await ref.read(appAccessLoaderProvider)(),
          true,
        );
        if (latest != null) return latest;
      }
      rethrow;
    }
  }

  IdentityView? _blocked(AppAccessConfig access, bool signedIn) {
    final stage = switch (access.accessFor(androidBuild)) {
      AppAccess.available => null,
      AppAccess.maintenance => IdentityStage.maintenance,
      AppAccess.updateRequired => IdentityStage.updateRequired,
    };
    if (stage == null) return null;
    return (
      stage: stage,
      registrationAllowed: false,
      email: null,
      timezone: null,
      displayName: null,
      signedIn: signedIn,
      access: access,
    );
  }

  Future<void> signIn(String email, String password) => _change(
    (repository) => repository.auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    ),
  );

  Future<void> register(String email, String password) => _change((
    repository,
  ) async {
    final config = await ref.read(appAccessLoaderProvider)();
    if (config.accessFor(androidBuild) != AppAccess.available ||
        !config.registrationAllowed) {
      return;
    }
    final credential = await repository.auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user?.sendEmailVerification();
    if (ref.mounted) ref.read(verificationCooldownProvider.notifier).start();
  });

  Future<void> resendVerification() async {
    if (state.asData?.value.stage != IdentityStage.verify ||
        ref.read(verificationCooldownProvider) > 0) {
      return;
    }
    await _change((repository) async {
      final user = repository.auth.currentUser;
      if (user == null || user.emailVerified || !ref.mounted) return;
      ref.read(verificationCooldownProvider.notifier).start();
      await user.sendEmailVerification();
    });
  }

  void finishOnboarding() {
    final current = state.asData?.value;
    if (current == null || current.stage != IdentityStage.onboarding) return;
    _newOwner = null;
    state = AsyncData((
      stage: IdentityStage.profile,
      registrationAllowed: false,
      email: current.email,
      timezone: current.timezone,
      displayName: current.displayName,
      signedIn: true,
      access: current.access,
    ));
  }

  Future<void> recheckVerification() => _change((repository) async {
    await repository.auth.currentUser?.reload();
    final current = repository.auth.currentUser;
    if (current?.emailVerified == true) await current?.getIdToken(true);
  });

  Future<void> signOut() => _change((repository) => repository.auth.signOut());

  Future<bool> requestDeletion(String password) async {
    if (state.isLoading || state.asData?.value.stage != IdentityStage.profile) {
      return false;
    }
    state = const AsyncLoading();
    try {
      final repository = await ref.read(identityRepositoryProvider.future);
      await repository.requestDeletion(password);
      return true;
    } on Exception {
      return false;
    } on StateError {
      return false;
    } finally {
      if (ref.mounted) ref.invalidateSelf();
    }
  }

  Future<void> reset(String email) async {
    final repository = await ref.read(identityRepositoryProvider.future);
    try {
      await repository.auth
          .sendPasswordResetEmail(email: email)
          .timeout(_deadline);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  Future<void> _change(Future<void> Function(IdentityRepository) action) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    try {
      final repository = await ref.read(identityRepositoryProvider.future);
      await action(repository).timeout(_deadline);
      if (ref.mounted) ref.invalidateSelf();
    } on Object catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
    }
  }
}
