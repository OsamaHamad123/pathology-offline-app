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

/// Returns fixed logits: class 6 (normal mucosa) strongly ahead.
class _Engine implements InferenceEngine {
  @override
  Future<void> open(String assetKey) async {}
  @override
  Future<List<double>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required String outputName,
  }) async => [0, 0, 0, 0, 0, 0, 6, 0, 0];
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

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') return rootBundle.load(key);
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

void main() {
  late _History history;

  setUp(() async {
    await sl.reset();
    history = _History();
    configureDependencies(
      bundle: _DiskBundle(),
      engine: _Engine(),
      picker: _Picker(),
      history: history,
    );
  });

  testWidgets('end to end: sample tile -> result -> history', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    await t.runAsync(() async {
      await t.pumpWidget(const PathologyApp());
      // Let asset loading finish outside fake async.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();

    expect(find.text('PathMNIST SmallCNN'), findsOneWidget);
    expect(find.text('Research demo — not for diagnosis.'), findsOneWidget);
    expect(
      find.byKey(const Key('untrained-warning')),
      findsOneWidget,
      reason: 'shipping random weights must be visible',
    );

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

    expect(find.text('Result'), findsOneWidget);
    expect(find.byKey(const Key('verdict-confident')), findsOneWidget);
    expect(find.text('Normal mucosa'), findsWidgets);
    expect(history.items, hasLength(1));

    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('History'));
    await t.pumpAndSettle();
    expect(find.text('Normal mucosa'), findsOneWidget);
  });
}
