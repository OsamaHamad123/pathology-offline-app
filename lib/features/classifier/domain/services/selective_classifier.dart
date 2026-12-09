import 'dart:math' as math;

/// Pure maths for selective prediction, kept free of Flutter so it is easy to
/// unit test and to compare with the Python side.
abstract final class SelectiveClassifier {
  /// Numerically stable softmax (subtract the max logit first).
  static List<double> softmax(List<double> logits) {
    if (logits.isEmpty) throw ArgumentError('empty logits');
    final m = logits.reduce(math.max);
    final e = [for (final z in logits) math.exp(z - m)];
    final s = e.fold<double>(0, (a, b) => a + b);
    return [for (final v in e) v / s];
  }
}
