import 'package:equatable/equatable.dart';

/// Summary of a set of measured run times.
class LatencyStats extends Equatable {
  const LatencyStats({
    required this.count,
    required this.min,
    required this.median,
    required this.p90,
    required this.max,
  });

  /// Throws [ArgumentError] for an empty list.
  factory LatencyStats.of(List<Duration> samples) {
    if (samples.isEmpty) throw ArgumentError('no samples');
    final s = [for (final d in samples) d.inMicroseconds]..sort();
    final n = s.length;
    final median = n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) ~/ 2;
    // Nearest-rank percentile: the smallest value with at least 90% of the
    // samples at or below it.
    final rank = (0.9 * n).ceil().clamp(1, n);
    return LatencyStats(
      count: n,
      min: Duration(microseconds: s.first),
      median: Duration(microseconds: median),
      p90: Duration(microseconds: s[rank - 1]),
      max: Duration(microseconds: s.last),
    );
  }

  final int count;
  final Duration min;
  final Duration median;
  final Duration p90;
  final Duration max;

  @override
  List<Object?> get props => [count, min, median, p90, max];
}
