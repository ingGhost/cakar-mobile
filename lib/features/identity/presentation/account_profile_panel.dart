import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/private_api.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_status_pill.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/account_profile.dart';
import 'identity_view_model.dart';

class AccountProfilePanel extends ConsumerWidget {
  const AccountProfilePanel({required this.email, super.key});

  final String email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return ref
        .watch(accountProfileProvider)
        .when(
          loading: () => CakarCard(
            child: LinearProgressIndicator(semanticsLabel: s.profileTitle),
          ),
          error: (_, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(email),
              CakarContentState(
                icon: 'user',
                message: s.profileLoadFailed,
                action: TextButton(
                  onPressed: () => ref.invalidate(accountProfileProvider),
                  child: Text(s.retryIdentity),
                ),
              ),
            ],
          ),
          data: (profile) {
            final active = profile.status == 'active';
            return CakarCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(
                    profile.name ?? s.profileTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [Text(s.emailLabel), Text(profile.email)],
                  ),
                  const Divider(height: 1),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(s.profileStateLabel),
                      CakarStatusPill(
                        active ? s.profileActive : s.accountUnavailable,
                        tone: active
                            ? CakarStatusTone.positive
                            : CakarStatusTone.warning,
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  Text('${s.profileTimezone} · ${profile.timezone}'),
                  Text(
                    '${s.profilePlan} · ${switch (profile.planKey) {
                      'free' => 'Free',
                      final String key => key,
                      null => s.profilePlanUnavailable,
                    }}',
                  ),
                  if (active)
                    OutlinedButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => _EditProfile(profile),
                      ),
                      icon: Icon(CakarIcons.resolve('pencil')),
                      label: Text(s.profileEdit),
                    ),
                ],
              ),
            );
          },
        );
  }
}

class _EditProfile extends ConsumerStatefulWidget {
  const _EditProfile(this.profile);

  final AccountProfile profile;

  @override
  ConsumerState<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<_EditProfile> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.profile.name);
  late final timezone = TextEditingController(text: widget.profile.timezone);
  String? error;
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    timezone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() {
      error = null;
      saving = true;
    });
    final s = AppLocalizations.of(context)!;
    try {
      final api = await ref.read(privateApiProvider.future);
      await AccountProfile.save(api, name.text.trim(), timezone.text.trim());
      if (!mounted) return;
      ref.invalidate(accountProfileProvider);
      if (widget.profile.timezone != timezone.text.trim() ||
          (widget.profile.name ?? "") != name.text.trim()) {
        ref.invalidate(identityViewModelProvider);
      }
      Navigator.pop(context);
    } on DioException catch (failure) {
      if (!mounted) return;
      final problem = failure.response?.data;
      final errors = problem is Map ? problem['errors'] : null;
      setState(() {
        error = errors is Map && errors.containsKey('timezone')
            ? s.profileTimezoneInvalid
            : s.settingsFailed;
      });
    } catch (_) {
      if (mounted) setState(() => error = s.settingsFailed);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: Text(s.profileEdit),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              TextFormField(
                controller: name,
                enabled: !saving,
                maxLength: 200,
                decoration: InputDecoration(labelText: s.profileDisplayName),
              ),
              TextFormField(
                controller: timezone,
                enabled: !saving,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: s.profileTimezone,
                  hintText: 'Asia/Jakarta',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? s.profileTimezoneInvalid
                    : null,
              ),
              if (error case final message?)
                Semantics(liveRegion: true, child: Text(message)),
              if (saving)
                LinearProgressIndicator(semanticsLabel: s.authLoading),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(s.cancelDeletion),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(s.walletSave),
          ),
        ],
      ),
    );
  }
}
