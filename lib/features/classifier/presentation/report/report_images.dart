import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/entities/class_activation_map.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/entities/saved_map.dart';
import '../widgets/cam_overlay.dart';
import '../widgets/class_colors.dart';

/// The pictures of the shared reports, drawn pixel by pixel with the same
/// colours as the screen (no widget tree, so they also work in tests).
abstract final class ReportImages {
  static img.Image _image(RgbTile t) => img.Image.fromBytes(
    width: t.size,
    height: t.size,
    bytes: Uint8List.fromList(t.rgb).buffer,
    numChannels: 3,
  );

  /// Linear blend of [base] toward [argb] by [alpha] (0..1).
  static void _blend(img.Pixel p, int argb, double alpha) {
    final r = (argb >> 16) & 0xFF, g = (argb >> 8) & 0xFF, b = argb & 0xFF;
    p
      ..r = p.r + (r - p.r) * alpha
      ..g = p.g + (g - p.g) * alpha
      ..b = p.b + (b - p.b) * alpha;
  }

  /// The tile enlarged [scale] times with square pixels (no smoothing, so
  /// what is printed is exactly what the model saw).
  static Uint8List tilePng(RgbTile tile, {int scale = 4}) => img.encodePng(
    img.copyResize(
      _image(tile),
      width: tile.size * scale,
      height: tile.size * scale,
      interpolation: img.Interpolation.nearest,
    ),
  );

  /// The tile with the evidence map of [classIndex] on top, like [CamTile].
  static Uint8List camPng(
    RgbTile tile,
    ClassActivationMap cam,
    int classIndex, {
    int scale = 4,
  }) {
    final side = tile.size * scale;
    final out = img.copyResize(
      _image(tile),
      width: side,
      height: side,
      interpolation: img.Interpolation.nearest,
    );
    final values = cam.normalised(classIndex);
    final n = cam.size;
    for (final p in out) {
      final v = camSample(
        values,
        n,
        (p.y + 0.5) / side * n,
        (p.x + 0.5) / side * n,
      );
      final a = heatAlpha(v);
      if (a > 0) _blend(p, heatColor(v).toARGB32(), a);
    }
    return img.encodePng(out);
  }

  /// The tiles of a map with the model's class colours painted over them;
  /// uncertain cells are darkened and hatched, as on the screen.
  static Uint8List mapPng(
    SavedMap map,
    List<String> classes, {
    double opacity = 0.55,
    int scale = 2,
  }) {
    final side = map.mosaic.size * scale;
    final out = img.copyResize(
      _image(map.mosaic),
      width: side,
      height: side,
      interpolation: img.Interpolation.nearest,
    );
    final cell = side / map.grid;
    final hatchStep = cell / 5;
    const white = 0xFFFFFFFF, black = 0xFF000000;
    for (final p in out) {
      final row = (p.y / cell).floor().clamp(0, map.grid - 1);
      final col = (p.x / cell).floor().clamp(0, map.grid - 1);
      final i = row * map.grid + col;
      if (map.abstained(i)) {
        _blend(p, black, opacity * 0.6);
        // Diagonal lines, bottom-left to top-right, as in MapPainter.
        final d = (p.x - col * cell) + (p.y - row * cell);
        if (d % hatchStep < 1.5) _blend(p, white, (opacity + 0.1).clamp(0, 1));
      } else {
        final c = map.top(i);
        final name = c < classes.length ? classes[c] : '';
        _blend(p, classColor(name).toARGB32(), opacity);
      }
      // Thin grid lines between cells.
      final onLine =
          (col > 0 && p.x - col * cell < 1) ||
          (row > 0 && p.y - row * cell < 1);
      if (onLine) _blend(p, white, 0.35);
    }
    return img.encodePng(out);
  }
}
