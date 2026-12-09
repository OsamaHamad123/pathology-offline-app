import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/entities/crop_region.dart';
import '../../domain/entities/rgb_tile.dart';

/// Pure image operations (no Flutter), safe to run in a background isolate.
abstract final class TileCodec {
  /// Decodes, applies EXIF orientation, and returns display bytes plus the
  /// upright size. Re-encodes only when the orientation had to be baked in, so
  /// the preview and the crop always see the same pixels.
  static ({Uint8List bytes, int width, int height}) normalise(
    Uint8List encoded,
  ) {
    final decoded = img.decodeImage(encoded);
    if (decoded == null) throw const FormatException('unsupported image');
    final orientation = decoded.exif.imageIfd.orientation ?? 1;
    if (orientation == 1) {
      return (bytes: encoded, width: decoded.width, height: decoded.height);
    }
    final upright = img.bakeOrientation(decoded);
    return (
      bytes: img.encodeJpg(upright, quality: 95),
      width: upright.width,
      height: upright.height,
    );
  }

  /// Crops a normalised region and resizes it to size x size with area
  /// averaging (the right filter for shrinking: it does not alias).
  static RgbTile extract(Uint8List encoded, CropRegion r, int size) {
    final image = _decodeUpright(encoded);
    final (:x, :y, :w, :h) = _pixels(image, r);
    return _cell(image, x, y, w, h, size);
  }

  /// Splits a normalised region into grid x grid cells, row by row, each
  /// resized like [extract]. Cell edges are rounded so cells tile the region
  /// exactly, with no gap or overlap.
  static List<RgbTile> extractGrid(
    Uint8List encoded,
    CropRegion r,
    int grid,
    int size,
  ) {
    if (grid < 1) throw ArgumentError.value(grid, 'grid');
    final image = _decodeUpright(encoded);
    final (:x, :y, :w, :h) = _pixels(image, r);
    if (w < grid || h < grid) {
      throw ArgumentError('region of ${w}x$h px is too small for $grid cells');
    }
    int edge(int origin, int length, int i) =>
        origin + (length * i / grid).round();
    return [
      for (var row = 0; row < grid; row++)
        for (var col = 0; col < grid; col++)
          _cell(
            image,
            edge(x, w, col),
            edge(y, h, row),
            edge(x, w, col + 1) - edge(x, w, col),
            edge(y, h, row + 1) - edge(y, h, row),
            size,
          ),
    ];
  }

  /// Resizes a raw RGB buffer (HWC, 3 bytes per pixel, no padding) to
  /// size x size with exactly the filter [extract] uses, so a live camera
  /// frame is shrunk the same way as a framed photo.
  static RgbTile fromRgb(Uint8List rgb, int width, int height, int size) {
    if (rgb.length != width * height * 3) {
      throw ArgumentError('expected ${width * height * 3} bytes');
    }
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgb.buffer,
      bytesOffset: rgb.offsetInBytes,
      numChannels: 3,
      order: img.ChannelOrder.rgb,
    );
    return _cell(image, 0, 0, width, height, size);
  }

  static img.Image _decodeUpright(Uint8List encoded) {
    final decoded = img.decodeImage(encoded);
    if (decoded == null) throw const FormatException('unsupported image');
    return img.bakeOrientation(decoded);
  }

  static ({int x, int y, int w, int h}) _pixels(img.Image image, CropRegion r) {
    final x = (r.left * image.width).round().clamp(0, image.width - 1);
    final y = (r.top * image.height).round().clamp(0, image.height - 1);
    final w = math
        .max(1, (r.width * image.width).round())
        .clamp(1, image.width - x);
    final h = math
        .max(1, (r.height * image.height).round())
        .clamp(1, image.height - y);
    return (x: x, y: y, w: w, h: h);
  }

  static RgbTile _cell(img.Image image, int x, int y, int w, int h, int size) {
    var tile = img.copyCrop(image, x: x, y: y, width: w, height: h);
    if (tile.width != size || tile.height != size) {
      tile = img.copyResize(
        tile,
        width: size,
        height: size,
        interpolation: img.Interpolation.average,
      );
    }
    return toRgbTile(tile);
  }

  /// Decodes an image that is already a model-sized tile (bundled samples).
  static RgbTile decodeTile(Uint8List encoded, int size) {
    final image = img.decodeImage(encoded);
    if (image == null) throw const FormatException('unsupported image');
    if (image.width != size || image.height != size) {
      return extract(
        encoded,
        CropRegion.centreSquare(image.width, image.height),
        size,
      );
    }
    return toRgbTile(image);
  }

  static RgbTile toRgbTile(img.Image image) {
    final rgb8 = image.convert(format: img.Format.uint8, numChannels: 3);
    final bytes = rgb8.getBytes(order: img.ChannelOrder.rgb);
    return RgbTile(size: image.width, rgb: Uint8List.fromList(bytes));
  }

  static Uint8List encodePng(RgbTile tile) {
    final image = img.Image.fromBytes(
      width: tile.size,
      height: tile.size,
      bytes: tile.rgb.buffer,
      bytesOffset: tile.rgb.offsetInBytes,
      numChannels: 3,
      order: img.ChannelOrder.rgb,
    );
    return img.encodePng(image);
  }
}
