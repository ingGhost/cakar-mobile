import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/identity_repository.dart';

enum IdentityStage { login, verify, profile }

typedef IdentityView = ({
  IdentityStage stage,
  bool registrationAllowed,
  String? email,
});

final identityViewModelProvider =
    AsyncNotifierProvider<IdentityViewModel, IdentityView>(
      IdentityViewModel.new,
    );

class IdentityViewModel extends AsyncNotifier<IdentityView> {
  @override
  Future<IdentityView> build() async {
    final repository = await ref.watch(identityRepositoryProvider.future);
    return _load(repository);
  }

  Future<IdentityView> _load(IdentityRepository repository) async {
    final user = repository.auth.currentUser;
    if (user == null) {
      return (
        stage: IdentityStage.login,
        registrationAllowed: await repository.registrationAllowed(),
        email: null,
      );
    }
    if (!user.emailVerified) {
      return (
        stage: IdentityStage.verify,
        registrationAllowed: false,
        email: null,
      );
    }
    return (
      stage: IdentityStage.profile,
      registrationAllowed: false,
      email: await repository.profile(user),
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
        if (!await repository.registrationAllowed()) {
          throw StateError('Registration disabled.');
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
      return _load(repository);
    });
    if (ref.mounted) state = next;
  }
}
