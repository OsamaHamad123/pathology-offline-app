import 'dart:typed_data';

import '../../../../core/result.dart';
import '../entities/crop_region.dart';
import '../entities/rgb_tile.dart';

enum ImageOrigin { camera, gallery }

/// A decoded picture the user can choose a region from.
class SourceImage {
  const SourceImage({
    required this.bytes,
    required this.width,
    required this.height,
  });
  final Uint8List bytes; // encoded (JPEG/PNG), for display
  final int width;
  final int height;
}

abstract interface class ImageRepository {
  /// Null when the user cancels.
  Future<Result<SourceImage?>> pick(ImageOrigin origin);

  /// Crops [region] and resizes it to [size] x [size] RGB.
  Future<Result<RgbTile>> extractTile(
    SourceImage image,
    CropRegion region,
    int size,
  );

  /// A bundled sample tile (already at model resolution).
  Future<Result<RgbTile>> loadSample(String assetKey, int size);

  /// Asset keys of the bundled sample tiles.
  Future<List<String>> sampleKeys();

  /// Splits [region] into [grid] x [grid] cells, each resized to [size] x
  /// [size] RGB, row by row. The image is decoded once.
  Future<Result<List<RgbTile>>> extractGrid(
    SourceImage image,
    CropRegion region,
    int grid,
    int size,
  );

  /// The bundled demo mosaic of test tiles with its known labels.
  Future<Result<DemoMosaic>> loadDemoMosaic();
}

/// A mosaic of real test tiles laid out on a grid, so the tissue map can be
/// shown next to the ground truth. Not a real slide.
class DemoMosaic {
  const DemoMosaic({
    required this.image,
    required this.grid,
    required this.labels,
  });
  final SourceImage image;
  final int grid;
  final List<int> labels; // class index per cell, row by row
}
