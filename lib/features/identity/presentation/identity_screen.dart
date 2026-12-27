import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../design_system/bootstrap_status.dart';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../reports/presentation/dashboard_panel.dart';
import '../../reports/presentation/dashboard_view_model.dart';
import '../data/app_access.dart';
import 'identity_view_model.dart';

enum _Mode { signIn, register, reset }

const _deletionEnabled = bool.fromEnvironment('CAKAR_ACCOUNT_DELETION_ENABLED');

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
  var _showPassword = false;
  int? _dismissedBuild;
  Timer? _configRefresh;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _refresh();
        _scheduleRefresh();
      },
      onHide: () => _configRefresh?.cancel(),
    );
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    _configRefresh?.cancel();
    _configRefresh = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _refresh(),
    );
  }

  void _refresh() {
    if (!ref.read(identityViewModelProvider).isLoading) {
      ref.invalidate(identityViewModelProvider);
    }
  }

  @override
  void dispose() {
    _configRefresh?.cancel();
    _lifecycle.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _select(_Mode mode) {
    _password.clear();
    setState(() {
      _mode = mode;
      _showPassword = false;
    });
  }

  Future<void> _signOut(IdentityViewModel model) async {
    _email.clear();
    _select(_Mode.signIn);
    await model.signOut();
  }

  Future<void> _deleteAccount(
    AppLocalizations strings,
    IdentityViewModel model,
  ) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _DeleteAccountDialog(),
    );
    if (password == null || !mounted) return;

    final accepted = await model.requestDeletion(password);
    if (!mounted) return;
    if (accepted) _email.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accepted ? strings.deletionAccepted : strings.deletionUnavailable,
        ),
      ),
    );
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

  Future<void> _openFeature(GoRouter router, String path) async {
    await router.push(path);
    if (mounted) ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final model = ref.read(identityViewModelProvider.notifier);
    final state = ref.watch(identityViewModelProvider);
    final stage = state.asData?.value.stage;
    final title = switch (stage) {
      IdentityStage.verify => strings.verifyEmail,
      IdentityStage.profile => strings.profileTitle,
      IdentityStage.onboarding => strings.onboardingTitle,
      IdentityStage.maintenance => strings.maintenanceTitle,
      IdentityStage.updateRequired => strings.updateRequiredTitle,
      _ => switch (_mode) {
        _Mode.signIn => strings.signIn,
        _Mode.register => strings.register,
        _Mode.reset => strings.resetPassword,
      },
    };
    final icon = switch (stage) {
      IdentityStage.maintenance => 'wrench',
      IdentityStage.updateRequired => 'download',
      _ => 'lock',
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
                    if (stage == null ||
                        stage == IdentityStage.login ||
                        stage == IdentityStage.onboarding)
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: CakarBrandMark(),
                      )
                    else
                      CakarIcon(icon, label: title),
                    const SizedBox(height: 16),
                    Text(
                      state.isLoading ? strings.authLoading : title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    ...state.when(
                      skipLoadingOnRefresh: false,
                      loading: () => [
                        LinearProgressIndicator(
                          semanticsLabel: strings.authLoading,
                        ),
                      ],
                      error: (error, _) => [
                        Semantics(
                          liveRegion: true,
                          child: Text(_errorMessage(error, strings)),
                        ),
                        if (_requestId(error) case final id?)
                          Text(strings.supportRequestId(id)),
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
                      data: (view) => [
                        if (view.access.accessFor(androidBuild) ==
                                AppAccess.available &&
                            view.access.latestBuild > androidBuild &&
                            _dismissedBuild != view.access.latestBuild)
                          _optionalUpdate(strings, view.access),
                        ...switch (view.stage) {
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
                          IdentityStage.onboarding => [
                            Text(strings.onboardingBody),
                            if (GoRouter.maybeOf(context) case final router?)
                              FilledButton(
                                onPressed: () {
                                  model.finishOnboarding();
                                  router.push('/wallets');
                                },
                                child: Text(strings.onboardingWallets),
                              ),
                            TextButton(
                              onPressed: model.finishOnboarding,
                              child: Text(strings.onboardingSkip),
                            ),
                          ],
                          IdentityStage.profile => [
                            if (GoRouter.maybeOf(context) != null)
                              const DashboardPanel(),
                            Text(view.email!),
                            if (GoRouter.maybeOf(context) case final router?)
                              FilledButton.icon(
                                onPressed: () =>
                                    _openFeature(router, '/wallets'),
                                icon: Icon(CakarIcons.resolve('wallet')),
                                label: Text(strings.walletsTitle),
                              ),
                            if (GoRouter.maybeOf(context) case final router?)
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _openFeature(router, '/catalog'),
                                icon: Icon(CakarIcons.resolve('tags')),
                                label: Text(strings.catalogTitle),
                              ),
                            if (GoRouter.maybeOf(context) case final router?)
                              FilledButton.icon(
                                onPressed: () =>
                                    _openFeature(router, '/transactions'),
                                icon: Icon(CakarIcons.resolve('receipt')),
                                label: Text(strings.trxTitle),
                              ),
                            if (GoRouter.maybeOf(context) case final router?)
                              OutlinedButton.icon(
                                onPressed: () => _openFeature(router, '/debts'),
                                icon: Icon(CakarIcons.resolve('hand-coins')),
                                label: Text(strings.debtTitle),
                              ),
                            if (GoRouter.maybeOf(context) case final router?)
                              OutlinedButton.icon(
                                onPressed: () => _openFeature(router, '/bills'),
                                icon: Icon(
                                  CakarIcons.resolve('calendar-check'),
                                ),
                                label: Text(strings.billTitle),
                              ),
                            if (_deletionEnabled)
                              TextButton.icon(
                                onPressed: () => _deleteAccount(strings, model),
                                icon: Icon(CakarIcons.resolve('trash-2')),
                                label: Text(strings.deleteAccount),
                              ),
                            TextButton(
                              onPressed: () => _signOut(model),
                              child: Text(strings.signOut),
                            ),
                          ],
                          IdentityStage.maintenance ||
                          IdentityStage.updateRequired => [
                            Text(
                              view.stage == IdentityStage.maintenance
                                  ? view.access.maintenanceMessage ??
                                        strings.maintenance
                                  : view.access.updateMessage ??
                                        strings.updateRequired,
                            ),
                            if (view.stage == IdentityStage.updateRequired)
                              if (view.access.updateUrl case final Uri url)
                                _updateLink(strings, url),
                            FilledButton(
                              onPressed: _refresh,
                              child: Text(strings.retryIdentity),
                            ),
                            if (view.signedIn)
                              TextButton(
                                onPressed: () => _signOut(model),
                                child: Text(strings.signOut),
                              ),
                          ],
                        },
                      ],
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

  Widget _optionalUpdate(AppLocalizations strings, AppAccessConfig access) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CakarIcon('download', label: strings.optionalUpdate),
          Text(access.updateMessage ?? strings.optionalUpdate),
          if (access.updateUrl case final Uri url) _updateLink(strings, url),
          TextButton(
            onPressed: () =>
                setState(() => _dismissedBuild = access.latestBuild),
            child: Text(strings.updateLater),
          ),
          const Divider(),
        ],
      );

  Widget _updateLink(AppLocalizations strings, Uri url) => TextButton.icon(
    icon: Icon(CakarIcons.resolve('link')),
    label: Text(strings.copyUpdateLink),
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: url.toString()));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.updateLinkCopied)));
      }
    },
  );

  String _errorMessage(Object error, AppLocalizations strings) {
    if (error is TimeoutException ||
        (error is DioException &&
            const {
              DioExceptionType.connectionTimeout,
              DioExceptionType.sendTimeout,
              DioExceptionType.receiveTimeout,
            }.contains(error.type))) {
      return strings.requestTimeout;
    }
    if ((error is DioException &&
            error.type == DioExceptionType.connectionError) ||
        (error is FirebaseAuthException &&
            error.code == 'network-request-failed')) {
      return strings.networkUnavailable;
    }
    if (error is FirebaseAuthException &&
        const {
          'invalid-credential',
          'wrong-password',
          'user-not-found',
          'invalid-email',
        }.contains(error.code)) {
      return strings.loginRejected;
    }
    final problem = error is DioException ? error.response?.data : null;
    return switch (problem is Map ? problem['code'] : null) {
      'MAINTENANCE_MODE' => strings.maintenance,
      'APP_UPDATE_REQUIRED' => strings.updateRequired,
      'ACCOUNT_UNAVAILABLE' || 'ACCOUNT_DISABLED' => strings.accountUnavailable,
      _ => strings.identityError,
    };
  }

  String? _requestId(Object error) {
    if (error is! DioException) return null;
    final values = error.response?.headers['x-request-id'];
    final id = values?.length == 1 ? values!.single : null;
    return id != null && RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id) ? id : null;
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
            obscureText: !_showPassword,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: strings.passwordLabel,
              suffixIcon: IconButton(
                tooltip: _showPassword
                    ? strings.hidePassword
                    : strings.showPassword,
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  CakarIcons.resolve(_showPassword ? 'eye-off' : 'eye'),
                ),
              ),
            ),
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

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.deleteAccount),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.deletionWarning),
            TextFormField(
              controller: _password,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: strings.passwordLabel),
              validator: (value) =>
                  (value?.isEmpty ?? true) ? strings.passwordRequired : null,
            ),
          ],
        ),
      ),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancelDeletion),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_password.text);
            }
          },
          child: Text(strings.confirmDeletion),
        ),
      ],
    );
  }
}
