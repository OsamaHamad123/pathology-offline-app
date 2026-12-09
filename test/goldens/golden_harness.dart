import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/services/frame_tile_extractor.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/live_camera.dart';
import 'package:pathology_offline/app/app.dart';
import 'package:pathology_offline/app/di.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/data/repositories/image_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/class_activation_map.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/entities/saved_map.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/history_repository.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/saved_map_repository.dart';
import 'package:pathology_offline/features/settings/domain/app_settings.dart';
import 'package:pathology_offline/features/settings/domain/settings_repository.dart';

/// One cell of the golden matrix.
class GoldenCase {
  const GoldenCase(this.locale, this.dark, {this.textScale = 1});
  final String locale;
  final bool dark;
  final double textScale;

  String get suffix =>
      '${locale}_${dark ? 'dark' : 'light'}'
      '${textScale == 1 ? '' : '_x${textScale.round()}'}';

  /// en + ar, light + dark, and Arabic (the owner's default) at 200% text.
  static const matrix = [
    GoldenCase('en', false),
    GoldenCase('en', true),
    GoldenCase('ar', false),
    GoldenCase('ar', true),
    GoldenCase('ar', false, textScale: 2),
  ];
}

/// Fixed test-only fake values. None of these are measured numbers: they
/// only make the screens look like a real run.
const fakeModelVersion = '1.1.0';
const fakeThreshold = 0.8978574003766989; // from assets/model/model_meta.json
const classCount = 9;

/// A synthetic class activation map: a soft blob at ([cx], [cy]) on top of
/// each class's logit, so the explanation overlay has something to draw.
List<double> fakeCam(List<double> logits, {double cx = 3, double cy = 4}) => [
  for (var c = 0; c < classCount; c++)
    for (var y = 0; y < 8; y++)
      for (var x = 0; x < 8; x++)
        logits[c] +
            4 *
                (math.exp(-((x - cx) * (x - cx) + (y - cy) * (y - cy)) / 6) -
                    0.25),
];

/// Logits for a scripted outcome: confident [cls], or torn between [cls]
/// and [runnerUp].
List<double> fakeLogits(int cls, {int? runnerUp}) => [
  for (var i = 0; i < classCount; i++)
    i == cls
        ? (runnerUp == null ? 7.0 : 3.0)
        : i == runnerUp
        ? 2.75
        : 0.0,
];

/// Answers inference calls from a script (one entry per classified tile),
/// falling back to the last entry.
class ScriptedEngine implements InferenceEngine {
  ScriptedEngine(this.script);
  final List<List<double>> script;
  var _i = 0;

  @override
  Future<void> open(String assetKey, {required String sha256}) async {}

  @override
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  }) async {
    // The warm-up call asks for logits only; it does not use the script.
    final warmUp = !outputNames.contains('cam');
    final logits = warmUp
        ? List<double>.filled(classCount, 0)
        : script[math.min(_i++, script.length - 1)];
    final k = _i;
    return {
      for (final n in outputNames)
        n: n == 'cam'
            ? fakeCam(logits, cx: 2 + (k * 3) % 4, cy: 2 + (k * 5) % 4)
            : logits,
    };
  }

  @override
  Future<void> close() async {}
}

class _Picker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(ImageOrigin origin) async => null;
}

class FakeHistory implements HistoryRepository {
  FakeHistory(this.items);
  final List<HistoryEntry> items;
  @override
  Future<Result<void>> add(HistoryEntry e) async => Ok(items.insert(0, e));
  @override
  Future<Result<void>> clear() async => Ok(items.clear());
  @override
  Future<Result<void>> delete(String id) async =>
      Ok(items.removeWhere((e) => e.id == id));
  @override
  Future<Result<List<HistoryEntry>>> getAll() async => Ok(List.of(items));
}

class FakeSavedMaps implements SavedMapRepository {
  FakeSavedMaps(this.items);
  final List<SavedMap> items;
  @override
  Future<Result<void>> add(SavedMap m) async => Ok(items.insert(0, m));
  @override
  Future<Result<void>> delete(String id) async =>
      Ok(items.removeWhere((m) => m.id == id));
  @override
  Future<Result<List<SavedMap>>> getAll() async => Ok(List.of(items));
}

class _Settings implements SettingsRepository {
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings s) async {}
}

/// Reads assets straight from the project folder (outside fake async).
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') return rootBundle.load(key);
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

RgbTile sampleTile(String name) =>
    TileCodec.decodeTile(File('assets/samples/$name').readAsBytesSync(), 64);

List<double> softmax(List<double> logits, {double temperature = 0.85}) {
  final m = logits.reduce(math.max);
  final e = [for (final z in logits) math.exp((z - m) / temperature)];
  final s = e.reduce((a, b) => a + b);
  return [for (final v in e) v / s];
}

Prediction fakePrediction(List<double> logits, {int k = 0}) => Prediction(
  probabilities: softmax(logits),
  threshold: fakeThreshold,
  inferenceTime: const Duration(microseconds: 4200),
  totalTime: const Duration(microseconds: 6100),
  variant: ModelVariant.int8,
  modelVersion: fakeModelVersion,
  cam: ClassActivationMap(
    classes: classCount,
    size: 8,
    values: fakeCam(logits, cx: 2 + (k * 3) % 4, cy: 2 + (k * 5) % 4),
  ),
);

HistoryEntry fakeEntry(
  String id,
  String sample,
  List<double> logits, {
  required DateTime at,
  String source = 'sample',
  int k = 0,
}) => HistoryEntry(
  id: id,
  createdAt: at,
  tile: sampleTile(sample),
  prediction: fakePrediction(logits, k: k),
  sourceLabel: source,
);

/// The confident and the uncertain result used by the result goldens.
HistoryEntry confidentEntry() => fakeEntry(
  'confident',
  'tumour_epithelium_5101.png',
  fakeLogits(8),
  at: DateTime(2026, 12, 9, 10, 30),
);

HistoryEntry uncertainEntry() => fakeEntry(
  'uncertain',
  'stroma_5581.png',
  fakeLogits(5, runnerUp: 7),
  at: DateTime(2026, 12, 9, 10, 42),
  k: 3,
);

List<HistoryEntry> historyEntries() => [
  uncertainEntry(),
  confidentEntry(),
  fakeEntry(
    'h3',
    'lymphocytes_5657.png',
    fakeLogits(3),
    at: DateTime(2026, 12, 8, 17, 5),
    source: 'gallery',
  ),
  fakeEntry(
    'h4',
    'adipose_0072.png',
    fakeLogits(0),
    at: DateTime(2026, 12, 8, 16, 51),
    source: 'camera',
  ),
  fakeEntry(
    'h5',
    'mucus_4989.png',
    fakeLogits(4),
    at: DateTime(2026, 12, 7, 9, 12),
  ),
  fakeEntry(
    'h6',
    'debris_2108.png',
    fakeLogits(2, runnerUp: 4),
    at: DateTime(2026, 12, 7, 9, 3),
  ),
];

/// Ground-truth labels of the bundled demo mosaic.
List<int> mosaicLabels() =>
    ((jsonDecode(File('assets/demo/mosaic_6x6.json').readAsStringSync())
                as Map<String, dynamic>)['labels']
            as List)
        .cast<int>();

/// The map script: the true label for most cells, two close calls and one
/// mistake, so every legend state shows up.
List<List<double>> mapScript() {
  final gt = mosaicLabels();
  return [
    for (var i = 0; i < gt.length; i++)
      switch (i) {
        9 => fakeLogits(gt[i], runnerUp: 5),
        20 => fakeLogits(gt[i], runnerUp: 7),
        27 => fakeLogits(7),
        _ => fakeLogits(gt[i]),
      },
  ];
}

SavedMap fakeSavedMap() {
  final bytes = File('assets/demo/mosaic_6x6.png').readAsBytesSync();
  final mosaic = TileCodec.decodeTile(bytes, 96);
  final script = mapScript();
  return SavedMap(
    id: 'saved-1',
    createdAt: DateTime(2026, 12, 8, 18, 20),
    grid: 6,
    mosaic: mosaic,
    probabilities: [for (final l in script) softmax(l)],
    threshold: fakeThreshold,
    elapsed: const Duration(milliseconds: 410),
    modelVersion: fakeModelVersion,
    groundTruth: mosaicLabels(),
  );
}

/// Starts the whole app (real theme, real l10n, real assets) on a 390x844
/// phone with fakes behind every repository.
Future<void> pumpApp(
  WidgetTester t,
  GoldenCase c, {
  bool onboardingDone = true,
  List<HistoryEntry> history = const [],
  List<SavedMap> savedMaps = const [],
  InputGate? gate,
  List<List<double>>? script,
  LiveCamera Function()? liveCamera,
  FrameTileExtractor? frameTileExtractor,
}) async {
  await sl.reset();
  configureFormatting();
  configureDependencies(
    bundle: DiskBundle(),
    engine: ScriptedEngine(script ?? [fakeLogits(6)]),
    picker: _Picker(),
    history: FakeHistory(List.of(history)),
    settings: _Settings(),
    savedMaps: FakeSavedMaps(List.of(savedMaps)),
    // Scripted logits are not a real tile's: the gate is tested elsewhere.
    gate: gate ?? const InputGate.disabled(),
    liveCamera: liveCamera,
    frameTileExtractor: frameTileExtractor,
  );
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = c.textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.runAsync(() async {
    await t.pumpWidget(
      PathologyApp(
        initialSettings: AppSettings(
          languageCode: c.locale,
          themeMode: c.dark ? AppThemeMode.dark : AppThemeMode.light,
          onboardingDone: onboardingDone,
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
  await settle(t);
}

/// Lets real I/O finish, decodes every image on screen, then lets
/// animations end. Safe with endless spinners (does not wait forever).
Future<void> settle(WidgetTester t, {int rounds = 3}) async {
  for (var r = 0; r < rounds; r++) {
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      for (final e in find.byType(Image).evaluate().toList()) {
        final w = e.widget as Image;
        await precacheImage(w.image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 500));
  }
  await t.pump(const Duration(seconds: 2));
}

/// Runs [action] with real time until [done] holds (or ~6 s pass).
Future<void> waitFor(
  WidgetTester t,
  Future<void> Function() action,
  bool Function() done,
) async {
  await t.runAsync(() async {
    await action();
    for (var i = 0; i < 120 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await t.pump();
    }
  });
  await settle(t);
}

NavigatorState navigator(WidgetTester t) =>
    t.state<NavigatorState>(find.byType(Navigator).first);
