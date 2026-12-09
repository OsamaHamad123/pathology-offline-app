import 'dart:math' as math;

/// Pure maths for selective prediction, kept free of Flutter so it is easy to
/// unit test and to compare with the Python side.
abstract final class SelectiveClassifier {
  /// Numerically stable softmax (subtract the max logit first), with
  /// temperature scaling: p = softmax(logits / temperature).
  static List<double> softmax(List<double> logits, {double temperature = 1}) {
    if (logits.isEmpty) throw ArgumentError('empty logits');
    if (!(temperature > 0)) {
      throw ArgumentError.value(temperature, 'temperature');
    }
    final m = logits.reduce(math.max);
    final e = [for (final z in logits) math.exp((z - m) / temperature)];
    final s = e.fold<double>(0, (a, b) => a + b);
    return [for (final v in e) v / s];
  }
}
