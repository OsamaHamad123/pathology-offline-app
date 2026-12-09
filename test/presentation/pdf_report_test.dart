import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:pathology_offline/features/classifier/domain/entities/class_activation_map.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/entities/saved_map.dart';
import 'package:pathology_offline/features/classifier/presentation/report/pdf_report.dart';
import 'package:pathology_offline/features/classifier/presentation/report/report_images.dart';
import 'package:pathology_offline/features/classifier/presentation/report/report_share.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/report_sheet.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';

/// Fails the test if anything tries to open an HTTP connection.
class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('the PDF report must not use the network');
}

ReportFonts _fonts() => ReportFonts(
  regular: ByteData.sublistView(
    File(ReportFonts.regularAsset).readAsBytesSync(),
  ),
  bold: ByteData.sublistView(File(ReportFonts.boldAsset).readAsBytesSync()),
);

PdfReportBuilder _builder(String lang) => PdfReportBuilder(
  l: lookupAppLocalizations(Locale(lang)),
  localeTag: lang,
  fonts: _fonts(),
);

/// A tissue-like tile with some texture, so no quality warning fires.
RgbTile _textured() {
  const n = 64;
  final rgb = Uint8List(n * n * 3);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = (y * n + x) * 3;
      final v = ((x * 7 + y * 13) % 17) * 6;
      rgb[i] = 150 + v;
      rgb[i + 1] = 60 + v ~/ 2;
      rgb[i + 2] = 140 + v;
    }
  }
  return RgbTile(size: n, rgb: rgb);
}

HistoryEntry _entryWithCam({bool abstain = false, RgbTile? tile}) {
  final cam = ClassActivationMap(
    classes: 9,
    size: 8,
    values: [for (var i = 0; i < 9 * 64; i++) ((i * 37) % 64) / 64 - 0.2],
  );
  return HistoryEntry(
    id: 'pdf',
    createdAt: DateTime(2026, 12, 9, 10, 30),
    tile: tile ?? _textured(),
    prediction: Prediction(
      probabilities: peaked(8, abstain ? 0.5 : 0.92),
      threshold: 0.7,
      inferenceTime: const Duration(microseconds: 4200),
      totalTime: const Duration(microseconds: 6100),
      variant: ModelVariant.int8,
      modelVersion: '0.1.0-test',
      cam: cam,
    ),
    sourceLabel: 'gallery',
  );
}

SavedMap _map() {
  const grid = 3;
  final tiles = [for (var i = 0; i < grid * grid; i++) _textured()];
  final side = grid * 64;
  final rgb = Uint8List(side * side * 3);
  for (var c = 0; c < tiles.length; c++) {
    final r0 = (c ~/ grid) * 64, c0 = (c % grid) * 64;
    for (var y = 0; y < 64; y++) {
      rgb.setRange(
        ((r0 + y) * side + c0) * 3,
        ((r0 + y) * side + c0 + 64) * 3,
        tiles[c].rgb,
        y * 64 * 3,
      );
    }
  }
  return SavedMap(
    id: 'm',
    createdAt: DateTime(2026, 12, 9, 11),
    grid: grid,
    mosaic: RgbTile(size: side, rgb: rgb),
    probabilities: [
      for (var i = 0; i < grid * grid; i++)
        i == 4 ? peaked(2, 0.4) : peaked(i % 3 == 0 ? 8 : 7, 0.9),
    ],
    threshold: 0.7,
    elapsed: const Duration(milliseconds: 90),
    modelVersion: '0.1.0-test',
  );
}

bool _isPdf(Uint8List b) => String.fromCharCodes(b.take(5)) == '%PDF-';

void main() {
  setUpAll(() async => initializeDateFormatting());

  // Set PDF_REPORT_OUT to a folder to keep the files for a visual check.
  final out = Platform.environment['PDF_REPORT_OUT'];
  void keep(String name, Uint8List bytes) {
    if (out != null) File('$out/$name').writeAsBytesSync(bytes);
  }

  for (final lang in ['en', 'ar']) {
    test('tile report ($lang): a two-page PDF, made offline', () async {
      final report = await HttpOverrides.runZoned(
        () => _builder(lang).tile(_entryWithCam(), classes),
        createHttpClient: _NoNetwork().createHttpClient,
      );
      expect(_isPdf(report.bytes), isTrue);
      expect(report.pages, 2);
      expect(report.bytes.length, greaterThan(10000));
      keep('tile_$lang.pdf', report.bytes);
    });

    test('map report ($lang): a two-page PDF, made offline', () async {
      final report = await HttpOverrides.runZoned(
        () => _builder(lang).map(_map(), classes),
        createHttpClient: _NoNetwork().createHttpClient,
      );
      expect(_isPdf(report.bytes), isTrue);
      expect(report.pages, 2);
      keep('map_$lang.pdf', report.bytes);
    });
  }

  test('uncertain result with quality warnings still builds', () async {
    final report = await _builder('ar')
        .tile(_entryWithCam(abstain: true, tile: solidTile(0, 0, 0)), classes);
    expect(_isPdf(report.bytes), isTrue);
    expect(report.pages, greaterThanOrEqualTo(2));
    keep('tile_ar_uncertain.pdf', report.bytes);
  });

  test('result without an evidence map builds', () async {
    final report = await _builder('en').tile(entry('old'), classes);
    expect(report.pages, 2);
  });

  group('ReportImages', () {
    test('tile PNG keeps the pixels, enlarged with square pixels', () {
      final png = ReportImages.tilePng(solidTile(10, 20, 30), scale: 2);
      final image = img.decodePng(png)!;
      expect(image.width, 128);
      final p = image.getPixel(77, 5);
      expect([p.r, p.g, p.b], [10, 20, 30]);
    });

    test('map PNG paints confident cells in their class colour', () {
      final m = _map();
      final image = img.decodePng(ReportImages.mapPng(m, classes, scale: 1))!;
      expect(image.width, m.mosaic.size);
      // Cell 0 is tumour (orange D55E00): red rises, blue falls.
      final before = m.mosaic.rgb;
      final p = image.getPixel(30, 30);
      final i = (30 * m.mosaic.size + 30) * 3;
      expect(p.r, greaterThan(before[i]));
      expect(p.b, lessThan(before[i + 2]));
    });
  });

  Widget app(void Function(BuildContext) onOpen) => MaterialApp(
    locale: const Locale('ar'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => onOpen(context),
          child: const Text('open'),
        ),
      ),
    ),
  );

  testWidgets('the report sheet offers PDF and PNG', (tester) async {
    await tester.pumpWidget(
      app((c) => showReportSheet(c, _entryWithCam(), classes)),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-share-pdf')), findsOneWidget);
    expect(find.byKey(const Key('report-share')), findsOneWidget);
  });

  testWidgets('the map share sheet offers PDF and PNG', (tester) async {
    await tester.pumpWidget(app((c) => showMapShareSheet(c, _map(), classes)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('map-share-pdf')), findsOneWidget);
    expect(find.byKey(const Key('map-share-png')), findsOneWidget);
  });
}
