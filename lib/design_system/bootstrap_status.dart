import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'cakar_card.dart';
import 'cakar_icons.dart';

class CakarBrandMark extends StatelessWidget {
  const CakarBrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark
          ? 'assets/brand/cakar-mark-reverse.png'
          : 'assets/brand/cakar-mark-primary.png',
      width: 64,
      height: 64,
      excludeFromSemantics: true,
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
