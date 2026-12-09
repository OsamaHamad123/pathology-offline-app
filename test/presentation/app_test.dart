import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/app/app.dart';
import 'package:pathology_offline/app/di.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/repositories/image_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/history_repository.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/settings/domain/app_settings.dart';
import 'package:pathology_offline/features/settings/domain/settings_repository.dart';
import 'package:pathology_offline/features/classifier/data/image/frame_converter.dart';
import 'package:pathology_offline/features/classifier/domain/entities/camera_frame.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/services/frame_tile_extractor.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/live_camera.dart';

import '../live_fakes.dart';

/// Returns fixed logits: class 6 (normal mucosa) strongly ahead.
class _Engine implements InferenceEngine {
  @override
  Future<void> open(String assetKey, {required String sha256}) async {}
  @override
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  }) async => {
    for (final n in outputNames)
      n: n == 'cam'
          ? List<double>.filled(9 * 8 * 8, 0)
          : [0, 0, 0, 0, 0, 0, 6, 0, 0],
  };
  @override
  Future<void> close() async {}
}

class _Picker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(ImageOrigin origin) async => null;
}

class _History implements HistoryRepository {
  final items = <HistoryEntry>[];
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

class _Settings implements SettingsRepository {
  AppSettings? saved;
  @override
  Future<AppSettings> load() async => saved ?? const AppSettings();
  @override
  Future<void> save(AppSettings s) async => saved = s;
}

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') return rootBundle.load(key);
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

void main() {
  late _History history;
  late _Settings settings;

  setUp(() async {
    await sl.reset();
    history = _History();
    settings = _Settings();
    configureDependencies(
      bundle: _DiskBundle(),
      engine: _Engine(),
      picker: _Picker(),
      history: history,
      settings: settings,
      // The fake engine's logits are not those of a real tile; the gate is
      // tested on real tiles and logits in test/domain/input_gate_test.dart.
      gate: const InputGate.disabled(),
    );
  });

  Future<void> start(WidgetTester t, AppSettings initial) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await t.pumpWidget(PathologyApp(initialSettings: initial));
      // Let asset loading finish outside fake async.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
  }

  testWidgets('end to end: introduction -> sample tile -> result -> history', (
    t,
  ) async {
    await start(t, const AppSettings());

    // The introduction cannot be finished without acknowledging the
    // disclaimer, and finishing it is remembered.
    final next = find.byKey(const Key('onboarding-next'));
    await t.tap(next);
    await t.pumpAndSettle();
    await t.tap(next);
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(next).onPressed, isNull);
    await t.tap(find.byKey(const Key('onboarding-accept')));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(next);
      // Build the home screen here, so its asset reads can complete.
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(settings.saved?.onboardingDone, isTrue);

    expect(find.text('PathMNIST SmallCNN'), findsOneWidget);
    expect(find.text('Research demo — not for diagnosis.'), findsOneWidget);
    // The bundled model is trained, so the random-weights warning is hidden
    // (widgets_test checks the warning itself).
    expect(find.byKey(const Key('untrained-warning')), findsNothing);

    // The sample strip is below the fold: scroll, then let it load.
    await t.runAsync(() async {
      await t.drag(find.byType(ListView).first, const Offset(0, -600));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    final sample = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('sample-'),
    );
    expect(sample, findsWidgets);
    await t.runAsync(() async {
      await t.tap(sample.first);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();

    // The result viewer has no title bar; the verdict heads its sheet.
    expect(find.byKey(const Key('verdict-confident')), findsOneWidget);
    expect(find.text('Normal mucosa'), findsWidgets);
    expect(history.items, hasLength(1));

    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('History'));
    await t.pumpAndSettle();
    expect(find.text('Normal mucosa'), findsOneWidget);
  });

  testWidgets('tissue map demo: 36 tiles, legend and agreement', (t) async {
    await start(t, const AppSettings(onboardingDone: true));
    expect(find.byKey(const Key('onboarding-next')), findsNothing);

    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('open-demo-map')));
      // Decoding the mosaic and 36 fake inferences, outside fake async.
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
        if (find.byKey(const Key('map-legend')).evaluate().isNotEmpty) break;
      }
    });
    await t.pumpAndSettle();

    expect(find.text('Tissue map'), findsOneWidget);
    expect(find.byKey(const Key('map-legend')), findsOneWidget);
    // The fake engine says "normal mucosa" with 98% for every tile; the
    // mosaic has 4 normal-mucosa tiles out of 36, so agreement is 4/36.
    expect(find.textContaining('Normal mucosa · 36'), findsOneWidget);
    // Also in the sheet's status pill, so check the sentence itself.
    expect(
      t.widget<Text>(find.byKey(const Key('map-agreement'))).data,
      contains('11.1%'),
    );

    await t.tap(find.text('True labels'));
    await t.pumpAndSettle();
    expect(find.textContaining('Normal mucosa · 4'), findsOneWidget);
  });

  testWidgets('live mode: home card -> live label -> capture -> result', (
    t,
  ) async {
    // A real YUV frame through the real conversion and preprocessing; only
    // the camera and the network (fixed logits) are fakes.
    final camera = FakeSource();
    await sl.reset();
    configureDependencies(
      bundle: _DiskBundle(),
      engine: _Engine(),
      picker: _Picker(),
      history: history,
      settings: settings,
      liveCamera: () => LiveCamera(
        source: camera,
        preview: (_) => const ColoredBox(color: Colors.black),
        previewSize: () => const Size(480, 640),
      ),
      frameTileExtractor: _SyncExtractor(),
      // A synthetic frame and fixed logits: see the note in setUp.
      gate: const InputGate.disabled(),
    );
    await start(t, const AppSettings(onboardingDone: true));

    await t.tap(find.byKey(const Key('open-live')));
    await t.pumpAndSettle();
    expect(camera.starts, 1);
    expect(find.text('Aim at the tissue…'), findsOneWidget);

    await t.runAsync(() async {
      camera.onFrame!(pinkFrame());
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump();
    expect(find.text('Normal mucosa'), findsOneWidget);

    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('live-capture')));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(find.byKey(const Key('verdict-confident')), findsOneWidget);
    await t.scrollUntilVisible(
      find.textContaining('Live camera'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Live camera'), findsOneWidget);
    expect(history.items.single.sourceLabel, 'live');
    expect(history.items.single.tile.size, 64);

    // Back to the frozen live page, then home: the camera is released.
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('live-resume')), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(camera.stops, greaterThanOrEqualTo(1));
  });
}

class _SyncExtractor implements FrameTileExtractor {
  @override
  Future<Result<RgbTile>> call(CameraFrame frame, int size) async => Ok(
    FrameConverter.tileFromFrame(frame, size, fraction: liveSquareFraction),
  );
}

/// 160 x 120 YUV420 with an H&E-like pink-purple tint and some texture.
CameraFrame pinkFrame() {
  const w = 160, h = 120;
  final y = Uint8List(w * h);
  for (var i = 0; i < y.length; i++) {
    y[i] = 110 + (i * 37 % 60);
  }
  final u = Uint8List((w ~/ 2) * (h ~/ 2))
    ..fillRange(0, (w ~/ 2) * (h ~/ 2), 140);
  final v = Uint8List((w ~/ 2) * (h ~/ 2))
    ..fillRange(0, (w ~/ 2) * (h ~/ 2), 160);
  return CameraFrame(
    width: w,
    height: h,
    format: FramePixelFormat.yuv420,
    rotationDegrees: 90,
    planes: [
      FramePlane(bytes: y, rowStride: w, pixelStride: 1),
      FramePlane(bytes: u, rowStride: w ~/ 2, pixelStride: 1),
      FramePlane(bytes: v, rowStride: w ~/ 2, pixelStride: 1),
    ],
  );
}
