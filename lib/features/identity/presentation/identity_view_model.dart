import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_access.dart';
import '../data/identity_repository.dart';

enum IdentityStage { login, verify, profile, maintenance, updateRequired }

typedef IdentityView = ({
  IdentityStage stage,
  bool registrationAllowed,
  String? email,
  bool signedIn,
  AppAccessConfig access,
});

final identityViewModelProvider =
    AsyncNotifierProvider<IdentityViewModel, IdentityView>(
      IdentityViewModel.new,
    );

class IdentityViewModel extends AsyncNotifier<IdentityView> {
  @override
  Future<IdentityView> build() async {
    final loadAccess = ref.watch(appAccessLoaderProvider);
    final access = await loadAccess();
    final blocked = _blocked(access, true);
    if (blocked != null) return blocked;

    final repository = await ref.read(identityRepositoryProvider.future);
    return _load(repository, access);
  }

  Future<IdentityView> _load(
    IdentityRepository repository,
    AppAccessConfig access,
  ) async {
    final user = repository.auth.currentUser;
    final blocked = _blocked(access, user != null);
    if (blocked != null) return blocked;
    if (user == null) {
      return (
        stage: IdentityStage.login,
        registrationAllowed: access.registrationAllowed,
        email: null,
        signedIn: false,
        access: access,
      );
    }
    if (!user.emailVerified) {
      return (
        stage: IdentityStage.verify,
        registrationAllowed: false,
        email: null,
        signedIn: true,
        access: access,
      );
    }
    try {
      return (
        stage: IdentityStage.profile,
        registrationAllowed: false,
        email: await repository.profile(user),
        signedIn: true,
        access: access,
      );
    } on DioException catch (error) {
      final problem = error.response?.data;
      if (problem is Map &&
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

  Future<void> register(String email, String password) =>
      _change((repository) async {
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
      });

  Future<void> resendVerification() => _change((repository) async {
    await repository.auth.currentUser?.sendEmailVerification();
  });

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
      await repository.auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  Future<void> _change(Future<void> Function(IdentityRepository) action) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final next = await AsyncValue.guard(() async {
      final repository = await ref.read(identityRepositoryProvider.future);
      await action(repository);
      return _load(repository, await ref.read(appAccessLoaderProvider)());
    });
    if (ref.mounted) state = next;
  }
}
