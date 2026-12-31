import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/cakar_icons.dart';
import '../../design_system/cakar_bottom_navigation.dart';
import '../../design_system/cakar_card.dart';
import '../../design_system/finance_surfaces.dart';
import '../../features/announcements/announcement_panel.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/bills/presentation/bill_form.dart';
import '../../features/bills/presentation/bill_screen.dart';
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

enum QuickAction { expense, income, transfer, loan, bill, payBill, adjustment }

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.recordActivity,
                          style: Theme.of(sheet).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(sheet)
                            .closeButtonTooltip,
                        icon: Icon(CakarIcons.resolve('x')),
                        onPressed: () => Navigator.pop(sheet),
                      ),
                    ],
                  ),
                ),
                for (final (action, icon, label) in [
                  (QuickAction.expense, 'receipt', s.catalogExpense),
                  (QuickAction.income, 'plus', s.catalogIncome),
                  (QuickAction.transfer, 'arrow-left-right', s.walletTransfer),
                  (QuickAction.loan, 'hand-coins', s.debtTitle),
                  (QuickAction.bill, 'calendar-range', s.billAdd),
                  (QuickAction.payBill, 'calendar-check', s.billPay),
                  (
                    QuickAction.adjustment,
                    'sliders-horizontal',
                    s.walletAdjustment,
                  ),
                ])
                  Builder(
                    builder: (context) {
                      final tile = ListTile(
                        leading: CakarIconTile(CakarIcons.resolve(icon)),
                        title: Text(label),
                        subtitle: Text(switch (action) {
                          QuickAction.expense => s.recordExpenseHint,
                          QuickAction.income => s.recordIncomeHint,
                          QuickAction.transfer => s.recordTransferHint,
                          QuickAction.loan => s.recordLoanHint,
                          QuickAction.bill => s.recordBillHint,
                          QuickAction.payBill => s.recordPaymentHint,
                          QuickAction.adjustment => s.recordAdjustHint,
                        }),
                        trailing: Icon(
                          CakarIcons.resolve('arrow-up-right'),
                          size: 18,
                        ),
                        onTap: () => Navigator.pop(sheet, action),
                      );
                      return Column(
                        children: [
                          if (action != QuickAction.expense)
                            const Divider(indent: 16, endIndent: 16),
                          action == QuickAction.transfer ||
                                  action == QuickAction.adjustment
                              ? WalletActionGate(
                                  action: action.name,
                                  label: label,
                                  child: tile,
                                )
                              : tile,
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || option == null) return;
      if (option == QuickAction.transfer || option == QuickAction.adjustment) {
        final source = await pickWallet(context);
        if (source == null || !mounted) return;
        final repo = await ref.read(walletRepositoryProvider.future);
        if (!mounted) return;
        await showModalBottomSheet<bool>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (_) => WalletMovementDialog(
            repository: repo,
            wallet: source,
            options: {source.id: source.name},
            kind: option.name,
            operation: 'create',
          ),
        );
      } else {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<Object?>(
            builder: (_) => switch (option) {
              QuickAction.expense => const TransactionForm(),
              QuickAction.income => const TransactionForm(
                initialKind: CatalogKind.income,
              ),
              QuickAction.loan => const DebtForm('payable'),
              QuickAction.payBill => const BillScreen(),
              QuickAction.bill => BillForm(month: businessToday(ref)),
              QuickAction.transfer || QuickAction.adjustment =>
                throw StateError('Wallet movements use the wallet picker.'),
            },
          ),
        );
      }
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
    final name = ref.watch(
      identityViewModelProvider.select(
        (state) => state.asData?.value.displayName,
      ),
    );
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: MediaQuery.textScalerOf(context)
            .scale(48)
            .clamp(76, 128)
            .toDouble(),
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.homeIntro,
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              name == null || name.isEmpty
                  ? s.reportDashboard
                  : s.homeHello(name),
              style: theme.textTheme.headlineSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.announcementTitle,
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const AnnouncementList()),
            ),
            icon: CakarIconTile(CakarIcons.resolve('bell')),
          ),
          const SizedBox(width: 8),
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
                  ]) ...[
                    if (path != '/wallets') const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CakarIconTile(CakarIcons.resolve(icon)),
                      title: Text(label),
                      trailing: Icon(CakarIcons.resolve('arrow-up-right')),
                      onTap: () => context.push(path),
                    ),
                  ],
                  const Divider(),
                  PinSettingsTile(
                    leading: CakarIconTile(CakarIcons.resolve('lock')),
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
