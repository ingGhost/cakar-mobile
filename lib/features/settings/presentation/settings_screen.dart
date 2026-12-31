import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/device_settings.dart';
import 'appearance_view_model.dart';
import 'lock_view_model.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool saving = false;
  String? error;

  Future<void> save(Appearance appearance) async {
    if (saving) return;
    final s = AppLocalizations.of(context)!;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref.read(appearanceProvider.notifier).save(appearance);
    } catch (_) {
      if (mounted) setState(() => error = s.settingsFailed);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CakarCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: ref
                    .watch(appearanceProvider)
                    .when(
                      loading: () => [
                        LinearProgressIndicator(semanticsLabel: s.authLoading),
                      ],
                      error: (_, _) => [
                        TextButton(
                          onPressed: () => ref.invalidate(appearanceProvider),
                          child: Text(s.retryIdentity),
                        ),
                      ],
                      data: (value) => [
                        _SettingChoices(
                          label: s.settingsTheme,
                          current: value.theme,
                          options: {
                            'light': s.settingsLight,
                            'dark': s.settingsDark,
                            'system': s.settingsSystem,
                          },
                          onSelected: saving
                              ? null
                              : (theme) => save((
                                  locale: value.locale,
                                  theme: theme,
                                  hide: value.hide,
                                )),
                        ),
                        const SizedBox(height: 16),
                        _SettingChoices(
                          label: s.settingsLanguage,
                          current: value.locale ?? 'system',
                          options: {
                            'id': 'Indonesia',
                            'en': 'English',
                            'system': s.settingsSystem,
                          },
                          onSelected: saving
                              ? null
                              : (locale) => save((
                                  locale: locale == 'system' ? null : locale,
                                  theme: value.theme,
                                  hide: value.hide,
                                )),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(s.settingsHideBalance),
                          value: value.hide,
                          onChanged: saving
                              ? null
                              : (hide) => save((
                                  locale: value.locale,
                                  theme: value.theme,
                                  hide: hide,
                                )),
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(s.displayCurrency),
                          trailing: const Text('IDR'),
                        ),
                        if (saving)
                          LinearProgressIndicator(
                            semanticsLabel: s.authLoading,
                          ),
                        if (error != null)
                          Semantics(liveRegion: true, child: Text(error!)),
                      ],
                    ),
              ),
            ),
            const SizedBox(height: 12),
            CakarCard(child: const PinSettingsTile()),
          ],
        ),
      ),
    );
  }
}

class PinSettingsTile extends ConsumerWidget {
  const PinSettingsTile({this.leading, super.key});
  final Widget? leading;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final lock = ref.watch(lockProvider).asData?.value;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: leading ?? Icon(CakarIcons.resolve('lock')),
      title: Text(s.pinSettings),
      subtitle: Text(lock?.enabled == true ? s.pinEnabled : s.pinDisabled),
      onTap: lock == null
          ? null
          : () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => _PinSettings(lock)),
            ),
    );
  }
}

class _PinSettings extends ConsumerStatefulWidget {
  const _PinSettings(this.lock);
  final DeviceLock lock;
  @override
  ConsumerState<_PinSettings> createState() => _PinSettingsState();
}

class _PinSettingsState extends ConsumerState<_PinSettings> {
  final pin = TextEditingController(),
      confirm = TextEditingController(),
      password = TextEditingController();
  late int seconds = widget.lock.seconds;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    pin.dispose();
    confirm.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool remove) async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    if (password.text.isEmpty ||
        (!remove &&
            (!RegExp(r'^[0-9]{6}$').hasMatch(pin.text) ||
                pin.text != confirm.text))) {
      setState(() => error = s.pinSettingsInvalid);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final secret = password.text;
      final newPin = remove ? null : pin.text;
      password.clear();
      pin.clear();
      confirm.clear();
      await ref
          .read(lockProvider.notifier)
          .change(password: secret, newPin: newPin, seconds: seconds);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => error = s.pinUnable);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    Widget digits(TextEditingController controller, String label) => TextField(
      controller: controller,
      obscureText: true,
      maxLength: 6,
      keyboardType: TextInputType.number,
      enableSuggestions: false,
      autocorrect: false,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.pinSettings)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s.pinReauth),
                const SizedBox(height: 16),
                TextField(
                  controller: password,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: s.passwordLabel),
                ),
                const SizedBox(height: 16),
                digits(pin, s.pinCode),
                digits(confirm, s.pinConfirm),
                DropdownButtonFormField<int>(
                  initialValue: seconds,
                  decoration: InputDecoration(labelText: s.pinDelay),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(s.pinImmediate)),
                    DropdownMenuItem(value: 60, child: Text(s.pinOneMinute)),
                    DropdownMenuItem(value: 300, child: Text(s.pinFiveMinutes)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => seconds = value);
                  },
                ),
                const SizedBox(height: 16),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error!)),
                if (busy)
                  LinearProgressIndicator(semanticsLabel: s.authLoading),
                FilledButton(
                  onPressed: busy ? null : () => submit(false),
                  child: Text(s.walletSave),
                ),
                if (widget.lock.enabled)
                  TextButton(
                    onPressed: busy ? null : () => submit(true),
                    child: Text(s.pinDisable),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingChoices extends StatelessWidget {
  const _SettingChoices({
    required this.label,
    required this.current,
    required this.options,
    required this.onSelected,
  });
  final String label, current;
  final Map<String, String> options;
  final ValueChanged<String>? onSelected;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(label, style: theme.textTheme.titleSmall),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final optionsList = [
                for (final entry in options.entries)
                  Semantics(
                    selected: current == entry.key,
                    inMutuallyExclusiveGroup: true,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: theme.textTheme.labelMedium,
                        backgroundColor: current == entry.key
                            ? theme.colorScheme.surface
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: onSelected == null
                          ? null
                          : () {
                              if (entry.key != current) onSelected!(entry.key);
                            },
                      child: Text(entry.value, textAlign: TextAlign.center),
                    ),
                  ),
              ];
              if (box.maxWidth < MediaQuery.textScalerOf(context).scale(244)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: optionsList,
                );
              }
              return Row(
                children: [
                  for (final item in optionsList) Expanded(child: item),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
