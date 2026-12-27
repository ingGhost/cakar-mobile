import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

import '../core/config/app_environment.dart';
import '../design_system/cakar_theme.dart';
import '../design_system/bootstrap_status.dart';
import '../l10n/generated/app_localizations.dart';
import 'cakar_app.dart';

Widget bootstrap(AppEnvironment environment) => ProviderScope(
  overrides: [environmentProvider.overrideWithValue(environment)],
  child: const CakarApp(),
);

Widget configurationRecovery() => MaterialApp(
  theme: CakarTheme.light,
  darkTheme: CakarTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: const ConfigurationRecoveryScreen(),
);
