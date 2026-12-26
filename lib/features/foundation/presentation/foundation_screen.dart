import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(CakarGeometry.pagePadding),
            child: CakarCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CakarIcon('wallet', label: strings.walletIconLabel),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      strings.appTitle,
                      style: theme.textTheme.displaySmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.foundationSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
