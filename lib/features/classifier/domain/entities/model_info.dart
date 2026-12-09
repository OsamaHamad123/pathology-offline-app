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
    this.temperature = 1,
    this.testCoverage,
    this.testRisk,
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

  /// Abstain when the top probability, softmax(logits / [temperature]),
  /// is below this.
  final double abstainThreshold;
  final bool thresholdCalibrated;

  /// Temperature fitted on validation data; 1 means plain softmax.
  final double temperature;

  /// Share of test tiles answered at [abstainThreshold], and the error rate
  /// among them, as measured by the export script.
  final double? testCoverage, testRisk;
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
    temperature,
  ];
}
