import 'package:flutter/widgets.dart';

import 'app/bootstrap.dart';
import 'core/config/app_environment.dart';

void main() {
  runApp(bootstrap(AppEnvironment.fromBuild()));
}
