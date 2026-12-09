import '../../../../core/result.dart';
import '../entities/model_info.dart';
import '../entities/prediction.dart';
import '../entities/rgb_tile.dart';
import '../repositories/classifier_repository.dart';
import '../services/preprocessor.dart';
import '../services/selective_classifier.dart';

/// Tile -> tensor -> logits -> probabilities -> (class or abstain).
class ClassifyTile {
  ClassifyTile(this._repo, this._preprocessorFor);

  final ClassifierRepository _repo;

  /// Built from the model metadata, so scale/offset always match the model.
  final Preprocessor Function(ModelInfo info) _preprocessorFor;

  Future<Result<Prediction>> call(RgbTile tile, ModelInfo model) async {
    final total = Stopwatch()..start();
    final input = _preprocessorFor(model)(tile);
    final out = await _repo.infer(input);
    return switch (out) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => () {
        final probs = SelectiveClassifier.softmax(
          value.logits,
          temperature: model.temperature,
        );
        total.stop();
        return Ok(
          Prediction(
            probabilities: probs,
            threshold: model.abstainThreshold,
            inferenceTime: value.elapsed,
            totalTime: total.elapsed,
            variant: model.variant,
            modelVersion: model.version,
            cam: value.cam,
            logits: value.logits,
          ),
        );
      }(),
    };
  }
}
