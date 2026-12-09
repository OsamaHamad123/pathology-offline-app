import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/camera_frame.dart';
import '../../domain/entities/rgb_tile.dart';
import 'tile_codec.dart';

/// The square of the frame (in sensor pixels) the live mode classifies.
typedef FrameSquare = ({int left, int top, int side});

/// Pure-Dart camera frame conversion (no Flutter, no plugin), safe to run in
/// a background isolate and tested with hand-made frames.
abstract final class FrameConverter {
  /// The centred square covering [fraction] of the frame's shorter side.
  static FrameSquare centreSquare(int width, int height, double fraction) {
    if (width < 1 || height < 1) throw ArgumentError('empty frame');
    if (fraction <= 0 || fraction > 1) {
      throw ArgumentError.value(fraction, 'fraction');
    }
    final side = math.max(1, (math.min(width, height) * fraction).round());
    return (left: (width - side) ~/ 2, top: (height - side) ~/ 2, side: side);
  }

  /// Converts the [square] of [frame] to packed RGB (HWC, 3 bytes per pixel,
  /// side x side, still in sensor orientation).
  static Uint8List squareToRgb(CameraFrame frame, FrameSquare square) {
    final (:left, :top, :side) = square;
    if (left < 0 ||
        top < 0 ||
        left + side > frame.width ||
        top + side > frame.height) {
      throw RangeError(
        'square outside the ${frame.width}x${frame.height} '
        'frame',
      );
    }
    return switch (frame.format) {
      FramePixelFormat.yuv420 => yuv420ToRgb(frame, left, top, side, side),
      FramePixelFormat.bgra8888 => bgraToRgb(frame, left, top, side, side),
    };
  }

  /// YUV 4:2:0 (any row/pixel strides, so I420, NV12 and NV21 layouts all
  /// work) to RGB, full-range BT.601 as Android cameras deliver it:
  ///
  ///   R = Y + 1.402 (V - 128)
  ///   G = Y - 0.344136 (U - 128) - 0.714136 (V - 128)
  ///   B = Y + 1.772 (U - 128)
  ///
  /// in 16-bit fixed point, rounded, clamped to 0..255.
  static Uint8List yuv420ToRgb(
    CameraFrame frame,
    int left,
    int top,
    int width,
    int height,
  ) {
    if (frame.planes.length < 3) {
      throw ArgumentError('YUV420 needs 3 planes, got ${frame.planes.length}');
    }
    final yp = frame.planes[0], up = frame.planes[1], vp = frame.planes[2];
    final yBytes = yp.bytes, uBytes = up.bytes, vBytes = vp.bytes;
    final yRow = yp.rowStride, yPix = yp.pixelStride;
    final uRow = up.rowStride, uPix = up.pixelStride;
    final vRow = vp.rowStride, vPix = vp.pixelStride;
    final out = Uint8List(width * height * 3);
    var o = 0;
    for (var row = top; row < top + height; row++) {
      final yBase = row * yRow;
      final cRow = row >> 1;
      final uBase = cRow * uRow, vBase = cRow * vRow;
      for (var col = left; col < left + width; col++) {
        final y = yBytes[yBase + col * yPix];
        final cCol = col >> 1;
        final u = uBytes[uBase + cCol * uPix] - 128;
        final v = vBytes[vBase + cCol * vPix] - 128;
        out[o++] = _clamp(y + ((_rv * v + _half) >> 16));
        out[o++] = _clamp(y - ((_gu * u + _gv * v + _half) >> 16));
        out[o++] = _clamp(y + ((_bu * u + _half) >> 16));
      }
    }
    return out;
  }

  // Coefficients x 65536.
  static const _rv = 91881; // 1.402
  static const _gu = 22554; // 0.344136
  static const _gv = 46802; // 0.714136
  static const _bu = 116130; // 1.772
  static const _half = 32768;

  static int _clamp(int v) => v < 0 ? 0 : (v > 255 ? 255 : v);

  /// BGRA8888 (iOS) to RGB; alpha is dropped.
  static Uint8List bgraToRgb(
    CameraFrame frame,
    int left,
    int top,
    int width,
    int height,
  ) {
    if (frame.planes.isEmpty) throw ArgumentError('BGRA needs 1 plane');
    final p = frame.planes[0];
    final b = p.bytes;
    final pix = p.pixelStride == 0 ? 4 : p.pixelStride;
    final out = Uint8List(width * height * 3);
    var o = 0;
    for (var row = top; row < top + height; row++) {
      final base = row * p.rowStride;
      for (var col = left; col < left + width; col++) {
        final i = base + col * pix;
        out[o++] = b[i + 2];
        out[o++] = b[i + 1];
        out[o++] = b[i];
      }
    }
    return out;
  }

  /// Rotates a tile clockwise by a multiple of 90 degrees.
  static RgbTile rotate(RgbTile tile, int degrees) {
    final turns = ((degrees ~/ 90) % 4 + 4) % 4;
    if (degrees % 90 != 0) throw ArgumentError.value(degrees, 'degrees');
    if (turns == 0) return tile;
    final n = tile.size;
    final src = tile.rgb;
    final out = Uint8List(src.length);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        // Destination (r, c) takes the source pixel that lands there.
        final (sr, sc) = switch (turns) {
          1 => (n - 1 - c, r),
          2 => (n - 1 - r, n - 1 - c),
          _ => (c, n - 1 - r),
        };
        final d = 3 * (r * n + c), s = 3 * (sr * n + sc);
        out[d] = src[s];
        out[d + 1] = src[s + 1];
        out[d + 2] = src[s + 2];
      }
    }
    return RgbTile(size: n, rgb: out);
  }

  /// Centre square -> RGB -> size x size (the photo path's resize) ->
  /// upright. This is everything the live mode does before the model.
  static RgbTile tileFromFrame(
    CameraFrame frame,
    int size, {
    double fraction = 1,
  }) {
    final sq = centreSquare(frame.width, frame.height, fraction);
    final rgb = squareToRgb(frame, sq);
    final tile = TileCodec.fromRgb(rgb, sq.side, sq.side, size);
    return rotate(tile, frame.rotationDegrees);
  }
}
