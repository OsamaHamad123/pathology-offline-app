import 'crop_region.dart';
import 'prediction.dart';
import 'rgb_tile.dart';

/// A region of a photo split into grid x grid tiles, each classified on its
/// own. Cells are stored row by row.
class TissueMap {
  TissueMap({
    required this.grid,
    required this.region,
    required this.cells,
    required this.tiles,
    required this.elapsed,
    this.groundTruth,
  }) : assert(cells.length == grid * grid),
       assert(tiles.length == cells.length),
       assert(groundTruth == null || groundTruth.length == grid * grid);

  final int grid;
  final CropRegion region;
  final List<Prediction> cells;

  /// The model input of each cell, kept so a cell can be inspected.
  final List<RgbTile> tiles;

  /// Wall time of the whole map: every tile's preprocessing and inference.
  final Duration elapsed;

  /// Known class per cell, only for the bundled demo mosaic.
  final List<int>? groundTruth;

  Prediction cell(int row, int col) => cells[row * grid + col];

  int get abstained => cells.where((c) => c.abstained).length;

  /// Confident cells per class index (abstentions are not counted).
  Map<int, int> get confidentCounts {
    final counts = <int, int>{};
    for (final c in cells.where((c) => !c.abstained)) {
      counts.update(c.topIndex, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Share of confident cells that match the ground truth, or null when
  /// there is no ground truth or no confident cell.
  double? get confidentAccuracy {
    final gt = groundTruth;
    if (gt == null) return null;
    var n = 0, right = 0;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i].abstained) continue;
      n++;
      if (cells[i].topIndex == gt[i]) right++;
    }
    return n == 0 ? null : right / n;
  }

  Duration get meanPerTile =>
      Duration(microseconds: elapsed.inMicroseconds ~/ cells.length);
}
