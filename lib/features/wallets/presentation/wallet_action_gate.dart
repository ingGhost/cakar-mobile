import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'wallet_view_model.dart';

/// Keep independent reads available when an action is unavailable.
class WalletActionGate extends ConsumerWidget {
  const WalletActionGate({
    required this.action,
    required this.label,
    required this.child,
    super.key,
  });

  final String action;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return ref
        .watch(walletAccessProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => LinearProgressIndicator(semanticsLabel: label),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(walletAccessProvider),
            child: Text('$label · ${s.retryIdentity}'),
          ),
          data: (access) {
            if (access.allows(action)) return child;
            final reason = action == 'create' && access.atLimit
                ? s.walletQuota
                : s.walletActionDenied;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Text('$label · $reason'),
            );
          },
        );
  }
}
