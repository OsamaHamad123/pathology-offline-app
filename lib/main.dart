import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'features/settings/domain/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  // Read before the first frame, so the right language, theme and screen
  // (introduction or home) appear without a flash.
  final settings = await sl<SettingsRepository>().load();
  runApp(PathologyApp(initialSettings: settings));
}
