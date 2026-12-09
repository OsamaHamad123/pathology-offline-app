import 'package:equatable/equatable.dart';

import 'model_variant.dart';

/// The outcome of classifying one tile.
class Prediction extends Equatable {
  const Prediction({
    required this.probabilities,
    required this.threshold,
    required this.inferenceTime,
    required this.totalTime,
    required this.variant,
    required this.modelVersion,
  });

  /// Softmax probabilities, in model class order.
  final List<double> probabilities;

  /// The abstain threshold that was in force for this prediction.
  final double threshold;

  /// Time inside the ONNX Runtime call (incl. the platform channel).
  final Duration inferenceTime;

  /// Preprocessing + inference + softmax.
  final Duration totalTime;
  final ModelVariant variant;
  final String modelVersion;

  int get topIndex {
    var best = 0;
    for (var i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[best]) best = i;
    }
    return best;
  }

  double get confidence => probabilities[topIndex];

  /// Selective prediction: refuse to name a class when not confident enough.
  bool get abstained => confidence < threshold;

  /// Class indices sorted by probability, highest first.
  List<int> get ranking =>
      List<int>.generate(probabilities.length, (i) => i)
        ..sort((a, b) => probabilities[b].compareTo(probabilities[a]));

  @override
  List<Object?> get props => [
    probabilities,
    threshold,
    inferenceTime,
    totalTime,
    variant,
    modelVersion,
  ];
}
