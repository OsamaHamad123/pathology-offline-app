import 'dart:typed_data';

import 'class_activation_map.dart';

/// Every intermediate of one classification, for the "How it works" page:
/// the input tensor, the raw logits, and the probabilities with and without
/// temperature scaling.
class PipelineTrace {
  const PipelineTrace({
    required this.input,
    required this.inputSize,
    required this.logits,
    required this.plainProbabilities,
    required this.probabilities,
    required this.temperature,
    required this.threshold,
    this.cam,
  });

  /// Flat NCHW float32 tensor [1, 3, inputSize, inputSize].
  final Float32List input;
  final int inputSize;
  final List<double> logits;

  /// softmax(logits), T = 1.
  final List<double> plainProbabilities;

  /// softmax(logits / [temperature]): what the app shows and thresholds.
  final List<double> probabilities;
  final double temperature;
  final double threshold;
  final ClassActivationMap? cam;

  int get topIndex => ranking.first;
  double get confidence => probabilities[topIndex];
  bool get abstained => confidence < threshold;

  /// Class indices, most probable first.
  List<int> get ranking =>
      List<int>.generate(probabilities.length, (i) => i)
        ..sort((a, b) => probabilities[b].compareTo(probabilities[a]));

  /// Values of channel [c] (0 = R, 1 = G, 2 = B), row-major.
  Float32List channel(int c) {
    final n = inputSize * inputSize;
    return Float32List.sublistView(input, c * n, (c + 1) * n);
  }

  (double, double) get inputRange {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final v in input) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    return (lo, hi);
  }
}

/// The SmallCNN layer plan, for the schematic. Taken from
/// stain-shift-pathology/src/model.py (SmallCNN, width 1.0): three blocks of
/// two 3x3 conv + BatchNorm + ReLU and a 2x2 max pool, with 32, 64 and 128
/// channels; then global average pooling, dropout and one linear layer.
abstract final class SmallCnnPlan {
  /// Output channels of the three blocks (model.py: c1, c2, c3).
  static const blockChannels = [32, 64, 128];

  /// Spatial size after each block, for an input of [inputSize] pixels.
  static List<int> sizes(int inputSize) => [
    for (var i = 1; i <= blockChannels.length; i++) inputSize >> i,
  ];
}
