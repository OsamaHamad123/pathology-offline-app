/// Exponential moving average over class probabilities, so a live label
/// does not flicker from frame to frame.
///
/// With a window of N frames, alpha = 2 / (N + 1): the usual EMA whose
/// centre of mass matches an N-frame simple average. The result is still a
/// probability vector (it sums to 1), so the abstain threshold applies to it
/// as to a single prediction.
class PredictionSmoother {
  PredictionSmoother({this.window = 5})
    : assert(window >= 1),
      alpha = 2 / (window + 1);

  final int window;
  final double alpha;

  List<double>? _value;

  /// The current smoothed probabilities, or null before the first update.
  List<double>? get value => _value;

  List<double> add(List<double> probs) {
    final v = _value;
    if (v == null || v.length != probs.length) {
      return _value = List<double>.of(probs);
    }
    return _value = [
      for (var i = 0; i < v.length; i++) v[i] + alpha * (probs[i] - v[i]),
    ];
  }

  void reset() => _value = null;
}
