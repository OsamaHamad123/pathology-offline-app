import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'rgb_tile.dart';
import 'tissue_map.dart';

/// A tissue map kept in the history: the tiles the model saw, stitched into
/// one image, and the probabilities of every cell.
class SavedMap extends Equatable {
  const SavedMap({
    required this.id,
    required this.createdAt,
    required this.grid,
    required this.mosaic,
    required this.probabilities,
    required this.threshold,
    required this.elapsed,
    required this.modelVersion,
    this.groundTruth,
    this.notTissue,
  });

  factory SavedMap.of(TissueMap map, {required String id, DateTime? at}) {
    final t = map.tiles.first.size;
    final side = map.grid * t;
    final rgb = Uint8List(side * side * 3);
    for (var c = 0; c < map.tiles.length; c++) {
      final tile = map.tiles[c];
      final r0 = (c ~/ map.grid) * t, c0 = (c % map.grid) * t;
      for (var y = 0; y < t; y++) {
        rgb.setRange(
          ((r0 + y) * side + c0) * 3,
          ((r0 + y) * side + c0 + t) * 3,
          tile.rgb,
          y * t * 3,
        );
      }
    }
    return SavedMap(
      id: id,
      createdAt: at ?? DateTime.now(),
      grid: map.grid,
      mosaic: RgbTile(size: side, rgb: rgb),
      probabilities: [for (final p in map.cells) p.probabilities],
      threshold: map.cells.first.threshold,
      elapsed: map.elapsed,
      modelVersion: map.cells.first.modelVersion,
      groundTruth: map.groundTruth,
      notTissue: map.notTissueCount == 0
          ? null
          : [for (var i = 0; i < map.cells.length; i++) map.notTissue(i)],
    );
  }

  final String id;
  final DateTime createdAt;
  final int grid;
  final RgbTile mosaic;
  final List<List<double>> probabilities;
  final double threshold;
  final Duration elapsed;
  final String modelVersion;
  final List<int>? groundTruth;

  /// Cells the input gate did not accept (null = all were tissue).
  final List<bool>? notTissue;

  bool isNotTissue(int i) => notTissue?[i] ?? false;

  int get notTissueCount => notTissue?.where((b) => b).length ?? 0;

  int top(int i) {
    final p = probabilities[i];
    var best = 0;
    for (var k = 1; k < p.length; k++) {
      if (p[k] > p[best]) best = k;
    }
    return best;
  }

  /// A tissue cell the model would not call (never a not-tissue cell).
  bool abstained(int i) =>
      !isNotTissue(i) && probabilities[i].reduce(math.max) < threshold;

  int get uncertainCount =>
      [for (var i = 0; i < probabilities.length; i++) i]
          .where(abstained)
          .length;

  Map<int, int> get confidentCounts {
    final m = <int, int>{};
    for (var i = 0; i < probabilities.length; i++) {
      if (!abstained(i) && !isNotTissue(i)) {
        m.update(top(i), (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return m;
  }

  @override
  List<Object?> get props => [id, createdAt, grid, probabilities];
}
