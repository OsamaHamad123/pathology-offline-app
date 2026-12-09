import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/preprocessing/scale_shift_preprocessor.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/pipeline_trace.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/classifier_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/selective_classifier.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/trace_pipeline.dart';

import '../helpers.dart';

class _Repo implements ClassifierRepository {
  _Repo(this.logits, {this.fail = false});
  final List<double> logits;
  final bool fail;
  Float32List? seen;

  @override
  Future<Result<InferenceOutput>> infer(Float32List input) async {
    seen = input;
    if (fail) return const Err(Failure(FailureKind.inference));
    return Ok(InferenceOutput(logits, Duration.zero));
  }

  @override
  Future<Result<ModelInfo>> load({ModelVariant? variant}) async =>
      Ok(modelInfo());

  @override
  Future<void> dispose() async {}
}

void main() {
  TracePipeline trace(_Repo repo) => TracePipeline(
    repo,
    (i) => ScaleShiftPreprocessor(scale: i.scale, offset: i.offset),
  );

  test('keeps the tensor, logits and both softmaxes', () async {
    final logits = <double>[0, 1, 0, 0, 0, 0, 0, 3, 2.5];
    final repo = _Repo(logits);
    final info = modelInfo(threshold: 0.9, temperature: 0.85);
    final r = await trace(repo)(solidTile(255, 0, 128), info);
    final t = (r as Ok<PipelineTrace>).value;

    expect(t.input, same(repo.seen), reason: 'the tensor the model got');
    expect(t.logits, logits);
    expect(t.plainProbabilities, SelectiveClassifier.softmax(logits));
    expect(
      t.probabilities,
      SelectiveClassifier.softmax(logits, temperature: 0.85),
    );
    expect(t.topIndex, 7);
    expect(t.ranking.take(2), [7, 8]);
    // T < 1 sharpens: the top class gains, but stays the top class.
    expect(t.probabilities[7], greaterThan(t.plainProbabilities[7]));
    expect(t.abstained, t.confidence < 0.9);

    // x = rgb / 255 - 0.5, per channel (NCHW).
    expect(t.channel(0).every((v) => (v - 0.5).abs() < 1e-6), isTrue);
    expect(t.channel(1).every((v) => (v + 0.5).abs() < 1e-6), isTrue);
    final (lo, hi) = t.inputRange;
    expect(lo, closeTo(-0.5, 1e-6));
    expect(hi, closeTo(0.5, 1e-6));
  });

  test('passes inference failures through', () async {
    final r = await trace(_Repo(const [], fail: true))(
      solidTile(1, 2, 3),
      modelInfo(),
    );
    expect(r, isA<Err<PipelineTrace>>());
  });

  test('block sizes follow the input size (model.py: 64 -> 32 -> 16 -> 8)', () {
    expect(SmallCnnPlan.sizes(64), [32, 16, 8]);
    expect(SmallCnnPlan.blockChannels, [32, 64, 128]);
  });
}
