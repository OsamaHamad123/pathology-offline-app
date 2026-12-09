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
}
