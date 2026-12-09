import '../../../../core/result.dart';
import '../entities/model_info.dart';
import '../entities/pipeline_trace.dart';
import '../entities/rgb_tile.dart';
import '../repositories/classifier_repository.dart';
import '../services/preprocessor.dart';
import '../services/selective_classifier.dart';

/// Runs exactly the classification pipeline of [ClassifyTile], but keeps
/// every intermediate so the app can show them.
class TracePipeline {
  TracePipeline(this._repo, this._preprocessorFor);

  final ClassifierRepository _repo;
  final Preprocessor Function(ModelInfo info) _preprocessorFor;

  Future<Result<PipelineTrace>> call(RgbTile tile, ModelInfo model) async {
    final input = _preprocessorFor(model)(tile);
    final out = await _repo.infer(input);
    return switch (out) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => Ok(
        PipelineTrace(
          input: input,
          inputSize: model.inputSize,
          logits: value.logits,
          plainProbabilities: SelectiveClassifier.softmax(value.logits),
          probabilities: SelectiveClassifier.softmax(
            value.logits,
            temperature: model.temperature,
          ),
          temperature: model.temperature,
          threshold: model.abstainThreshold,
          cam: value.cam,
        ),
      ),
    };
  }
}
