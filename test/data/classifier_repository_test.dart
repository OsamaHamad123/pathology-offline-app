import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/datasources/model_meta_source.dart';
import 'package:pathology_offline/features/classifier/data/repositories/classifier_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/classifier_repository.dart';

class FakeEngine implements InferenceEngine {
  String? opened;
  String? openedSha;
  int runs = 0;
  bool failOpen = false;
  List<double> logits = List.filled(9, 0);

  @override
  Future<void> open(String assetKey, {required String sha256}) async {
    if (failOpen) throw StateError('boom');
    opened = assetKey;
    openedSha = sha256;
  }

  List<String> requested = const [];

  @override
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  }) async {
    expect(input.length, shape.reduce((a, b) => a * b));
    expect(inputName, 'tile');
    expect(outputNames.first, 'logits');
    requested = outputNames;
    runs++;
    return {
      for (final n in outputNames)
        n: n == 'cam' ? List<double>.filled(9 * 8 * 8, 0.5) : logits,
    };
  }

  @override
  Future<void> close() async => opened = null;
}

class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

void main() {
  late FakeEngine engine;
  late ClassifierRepositoryImpl repo;
  final meta = jsonDecode(
    File('assets/model/model_meta.json').readAsStringSync(),
  );

  setUp(() {
    engine = FakeEngine();
    repo = ClassifierRepositoryImpl(ModelMetaSource(DiskBundle()), engine);
  });

  test('loads the default variant and warms up once', () async {
    final r = await repo.load();
    final info = (r as Ok<ModelInfo>).value;
    expect(info.variant.name, meta['default_variant']);
    expect(engine.opened, meta['variants'][meta['default_variant']]['file']);
    expect(
      engine.openedSha,
      meta['variants'][meta['default_variant']]['sha256'],
    );
    expect(engine.runs, 1, reason: 'warm-up run');
  });

  test('switches to int8 on request', () async {
    await repo.load(variant: ModelVariant.int8);
    expect(engine.opened, 'assets/model/pathology_cnn_int8.onnx');
    expect(engine.openedSha, meta['variants']['int8']['sha256']);
  });

  test('the on-disk model copy is named by content, so updates are seen', () {
    const key = 'assets/model/pathology_cnn_int8.onnx';
    final a = cachedModelName(key, 'a' * 64);
    final b = cachedModelName(key, 'b' * 64);
    expect(a, '${'a' * 16}_pathology_cnn_int8.onnx');
    expect(a, isNot(b));
    expect(() => cachedModelName(key, 'not-a-hash'), throwsArgumentError);
  });

  test('infer also returns the class activation maps', () async {
    await repo.load();
    engine.logits = List.filled(9, 0.5);
    final r = await repo.infer(Float32List(12288));
    expect(engine.requested, ['logits', 'cam']);
    final cam = (r as Ok<InferenceOutput>).value.cam!;
    expect(cam.size, 8);
    expect(cam.mean(0), closeTo(0.5, 1e-12));
  });

  test('infer before load is an error, not a crash', () async {
    final r = await repo.infer(Float32List(12288));
    expect((r as Err).failure.kind, FailureKind.inference);
  });

  test('wrong number of logits is reported', () async {
    await repo.load();
    engine.logits = [1, 2, 3];
    final r = await repo.infer(Float32List(12288));
    expect(r, isA<Err>());
  });

  test('engine failure on load becomes a modelLoad failure', () async {
    engine.failOpen = true;
    final r = await repo.load();
    expect((r as Err).failure.kind, FailureKind.modelLoad);
  });
}
