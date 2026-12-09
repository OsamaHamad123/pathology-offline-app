import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/entities/class_activation_map.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../../domain/repositories/classifier_repository.dart';
import '../datasources/inference_engine.dart';
import '../datasources/model_meta_source.dart';
import '../models/model_meta.dart';

class ClassifierRepositoryImpl implements ClassifierRepository {
  ClassifierRepositoryImpl(this._metaSource, this._engine);

  final ModelMetaSource _metaSource;
  final InferenceEngine _engine;
  ModelMeta? _meta;
  ModelInfo? _info;

  @override
  Future<Result<ModelInfo>> load({ModelVariant? variant}) async {
    try {
      final meta = _meta ??= await _metaSource.load();
      final requested = variant ?? meta.defaultVariant;
      final v = meta.variantFiles.containsKey(requested)
          ? requested
          : meta.defaultVariant;
      await _engine.open(meta.variantFiles[v]!, sha256: meta.variantSha256[v]!);
      final info = meta.toInfo(v);
      _info = info;
      // Warm-up run: the first call pays for memory allocation, so the
      // latency shown to the user reflects steady state.
      final n = meta.inputShape.reduce((a, b) => a * b);
      await _engine.run(
        Float32List(n),
        meta.inputShape,
        inputName: meta.inputName,
        outputNames: [meta.outputName],
      );
      return Ok(info);
    } catch (e, st) {
      debugPrint('model load failed: $e\n$st');
      return Err(Failure(FailureKind.modelLoad, e));
    }
  }

  @override
  Future<Result<InferenceOutput>> infer(Float32List input) async {
    final meta = _meta;
    if (meta == null || _info == null) {
      return const Err(Failure(FailureKind.inference, 'model not loaded'));
    }
    try {
      final sw = Stopwatch()..start();
      final camName = meta.camName;
      final outs = await _engine.run(
        input,
        meta.inputShape,
        inputName: meta.inputName,
        outputNames: [meta.outputName, ?camName],
      );
      sw.stop();
      final logits = outs[meta.outputName]!;
      if (logits.length != meta.classes.length) {
        throw StateError(
          'expected ${meta.classes.length} logits, got ${logits.length}',
        );
      }
      final camValues = camName == null ? null : outs[camName];
      final cam = camValues == null
          ? null
          : ClassActivationMap(
              classes: meta.classes.length,
              size: meta.camSize!,
              values: camValues,
            );
      return Ok(InferenceOutput(logits, sw.elapsed, cam: cam));
    } catch (e) {
      return Err(Failure(FailureKind.inference, e));
    }
  }

  @override
  Future<void> dispose() => _engine.close();
}
