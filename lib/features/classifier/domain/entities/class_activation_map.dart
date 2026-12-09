import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// Class activation maps (Zhou et al., 2016) for one tile: for every class a
/// [size]×[size] grid whose mean is that class's logit. Positive cells pushed
/// the network toward the class.
///
/// For this network (global average pooling, then one linear layer) the map
/// equals Grad-CAM. It shows where the evidence came from, not a lesion
/// outline.
class ClassActivationMap extends Equatable {
  ClassActivationMap({
    required this.classes,
    required this.size,
    required List<double> values,
  }) : values = List.unmodifiable(values) {
    if (values.length != classes * size * size) {
      throw ArgumentError(
        'expected ${classes * size * size} values, got ${values.length}',
      );
    }
  }

  final int classes;
  final int size;

  /// Row-major [class][row][col].
  final List<double> values;

  /// The map of class [c], with negatives set to zero and scaled so the
  /// strongest cell is 1. All zeros when nothing points toward [c].
  List<double> normalised(int c) {
    if (c < 0 || c >= classes) throw RangeError.index(c, this, 'class');
    final n = size * size;
    final out = [for (var i = 0; i < n; i++) math.max(0.0, values[c * n + i])];
    final mx = out.fold<double>(0, math.max);
    if (mx <= 0) return List.filled(n, 0);
    return [for (final v in out) v / mx];
  }

  /// Mean of the raw map of class [c]; equals the logit of [c].
  double mean(int c) {
    final n = size * size;
    var s = 0.0;
    for (var i = 0; i < n; i++) {
      s += values[c * n + i];
    }
    return s / n;
  }

  @override
  List<Object?> get props => [classes, size, values];
}
