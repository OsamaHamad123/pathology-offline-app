import '../../../../core/result.dart';
import '../entities/crop_region.dart';
import '../entities/model_info.dart';
import '../entities/prediction.dart';
import '../entities/rgb_tile.dart';
import '../entities/tissue_map.dart';
import '../repositories/image_repository.dart';
import 'classify_tile.dart';

/// Splits a region into grid x grid tiles and classifies each one with the
/// same pipeline as a single tile, so a map cell and a single result agree.
class MapTissue {
  MapTissue(this._images, this._classify);

  final ImageRepository _images;
  final ClassifyTile _classify;

  Future<Result<TissueMap>> call({
    required SourceImage image,
    required CropRegion region,
    required int grid,
    required ModelInfo model,
    List<int>? groundTruth,
    void Function(Prediction cell, int done, int total)? onCell,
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
    final cells = <Prediction>[];
    for (final tile in list) {
      if (isCancelled?.call() ?? false) {
        return const Err(Failure(FailureKind.cancelled));
      }
      final p = await _classify(tile, model);
      if (p case Err(:final failure)) return Err(failure);
      final cell = (p as Ok<Prediction>).value;
      cells.add(cell);
      onCell?.call(cell, cells.length, list.length);
    }
    return Ok(
      TissueMap(
        grid: grid,
        region: region,
        cells: cells,
        tiles: list,
        elapsed: clock.elapsed,
        groundTruth: groundTruth,
      ),
    );
  }
}
