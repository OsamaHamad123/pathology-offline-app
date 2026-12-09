import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// A square RGB image tile, row-major, 3 bytes per pixel (HWC), no alpha.
/// This is what the model sees, before any normalisation.
class RgbTile extends Equatable {
  const RgbTile({required this.size, required this.rgb})
    : assert(size > 0),
      assert(
        rgb.length == size * size * 3,
        'expected ${size * size * 3} bytes, got ${rgb.length}',
      );

  final int size;
  final Uint8List rgb;

  @override
  List<Object?> get props => [size, rgb];
}
