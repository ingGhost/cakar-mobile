import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'identity_view_model.dart';

enum _Mode { signIn, register, reset }

class IdentityScreen extends ConsumerStatefulWidget {
  const IdentityScreen({super.key});

  @override
  ConsumerState<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends ConsumerState<IdentityScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  var _mode = _Mode.signIn;
  var _resetBusy = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!ref.read(identityViewModelProvider).isLoading) {
          ref.invalidate(identityViewModelProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _select(_Mode mode) {
    _password.clear();
    setState(() => _mode = mode);
  }

  Future<void> _signOut(IdentityViewModel model) async {
    _email.clear();
    _select(_Mode.signIn);
    await model.signOut();
  }

  Future<void> _submit(
    AppLocalizations strings,
    IdentityViewModel model,
  ) async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final email = _email.text.trim();
    final password = _password.text;
    _password.clear();
    switch (_mode) {
      case _Mode.signIn:
        await model.signIn(email, password);
      case _Mode.register:
        await model.register(email, password);
      case _Mode.reset:
        setState(() => _resetBusy = true);
        try {
          await model.reset(email);
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(strings.resetSent)));
            _select(_Mode.signIn);
          }
        } on Exception {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(strings.identityError)));
          }
        } finally {
          if (mounted) setState(() => _resetBusy = false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final model = ref.read(identityViewModelProvider.notifier);
    final state = ref.watch(identityViewModelProvider);
    final title = switch (state.asData?.value.stage) {
      IdentityStage.verify => strings.verifyEmail,
      IdentityStage.profile => strings.profileTitle,
      _ => switch (_mode) {
        _Mode.signIn => strings.signIn,
        _Mode.register => strings.register,
        _Mode.reset => strings.resetPassword,
      },
    };
    return Scaffold(
      appBar: AppBar(title: Text(strings.appTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(CakarGeometry.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: CakarCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CakarIcon('lock', label: title),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    ...state.when(
                      loading: () => [
                        LinearProgressIndicator(
                          semanticsLabel: strings.authLoading,
                        ),
                      ],
                      error: (error, _) => [
                        Text(_errorMessage(error, strings)),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(identityViewModelProvider),
                          child: Text(strings.retryIdentity),
                        ),
                        TextButton(
                          onPressed: () => _signOut(model),
                          child: Text(strings.signOut),
                        ),
                      ],
                      data: (view) => switch (view.stage) {
                        IdentityStage.login => [
                          _loginForm(
                            strings,
                            view.registrationAllowed,
                            title,
                            model,
                          ),
                        ],
                        IdentityStage.verify => [
                          Text(strings.verifyInstructions),
                          FilledButton(
                            onPressed: model.recheckVerification,
                            child: Text(strings.verifyRefresh),
                          ),
                          TextButton(
                            onPressed: model.resendVerification,
                            child: Text(strings.verifyResend),
                          ),
                          TextButton(
                            onPressed: () => _signOut(model),
                            child: Text(strings.signOut),
                          ),
                        ],
                        IdentityStage.profile => [
                          Text(view.email!),
                          TextButton(
                            onPressed: () => _signOut(model),
                            child: Text(strings.signOut),
                          ),
                        ],
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _errorMessage(Object error, AppLocalizations strings) {
    final problem = error is DioException ? error.response?.data : null;
    return switch (problem is Map ? problem['code'] : null) {
      'MAINTENANCE_MODE' => strings.maintenance,
      'APP_UPDATE_REQUIRED' => strings.updateRequired,
      'ACCOUNT_UNAVAILABLE' => strings.accountUnavailable,
      _ => strings.identityError,
    };
  }

  Widget _loginForm(
    AppLocalizations strings,
    bool registrationAllowed,
    String title,
    IdentityViewModel model,
  ) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: InputDecoration(labelText: strings.emailLabel),
          validator: (value) =>
              value != null &&
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
              ? null
              : strings.emailInvalid,
        ),
        if (_mode != _Mode.reset) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            autocorrect: false,
            decoration: InputDecoration(labelText: strings.passwordLabel),
            validator: (value) => value == null || value.isEmpty
                ? strings.passwordRequired
                : null,
          ),
        ],
        if (_mode == _Mode.register) ...[
          const SizedBox(height: 12),
          TextFormField(
            obscureText: true,
            autocorrect: false,
            decoration: InputDecoration(labelText: strings.confirmPassword),
            validator: (value) =>
                value == _password.text ? null : strings.passwordMismatch,
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed:
              _resetBusy || (_mode == _Mode.register && !registrationAllowed)
              ? null
              : () => _submit(strings, model),
          child: Text(title),
        ),
        if (_mode != _Mode.signIn)
          TextButton(
            onPressed: () => _select(_Mode.signIn),
            child: Text(strings.signIn),
          )
        else ...[
          if (registrationAllowed)
            TextButton(
              onPressed: () => _select(_Mode.register),
              child: Text(strings.register),
            ),
          TextButton(
            onPressed: () => _select(_Mode.reset),
            child: Text(strings.resetPassword),
          ),
        ],
      ],
    ),
  );
}
