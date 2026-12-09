import '../../../../core/result.dart';
import '../entities/crop_region.dart';
import '../entities/model_info.dart';
import '../entities/prediction.dart';
import '../entities/rgb_tile.dart';
import '../entities/tissue_map.dart';
import '../repositories/image_repository.dart';
import '../services/input_gate.dart';
import 'classify_tile.dart';

/// Splits a region into grid x grid tiles and classifies each one with the
/// same pipeline as a single tile, so a map cell and a single result agree.
///
/// The input gate runs twice: once on the whole region (colour only; a
/// keyboard or a face is refused before any tile is classified), and on
/// every tile (a tile it does not accept is "not tissue"). When more than
/// half of the tiles are not tissue, the whole map is refused.
class MapTissue {
  MapTissue(this._images, this._classify, {this._gate = const InputGate()});

  final ImageRepository _images;
  final ClassifyTile _classify;
  final InputGate _gate;

  Future<Result<TissueMap>> call({
    required SourceImage image,
    required CropRegion region,
    required int grid,
    required ModelInfo model,
    List<int>? groundTruth,
    void Function(Prediction cell, int done, int total)? onCell,
    void Function(GateDecision gate)? onGate,
    bool Function()? isCancelled,
  }) async {
    final clock = Stopwatch()..start();
    final tiles = await _images.extractGrid(
      image,
      region,
      grid,
      model.inputSize,
    );
    if (tiles case Err(:final failure)) return Err(failure);
    final list = (tiles as Ok<List<RgbTile>>).value;
    final whole = _gate.region(list);
    if (whole.isRejected) {
      return Err(Failure(FailureKind.notTissue, whole));
    }
    final cells = <Prediction>[];
    final gates = <GateDecision>[];
    for (final tile in list) {
      if (isCancelled?.call() ?? false) {
        return const Err(Failure(FailureKind.cancelled));
      }
      final p = await _classify(tile, model);
      if (p case Err(:final failure)) return Err(failure);
      final cell = (p as Ok<Prediction>).value;
      final gate = _gate.check(tile, logits: cell.logits);
      cells.add(cell);
      gates.add(gate);
      onGate?.call(gate);
      onCell?.call(cell, cells.length, list.length);
    }
    final map = TissueMap(
      grid: grid,
      region: region,
      cells: cells,
      tiles: list,
      elapsed: clock.elapsed,
      groundTruth: groundTruth,
      gates: gates,
    );
    if (map.notTissueCount * 2 > cells.length) {
      return Err(Failure(FailureKind.notTissue, mostlyNotTissue(gates)));
    }
    return Ok(map);
  }

  /// The refusal for a map whose tiles are mostly not tissue: the reasons
  /// of its refused tiles, most frequent first.
  static GateDecision mostlyNotTissue(List<GateDecision> gates) {
    final count = <GateReason, int>{};
    for (final g in gates) {
      for (final r in g.reasons) {
        count.update(r, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final reasons = count.keys.toList()
      ..sort((a, b) {
        final c = count[b]!.compareTo(count[a]!);
        return c != 0 ? c : a.index.compareTo(b.index);
      });
    return GateDecision(GateLevel.reject, reasons);
  }
}
