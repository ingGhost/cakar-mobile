import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/cakar_icons.dart';
import '../../design_system/cakar_bottom_navigation.dart';
import '../../design_system/cakar_card.dart';
import '../../features/announcements/announcement_panel.dart';
import '../../features/bills/presentation/bill_form.dart';
import '../../features/bills/presentation/bill_payment_form.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/debts/presentation/debt_form.dart';
import '../../features/identity/presentation/identity_view_model.dart';
import '../../features/identity/presentation/optional_update_notice.dart';
import '../../features/reports/presentation/dashboard_panel.dart';
import '../../features/reminders/data/device_notifications.dart';
import '../../features/reports/presentation/dashboard_view_model.dart';
import '../../features/transactions/presentation/transaction_form.dart';
import '../../features/wallets/data/wallet_repository.dart';
import '../../features/wallets/presentation/wallet_action_gate.dart';
import '../../features/wallets/presentation/wallet_movement_dialog.dart';
import '../../features/wallets/presentation/wallet_view_model.dart';
import '../../l10n/generated/app_localizations.dart';

enum QuickAction { expense, income, transfer, payable, receivable, bill }

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool choosing = false;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: _resume,
      onHide: () => _timer?.cancel(),
    );
    _schedule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openReminder(ref.read(notificationTapProvider));
    });
  }

  void _openReminder(String? path) {
    if (!mounted || path == null) return;
    final current = ref.read(identityViewModelProvider).asData?.value;
    if (current?.stage != IdentityStage.profile) return;
    ref.read(notificationTapProvider.notifier).clear();
    if (path == '/transactions') {
      context.go(path);
    } else {
      unawaited(context.push(path));
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _refreshAccess(),
    );
  }

  void _resume() {
    _refreshAccess();
    ref.invalidate(dashboardProvider);
    _schedule();
  }

  void _refreshAccess() {
    ref.invalidate(walletAccessProvider);
    ref.invalidate(announcementsProvider);
    if (!ref.read(identityViewModelProvider).isLoading) {
      ref.invalidate(identityViewModelProvider);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void navigate(int index) {
    if (index == 0) ref.invalidate(dashboardProvider);
    widget.shell.goBranch(index);
  }

  Future<void> quick() async {
    if (choosing) return;
    choosing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final s = AppLocalizations.of(context)!;
    try {
      final option = await showModalBottomSheet<QuickAction>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .75,
        ),
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  s.navRecord,
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
              ),
              for (final (action, icon, label) in [
                (QuickAction.expense, 'receipt', s.catalogExpense),
                (QuickAction.income, 'plus', s.catalogIncome),
                (QuickAction.transfer, 'arrow-left-right', s.walletTransfer),
                (QuickAction.payable, 'hand-coins', s.debtPayable),
                (QuickAction.receivable, 'hand-coins', s.debtReceivable),
                (QuickAction.bill, 'calendar-check', s.billAdd),
              ])
                Builder(
                  builder: (context) {
                    final tile = ListTile(
                      leading: Icon(CakarIcons.resolve(icon)),
                      title: Text(label),
                      onTap: () => Navigator.pop(sheet, action),
                    );
                    return action == QuickAction.transfer
                        ? WalletActionGate(
                            action: 'transfer',
                            label: label,
                            child: tile,
                          )
                        : tile;
                  },
                ),
            ],
          ),
        ),
      );
      if (!mounted || option == null) return;
      if (option == QuickAction.transfer) {
        final source = await pickWallet(context);
        if (source == null || !mounted) return;
        final repo = await ref.read(walletRepositoryProvider.future);
        if (!mounted) return;
        await showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (_) => WalletMovementDialog(
            repository: repo,
            wallet: source,
            options: {source.id: source.name},
            kind: 'transfer',
            operation: 'create',
          ),
        );
      } else {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => switch (option) {
              QuickAction.expense => const TransactionForm(),
              QuickAction.income => const TransactionForm(
                initialKind: CatalogKind.income,
              ),
              QuickAction.payable => const DebtForm('payable'),
              QuickAction.receivable => const DebtForm('receivable'),
              QuickAction.bill => BillForm(month: businessToday(ref)),
              QuickAction.transfer => throw StateError(
                'Transfer cannot use this form route.',
              ),
            },
          ),
        );
      }
      if (mounted) refreshBills(ref);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.trxFailed)));
      }
    } finally {
      choosing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    ref.listen(notificationTapProvider, (_, path) => _openReminder(path));
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: CakarBottomNavigation(
        activeIndex: widget.shell.currentIndex,
        onNavigate: navigate,
        onRecord: () => unawaited(quick()),
        recordLabel: s.navRecord,
        destinations: [
          (icon: 'house', label: s.navHome),
          (icon: 'list', label: s.trxTitle),
          (icon: 'calendar-check', label: s.billTitle),
          (icon: 'ellipsis', label: s.navMore),
        ],
      ),
    );
  }
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.appTitle),
        actions: [
          IconButton(
            tooltip: s.profileTitle,
            icon: Icon(CakarIcons.resolve('user')),
            onPressed: () => context.push('/account'),
          ),
        ],
      ),
      body: const SafeArea(
        child: DashboardPanel(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [OptionalUpdateNotice(), AnnouncementPanel()],
          ),
        ),
      ),
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.navMore)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CakarCard(
              child: Column(
                children: [
                  for (final (path, icon, label) in [
                    ('/wallets', 'wallet', s.walletsTitle),
                    ('/debts', 'hand-coins', s.debtTitle),
                    ('/reports', 'chart-pie', s.reportsTitle),
                    ('/catalog', 'tags', s.catalogTitle),
                    ('/account', 'user', s.profileTitle),
                    ('/settings', 'settings', s.settingsTitle),
                    ('/reminders', 'bell', s.remindersTitle),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(CakarIcons.resolve(icon)),
                      title: Text(label),
                      trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                      onTap: () => context.push(path),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
