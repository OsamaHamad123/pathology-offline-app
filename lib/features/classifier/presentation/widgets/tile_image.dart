import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/image/tile_codec.dart';
import '../../domain/entities/rgb_tile.dart';

/// Shows a model-sized tile enlarged with nearest-neighbour sampling, so the
/// user sees exactly the pixels the network saw (no smoothing).
class TileImage extends StatelessWidget {
  const TileImage({
    super.key,
    required this.tile,
    this.size = 96,
    this.radius = 12,
  });

  final RgbTile tile;
  final double size;
  final double radius;

  /// Encoded once per tile: a new byte list on every build is a new image
  /// to the image cache, so each rebuild decoded the tile again.
  static final _png = Expando<Uint8List>();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.memory(
        _png[tile] ??= TileCodec.encodePng(tile),
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.none,
        gaplessPlayback: true,
      ),
    );
  }
}
