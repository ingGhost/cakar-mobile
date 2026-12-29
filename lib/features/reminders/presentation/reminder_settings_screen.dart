import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/collection_loading.dart';
import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_content_state.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/device_notifications.dart';
import '../data/reminder_repository.dart';
import 'reminder_lifecycle.dart';

final reminderPreferencesProvider =
    FutureProvider.autoDispose<ReminderPreferences>(
      (ref) async =>
          (await ref.watch(reminderRepositoryProvider.future)).preferences(),
      retry: (_, _) => null,
    );

final reminderPermissionProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(deviceNotificationsProvider).allowed(),
  retry: (_, _) => null,
);

class ReminderSettingsScreen extends ConsumerStatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  ConsumerState<ReminderSettingsScreen> createState() =>
      _ReminderSettingsState();
}

class _ReminderSettingsState extends ConsumerState<ReminderSettingsScreen> {
  bool busy = false;
  String? error;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(reminderPermissionProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    final s = AppLocalizations.of(context)!;
    setState(() => error = null);
    try {
      final opened = await ref.read(deviceNotificationsProvider).openSettings();
      if (!opened && mounted) setState(() => error = s.reminderSettingsFailed);
    } catch (_) {
      if (mounted) setState(() => error = s.reminderSettingsFailed);
    }
  }

  Future<void> save(Map<String, Object?> patch, {bool enable = false}) async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = await ref.read(reminderRepositoryProvider.future);
      await repo.save(patch);
      if (!mounted) return;
      ref.invalidate(reminderPreferencesProvider);
      if (enable &&
          !await ref.read(deviceNotificationsProvider).allowed() &&
          mounted) {
        await ref.read(deviceNotificationsProvider).requestPermission();
      }
      if (mounted) {
        ref.invalidate(reminderPermissionProvider);
        ref.read(reminderRefreshProvider.notifier).request();
      }
    } catch (_) {
      if (mounted) setState(() => error = s.settingsFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> time(String key, String selected) async {
    final [hour, minute] = selected.split(':').map(int.parse).toList();
    final chosen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (chosen != null && mounted) {
      await save({
        key:
            '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final allowed = ref.watch(reminderPermissionProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(s.remindersTitle)),
      body: SafeArea(
        child: ref
            .watch(reminderPreferencesProvider)
            .when(
              loading: () => CollectionLoading(label: s.remindersTitle),
              error: (_, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CakarContentState(
                    icon: 'bell',
                    message: s.reportUnavailable,
                    action: TextButton(
                      onPressed: () =>
                          ref.invalidate(reminderPreferencesProvider),
                      child: Text(s.retryIdentity),
                    ),
                  ),
                ],
              ),
              data: (value) => AbsorbPointer(
                absorbing: busy,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(s.reminderCaveat),
                    if (value.enabled && allowed == false)
                      CakarContentState(
                        icon: 'bell',
                        message: s.reminderPermissionDenied,
                        action: TextButton(
                          onPressed: _openSettings,
                          child: Text(s.reminderOpenSettings),
                        ),
                      ),
                    const SizedBox(height: 12),
                    CakarCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (key, label, enabled) in [
                            ('due_bill_enabled', s.reminderBills, value.bill),
                            ('due_debt_enabled', s.reminderDebts, value.debt),
                          ])
                            SwitchListTile(
                              title: Text(label),
                              value: enabled,
                              onChanged: (flag) =>
                                  save({key: flag}, enable: flag),
                            ),
                          ListTile(
                            title: Text(s.reminderDueTime),
                            subtitle: Text(value.dueTime),
                            onTap: () => time('due_time', value.dueTime),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final offset in [3, 1, 0])
                                FilterChip(
                                  label: Text(
                                    offset == 0
                                        ? s.reminderDueToday
                                        : s.reminderDaysBefore(offset),
                                  ),
                                  selected: value.offsets.contains(offset),
                                  onSelected:
                                      !value.offsets.contains(offset) ||
                                          value.offsets.length > 1
                                      ? (selected) {
                                          final next = {...value.offsets};
                                          if (selected) {
                                            next.add(offset);
                                          } else {
                                            next.remove(offset);
                                          }
                                          save({'due_offsets': next.toList()});
                                        }
                                      : null,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CakarCard(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: Text(s.reminderDaily),
                            value: value.daily,
                            onChanged: (flag) =>
                                save({'daily_enabled': flag}, enable: flag),
                          ),
                          ListTile(
                            title: Text(s.reminderDailyTime),
                            subtitle: Text(value.dailyTime),
                            onTap: () => time('daily_time', value.dailyTime),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CakarCard(
                      child: SwitchListTile(
                        title: Text(s.reminderHideAmount),
                        value: value.hide,
                        onChanged: (hide) =>
                            save({'hide_notification_amount': hide}),
                      ),
                    ),
                    if (error != null)
                      Semantics(liveRegion: true, child: Text(error!)),
                    if (busy)
                      LinearProgressIndicator(semanticsLabel: s.authLoading),
                  ],
                ),
              ),
            ),
      ),
    );
  }
}
