import 'dart:typed_data';

import '../entities/rgb_tile.dart';

/// Turns a tile into the exact float tensor the network expects.
///
/// Kept as an interface so colour handling can change without touching the
/// rest of the app: a stain normaliser (Macenko, Reinhard) is a
/// [TileTransform] run before the tensor is built.
abstract interface class Preprocessor {
  /// Returns a flat NCHW float32 tensor of shape [1, 3, size, size].
  Float32List call(RgbTile tile);
}

/// An RGB-to-RGB step applied before tensor conversion, e.g. stain
/// normalisation. Must return a tile of the same size.
abstract interface class TileTransform {
  String get id;
  RgbTile call(RgbTile tile);
}
