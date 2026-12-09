import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'features/settings/domain/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  configureFormatting();
  // The bundled font's licence shows up in About -> Licences.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'IBM Plex Sans Arabic',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  // Read before the first frame, so the right language, theme and screen
  // (introduction or home) appear without a flash.
  final settings = await sl<SettingsRepository>().load();
  runApp(PathologyApp(initialSettings: settings));
}
