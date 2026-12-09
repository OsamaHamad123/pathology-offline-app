import '../services/input_gate.dart';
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
    List<GateDecision>? gates,
  }) : gates = gates ?? List.filled(cells.length, GateDecision.accepted),
       assert(cells.length == grid * grid),
       assert(tiles.length == cells.length),
       assert(gates == null || gates.length == cells.length),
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

  /// The input gate's verdict per cell. A cell that is not accepted is
  /// "not tissue": its class is never shown or counted.
  final List<GateDecision> gates;

  Prediction cell(int row, int col) => cells[row * grid + col];

  bool notTissue(int i) => !gates[i].isAccepted;

  int get notTissueCount => [
    for (var i = 0; i < cells.length; i++)
      if (notTissue(i)) i,
  ].length;

  /// Tissue cells the model would not call (not-tissue cells excluded).
  int get abstained => [
    for (var i = 0; i < cells.length; i++)
      if (!notTissue(i) && cells[i].abstained) i,
  ].length;

  /// Confident tissue cells per class index (abstentions and not-tissue
  /// cells are not counted).
  Map<int, int> get confidentCounts {
    final counts = <int, int>{};
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      if (notTissue(i) || c.abstained) continue;
      counts.update(c.topIndex, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Share of confident tissue cells that match the ground truth, or null
  /// when there is no ground truth or no confident cell.
  double? get confidentAccuracy {
    final gt = groundTruth;
    if (gt == null) return null;
    var n = 0, right = 0;
    for (var i = 0; i < cells.length; i++) {
      if (notTissue(i) || cells[i].abstained) continue;
      n++;
      if (cells[i].topIndex == gt[i]) right++;
    }
    return n == 0 ? null : right / n;
  }

  Duration get meanPerTile =>
      Duration(microseconds: elapsed.inMicroseconds ~/ cells.length);
}
