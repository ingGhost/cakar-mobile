import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/private_api.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../settings/presentation/lock_view_model.dart';
import '../data/device_notifications.dart';
import '../data/reminder_repository.dart';
import '../domain/reminder_plan.dart';

final reminderRefreshProvider = NotifierProvider<ReminderRefresh, int>(
  ReminderRefresh.new,
);

class ReminderRefresh extends Notifier<int> {
  @override
  int build() => 0;
  void request() => state++;
}

class ReminderLifecycle extends ConsumerStatefulWidget {
  const ReminderLifecycle({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ReminderLifecycle> createState() => _ReminderLifecycleState();
}

class _ReminderLifecycleState extends ConsumerState<ReminderLifecycle> {
  late final AppLifecycleListener _lifecycle;
  Future<void> _pending = Future.value();
  Timer? _debounce;
  int _version = 0;
  String? _preparedOwner;
  String? _signature;
  String? _language;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MaterialApp already resolves the OS locale and any explicit device override.
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _debounce?.cancel();
    _version++;
    super.dispose();
  }

  void _refresh({bool urgent = false}) {
    if (!mounted) return;
    _debounce?.cancel();
    final version = ++_version;
    void run() {
      _pending = _pending.then((_) => _sync(version)).catchError((Object _) {
        /* Retain previously synced generic reminders while offline. */
      });
    }

    if (urgent) {
      run();
    } else {
      _debounce = Timer(const Duration(milliseconds: 350), run);
    }
  }

  Future<void> _sync(int version) async {
    bool current() => mounted && version == _version;
    if (!current()) return;
    final ownerState = ref.read(lockOwnerProvider);
    final view = ref.read(identityViewModelProvider);
    final identity = view.asData?.value;
    final device = ref.read(deviceNotificationsProvider);
    final owner = ownerState.asData?.value;
    final terminalError = view.asError?.error;
    final denied =
        terminalError is DioException &&
        [401, 403, 426].contains(terminalError.response?.statusCode);
    if (ownerState.asData != null && owner != _preparedOwner ||
        denied ||
        (identity != null && identity.stage != IdentityStage.profile)) {
      await device.clear();
      _signature = null;
      _preparedOwner = owner;
    }
    if (!current() ||
        owner == null ||
        identity?.stage != IdentityStage.profile) {
      return;
    }
    if (!await device.allowed()) {
      await device.clear();
      _signature = null;
      return;
    }
    if (!current()) return;
    try {
      final repository = await ref.read(reminderRepositoryProvider.future);
      final feed = await repository.schedule();
      if (!current()) return;
      final language = _language!;
      final slots = planReminders(feed, owner, DateTime.now());
      final signature =
          '$language|${slots.map((slot) => '${slot.id}:${slot.fire.millisecondsSinceEpoch}:${slot.amount}').join(';')}';
      if (_signature == signature) return;
      await device.clear();
      _signature = null;
      for (final slot in slots) {
        if (!current()) return;
        await device.schedule(slot, language);
      }
      if (current()) _signature = signature;
    } on DioException catch (error) {
      // A known loss of access is different from an offline refresh.
      if (current() && [401, 403, 426].contains(error.response?.statusCode)) {
        await device.clear();
        _signature = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(lockOwnerProvider, (previous, next) {
      if (next.asData != null &&
          previous?.asData?.value != next.asData?.value) {
        _refresh(urgent: true);
      }
    });
    ref.listen(identityViewModelProvider, (p, n) {
      if (!n.isLoading) {
        _refresh(urgent: n.asData?.value.stage != IdentityStage.profile);
      }
    });
    ref.listen(privateMutationProvider, (_, _) => _refresh());
    ref.listen(reminderRefreshProvider, (_, _) => _refresh(urgent: true));
    return widget.child;
  }
}
