import 'package:equatable/equatable.dart';

import 'model_variant.dart';

/// What the app knows about the loaded model, read from `model_meta.json`.
class ModelInfo extends Equatable {
  const ModelInfo({
    required this.name,
    required this.version,
    required this.sourceCheckpoint,
    required this.trained,
    required this.parameters,
    required this.classes,
    required this.inputSize,
    required this.scale,
    required this.offset,
    required this.abstainThreshold,
    required this.thresholdCalibrated,
    required this.variant,
    required this.variantBytes,
    required this.trainingData,
  });

  final String name;
  final String version;
  final String sourceCheckpoint;

  /// False while the app ships random weights (pipeline test only).
  final bool trained;
  final int parameters;
  final List<String> classes;
  final int inputSize;

  /// Preprocessing: x = rgb * scale + offset.
  final double scale;
  final double offset;

  /// Abstain when the top softmax probability is below this.
  final double abstainThreshold;
  final bool thresholdCalibrated;
  final ModelVariant variant;

  /// File size of each available variant, in bytes.
  final Map<ModelVariant, int> variantBytes;
  final String trainingData;

  @override
  List<Object?> get props => [
    name,
    version,
    sourceCheckpoint,
    variant,
    abstainThreshold,
  ];
}
