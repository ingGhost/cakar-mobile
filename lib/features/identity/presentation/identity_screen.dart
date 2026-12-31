import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_access.dart' show androidBuild;
import '../../../design_system/bootstrap_status.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../design_system/cakar_card.dart';
import '../../wallets/presentation/wallet_screen.dart' show FirstWalletForm;
import 'account_profile_panel.dart';
import 'identity_view_model.dart';
import 'optional_update_notice.dart';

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

  Future<void> _confirmSignOut(
    AppLocalizations s,
    IdentityViewModel model,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.signOut),
        content: Text(s.profileSignOutNotice),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(s.cancelDeletion),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(s.signOut),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _signOut(model);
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

  bool _fitsToolbar(BuildContext context, String title) {
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: Theme.of(context).appBarTheme.titleTextStyle,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    try {
      final width =
          MediaQuery.sizeOf(context).width -
          MediaQuery.paddingOf(context).horizontal;
      painter.layout(
        maxWidth: (width - 2 * CakarGeometry.pagePadding).clamp(
          0.0,
          double.infinity,
        ),
      );
      return !painter.didExceedMaxLines && painter.height <= kToolbarHeight;
    } finally {
      painter.dispose();
    }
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
    if (state.isLoading) return const BootstrapProgress();
    final showWordmark =
        stage == IdentityStage.maintenance ||
        (stage == IdentityStage.login && _mode == _Mode.signIn);
    final heading = switch (stage) {
      IdentityStage.login => switch (_mode) {
        _Mode.signIn => strings.welcomeTitle,
        _Mode.register => strings.createTitle,
        _Mode.reset => strings.resetHeading,
      },
      IdentityStage.verify => strings.checkYourEmail,
      IdentityStage.onboarding => strings.firstWalletTitle,
      IdentityStage.profile => null,
      IdentityStage.maintenance => strings.maintenanceHeading,
      IdentityStage.updateRequired => strings.newBuildHeading,
      null => null,
    };
    final screenTitle = state.hasError ? strings.recoveryHeading : title;
    // These states have no navigation controls. Let their full titles scroll
    // with the content when they cannot fit the single-line toolbar.
    final inlineTitle =
        (stage == IdentityStage.onboarding || state.hasError) &&
        !_fitsToolbar(context, screenTitle);
    return Scaffold(
      appBar: inlineTitle
          ? null
          : AppBar(
              title: Text(screenTitle),
              leading: stage == IdentityStage.login && _mode != _Mode.signIn
                  ? BackButton(onPressed: () => _select(_Mode.signIn))
                  : null,
              automaticallyImplyLeading: stage == IdentityStage.profile,
            ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(CakarGeometry.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (inlineTitle) ...[
                      Semantics(
                        header: true,
                        namesRoute: true,
                        child: Text(
                          screenTitle,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (showWordmark) ...[
                      const Center(child: CakarBrandMark(wordmark: true)),
                      const SizedBox(height: 20),
                    ],
                    if (heading != null && heading != title) ...[
                      Text(
                        heading,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                    ],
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
                          child: CakarCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 12,
                              children: [
                                Icon(
                                  CakarIcons.resolve('refresh-cw'),
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                Text(_errorMessage(error, strings)),
                              ],
                            ),
                          ),
                        ),
                        if (_requestId(error) case final id?)
                          Text(strings.supportRequestId(id)),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(identityViewModelProvider),
                          child: Text(strings.retryIdentity),
                        ),
                        if (model.hasSession)
                          TextButton(
                            onPressed: () => _signOut(model),
                            child: Text(strings.signOut),
                          )
                        else if (_mode != _Mode.signIn)
                          TextButton(
                            onPressed: () {
                              _select(_Mode.signIn);
                              ref.invalidate(identityViewModelProvider);
                            },
                            child: Text(strings.signIn),
                          ),
                      ],
                      data: (view) => [
                        const OptionalUpdateNotice(),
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
                            if (_maskedAddress(view.email) case final address?)
                              Text(
                                address,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            const SizedBox(height: 8),
                            Text(strings.verifyInstructions),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: model.recheckVerification,
                              child: Text(strings.verifyRefresh),
                            ),
                            Consumer(
                              builder: (context, ref, _) {
                                final remaining = ref.watch(
                                  verificationCooldownProvider,
                                );
                                return TextButton(
                                  onPressed: remaining == 0
                                      ? model.resendVerification
                                      : null,
                                  child: Text(
                                    remaining == 0
                                        ? strings.verifyResend
                                        : strings.verifyWait(remaining),
                                  ),
                                );
                              },
                            ),
                            TextButton(
                              onPressed: () => _signOut(model),
                              child: Text(strings.signOut),
                            ),
                          ],
                          IdentityStage.onboarding => [
                            Text(strings.onboardingBody),
                            const SizedBox(height: 20),
                            FirstWalletForm(onDone: model.finishOnboarding),
                          ],
                          IdentityStage.profile => [
                            AccountProfilePanel(email: view.email!),
                            const SizedBox(height: 16),
                            if (GoRouter.maybeOf(context) case final router?)
                              OutlinedButton.icon(
                                onPressed: () => router.push('/settings'),
                                icon: Icon(CakarIcons.resolve('settings')),
                                label: Text(strings.settingsTitle),
                              ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => _confirmSignOut(strings, model),
                              child: Text(strings.signOut),
                            ),
                            if (_deletionEnabled)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .error,
                                ),
                                onPressed: () => _deleteAccount(strings, model),
                                icon: Icon(CakarIcons.resolve('trash-2')),
                                label: Text(strings.deleteAccount),
                              ),
                          ],
                          IdentityStage.maintenance ||
                          IdentityStage.updateRequired => [
                            if (view.stage == IdentityStage.updateRequired) ...[
                              Text(
                                strings.buildSummary(
                                  androidBuild,
                                  view.access.latestBuild,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            CakarCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 12,
                                children: [
                                  Icon(
                                    CakarIcons.resolve(
                                      view.stage == IdentityStage.maintenance
                                          ? 'wrench'
                                          : 'download',
                                    ),
                                  ),
                                  Text(
                                    view.stage == IdentityStage.maintenance
                                        ? view.access.maintenanceMessage ??
                                              strings.maintenance
                                        : view.access.updateMessage ??
                                              strings.updateRequired,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (view.stage == IdentityStage.updateRequired)
                              if (view.access.updateUrl case final Uri url)
                                UpdateLink(url: url),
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
        if (_mode == _Mode.reset) ...[
          Text(strings.resetIntro),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: _mode == _Mode.reset
              ? TextInputAction.done
              : TextInputAction.next,
          autocorrect: false,
          decoration: InputDecoration(
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelText: strings.emailLabel,
          ),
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
            autofillHints: [
              _mode == _Mode.register
                  ? AutofillHints.newPassword
                  : AutofillHints.password,
            ],
            textInputAction: _mode == _Mode.register
                ? TextInputAction.next
                : TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              floatingLabelBehavior: FloatingLabelBehavior.always,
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
            decoration: InputDecoration(
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelText: strings.confirmPassword,
            ),
            validator: (value) =>
                value == _password.text ? null : strings.passwordMismatch,
          ),
        ],
        if (_mode == _Mode.signIn)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _select(_Mode.reset),
              child: Text(strings.resetPassword),
            ),
          )
        else
          const SizedBox(height: 16),
        FilledButton(
          onPressed:
              _resetBusy || (_mode == _Mode.register && !registrationAllowed)
              ? null
              : () => _submit(strings, model),
          child: Text(_mode == _Mode.reset ? strings.sendReset : title),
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
  bool _acknowledged = false;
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
      title: Text(strings.profileExitQuestion),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: Text(strings.deletionWarning),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelText: strings.passwordLabel,
              ),
              validator: (value) =>
                  (value?.isEmpty ?? true) ? strings.passwordRequired : null,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _acknowledged,
              onChanged: (checked) =>
                  setState(() => _acknowledged = checked == true),
              title: Text(strings.deletionAcknowledgement),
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
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: !_acknowledged
              ? null
              : () {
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

String? _maskedAddress(String? email) {
  if (email == null) return null;
  final parts = email.split('@');
  if (parts.length != 2 || parts.any((part) => part.isEmpty)) return null;
  final prefix = parts.first.characters;
  return '${prefix.length > 1 ? prefix.first : ''}•••@${parts.last}';
}
