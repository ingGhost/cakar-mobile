import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'cakar_card.dart';
import 'cakar_icons.dart';

class CakarBrandMark extends StatelessWidget {
  const CakarBrandMark({this.wordmark = false, super.key});

  final bool wordmark;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final kind = wordmark ? 'logo' : 'mark';
    final variant = dark ? 'reverse' : 'primary';
    return Image.asset(
      'assets/brand/cakar-$kind-$variant.png',
      width: wordmark ? 168 : 64,
      height: wordmark ? null : 64,
      semanticLabel: wordmark ? 'CAKAR' : null,
      excludeFromSemantics: !wordmark,
    );
  }
}

class ConfigurationRecoveryScreen extends StatelessWidget {
  const ConfigurationRecoveryScreen({this.localDebug = false, super.key});

  final bool localDebug;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.appTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(child: CakarBrandMark()),
            const SizedBox(height: 16),
            CakarCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CakarIcon('settings', label: s.configurationTitle),
                  Text(
                    s.configurationTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(s.configurationUnavailable),
                  if (kDebugMode && localDebug) ...[
                    const SizedBox(height: 12),
                    Text(s.configurationLocalHelp),
                    const SelectableText(
                      'flutter run --flavor local --dart-define-from-file=config/local.emulator.json',
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
