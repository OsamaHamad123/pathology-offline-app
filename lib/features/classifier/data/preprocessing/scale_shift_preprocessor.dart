import 'dart:typed_data';

import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/preprocessor.dart';

/// x = rgb * scale + offset, HWC uint8 -> NCHW float32. With scale = 1/255 and
/// offset = -0.5 this is `model.to_input` from the training code: no per-channel
/// mean/std, because that would itself be a colour normalisation.
class ScaleShiftPreprocessor implements Preprocessor {
  const ScaleShiftPreprocessor({
    required this.scale,
    required this.offset,
    this.transforms = const [],
  });

  final double scale;
  final double offset;

  /// Optional colour steps (e.g. stain normalisation), applied in order.
  final List<TileTransform> transforms;

  @override
  Float32List call(RgbTile tile) {
    var t = tile;
    for (final f in transforms) {
      t = f(t);
    }
    final n = t.size * t.size;
    final out = Float32List(3 * n);
    final rgb = t.rgb;
    for (var p = 0; p < n; p++) {
      out[p] = rgb[3 * p] * scale + offset; // R plane
      out[n + p] = rgb[3 * p + 1] * scale + offset; // G plane
      out[2 * n + p] = rgb[3 * p + 2] * scale + offset; // B plane
    }
    return out;
  }
}
