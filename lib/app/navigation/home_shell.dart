import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/cakar_icons.dart';
import '../../features/announcements/announcement_panel.dart';
import '../../features/bills/presentation/bill_form.dart';
import '../../features/bills/presentation/bill_payment_form.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/debts/presentation/debt_form.dart';
import '../../features/identity/presentation/identity_view_model.dart';
import '../../features/reports/presentation/dashboard_panel.dart';
import '../../features/reminders/data/device_notifications.dart';
import '../../features/reports/presentation/dashboard_view_model.dart';
import '../../features/transactions/presentation/transaction_form.dart';
import '../../features/wallets/data/wallet_repository.dart';
import '../../features/wallets/presentation/wallet_movement_dialog.dart';
import '../../l10n/generated/app_localizations.dart';

enum QuickAction { expense, income, transfer, payable, receivable, bill }

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.path, required this.body});
  final String path;
  final Widget body;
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
    ref.invalidate(announcementsProvider);
    _schedule();
  }

  void _refreshAccess() {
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
    if (index == 2) {
      unawaited(quick());
      return;
    }
    if (index == 0) ref.invalidate(dashboardProvider);
    context.go(switch (index) {
      0 => '/home',
      1 => '/transactions',
      3 => '/bills',
      _ => '/more',
    });
  }

  Future<void> quick() async {
    if (choosing) return;
    choosing = true;
    final s = AppLocalizations.of(context)!;
    try {
      final option = await showModalBottomSheet<QuickAction>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (action, icon, label) in [
                (QuickAction.expense, 'receipt', s.catalogExpense),
                (QuickAction.income, 'plus', s.catalogIncome),
                (QuickAction.transfer, 'arrow-left-right', s.walletTransfer),
                (QuickAction.payable, 'hand-coins', s.debtPayable),
                (QuickAction.receivable, 'hand-coins', s.debtReceivable),
                (QuickAction.bill, 'calendar-check', s.billAdd),
              ])
                ListTile(
                  leading: Icon(CakarIcons.resolve(icon)),
                  title: Text(label),
                  onTap: () => Navigator.pop(sheet, action),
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
              QuickAction.bill => BillForm(month: businessToday()),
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
      body: widget.body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: switch (widget.path) {
          '/transactions' => 1,
          '/bills' => 3,
          '/more' => 4,
          _ => 0,
        },
        onDestinationSelected: navigate,
        destinations: [
          NavigationDestination(
            icon: Icon(CakarIcons.resolve('house')),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: Icon(CakarIcons.resolve('receipt')),
            label: s.trxTitle,
          ),
          NavigationDestination(
            icon: Icon(CakarIcons.resolve('plus')),
            label: s.navRecord,
          ),
          NavigationDestination(
            icon: Icon(CakarIcons.resolve('calendar-check')),
            label: s.billTitle,
          ),
          NavigationDestination(
            icon: Icon(CakarIcons.resolve('ellipsis')),
            label: s.navMore,
          ),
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
      appBar: AppBar(title: Text(s.appTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const AnnouncementPanel(),
            const DashboardPanel(),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    await context.push('/wallets');
                    if (context.mounted) ref.invalidate(dashboardProvider);
                  },
                  icon: Icon(CakarIcons.resolve('wallet')),
                  label: Text(s.walletsTitle),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await context.push('/debts');
                    if (context.mounted) ref.invalidate(dashboardProvider);
                  },
                  icon: Icon(CakarIcons.resolve('hand-coins')),
                  label: Text(s.debtTitle),
                ),
              ],
            ),
          ],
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
          children: [
            for (final (path, icon, label) in [
              ('/wallets', 'wallet', s.walletsTitle),
              ('/reports', 'chart-pie', s.reportsTitle),
              ('/debts', 'hand-coins', s.debtTitle),
              ('/catalog', 'tags', s.catalogTitle),
              ('/reminders', 'bell', s.remindersTitle),
              ('/settings', 'settings', s.settingsTitle),
              ('/account', 'user', s.profileTitle),
            ])
              ListTile(
                leading: Icon(CakarIcons.resolve(icon)),
                title: Text(label),
                onTap: () => context.push(path),
              ),
          ],
        ),
      ),
    );
  }
}
