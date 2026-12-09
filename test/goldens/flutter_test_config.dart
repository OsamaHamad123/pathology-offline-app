import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test in test/goldens/: loads the real fonts (the bundled
/// IBM Plex Sans Arabic and Material Icons) so goldens show readable text
/// instead of the Ahem boxes Flutter tests use by default, and allows a tiny
/// pixel difference so anti-aliasing noise does not fail a run.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFonts();
  final current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = _TolerantComparator(
      current.basedir.resolve('screens_golden_test.dart'),
    );
  }
  await testMain();
}

Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final name = family['family'] as String;
    final assets = [
      for (final f in (family['fonts'] as List).cast<Map<String, dynamic>>())
        f['asset'] as String,
    ];
    // Material widgets that do not take the theme's font fall back to
    // Roboto; give them the app font too.
    for (final alias in [name, if (name == 'IBM Plex Sans Arabic') 'Roboto']) {
      final loader = FontLoader(alias);
      for (final a in assets) {
        loader.addFont(rootBundle.load(a));
      }
      await loader.load();
    }
  }
}

class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  /// Share of pixels that may differ (0.2%).
  static const _tolerance = 0.002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
