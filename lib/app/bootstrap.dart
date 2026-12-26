import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_environment.dart';
import 'cakar_app.dart';

Widget bootstrap(AppEnvironment environment) => ProviderScope(
  overrides: [environmentProvider.overrideWithValue(environment)],
  child: const CakarApp(),
);
