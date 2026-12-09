import '../entities/rgb_tile.dart';

/// Problems a tile can have before the model ever sees it.
enum QualityIssue {
  /// Coloured, but not in the pink/purple range of an H&E stain.
  notHe,

  /// No colour at all (a greyscale or black-and-white image).
  grayscale,
  blurry,
  tooDark,
  washedOut,
}

/// The four measurements the checks use (see results/quality_calibration.json
/// for the exact definitions; tools/calibrate_quality.py computes the same).
class TileStats {
  const TileStats({
    required this.sharpness,
    required this.brightness,
    required this.colouredFraction,
    required this.heFraction,
  });

  /// Variance of the 4-neighbour Laplacian of luma, interior pixels.
  final double sharpness;

  /// Mean luma, 0..255.
  final double brightness;

  /// Share of pixels with saturation >= 0.15.
  final double colouredFraction;

  /// Among coloured pixels, the share with G < R and G < B (pink/purple).
  final double heFraction;

  factory TileStats.of(RgbTile t) {
    final n = t.size;
    final rgb = t.rgb;
    final y = List<double>.filled(n * n, 0);
    var sumY = 0.0;
    var coloured = 0, heLike = 0;
    for (var i = 0; i < n * n; i++) {
      final r = rgb[3 * i], g = rgb[3 * i + 1], b = rgb[3 * i + 2];
      final v = 0.299 * r + 0.587 * g + 0.114 * b;
      y[i] = v;
      sumY += v;
      final mx = r > g ? (r > b ? r : b) : (g > b ? g : b);
      final mn = r < g ? (r < b ? r : b) : (g < b ? g : b);
      final sat = mx > 0 ? (mx - mn) / mx : 0.0;
      if (sat >= 0.15) {
        coloured++;
        if (g < r && g < b) heLike++;
      }
    }
    var s = 0.0, s2 = 0.0;
    var m = 0;
    for (var i = 1; i < n - 1; i++) {
      for (var j = 1; j < n - 1; j++) {
        final l =
            y[(i - 1) * n + j] +
            y[(i + 1) * n + j] +
            y[i * n + j - 1] +
            y[i * n + j + 1] -
            4 * y[i * n + j];
        s += l;
        s2 += l * l;
        m++;
      }
    }
    final mean = m == 0 ? 0.0 : s / m;
    return TileStats(
      sharpness: m == 0 ? 0 : s2 / m - mean * mean,
      brightness: sumY / (n * n),
      colouredFraction: coloured / (n * n),
      heFraction: heLike / (coloured == 0 ? 1 : coloured),
    );
  }
}

/// Warn-only checks, with thresholds chosen on the validation split
/// (tools/calibrate_quality.py). On the 7,180 clean test tiles: not-H&E 0.0%,
/// greyscale 0.0%, blurry 0.65%, too dark 0.21%, washed out 0.43% flagged.
///
/// Blur is not reported when the model says "background": bare glass is
/// smooth by nature, and would otherwise be the main false alarm.
abstract final class TileQuality {
  static const notHeColoured = 0.01;
  static const notHeShare = 0.1;
  static const grayColoured = 0.005;
  static const grayMaxBrightness = 225.0;
  static const blurSharpness = 549.948;
  static const darkBrightness = 79.7817;
  static const brightBrightness = 227.7357;

  static List<QualityIssue> check(RgbTile tile, {bool background = false}) =>
      issues(TileStats.of(tile), background: background);

  static List<QualityIssue> issues(TileStats s, {bool background = false}) => [
    if (s.colouredFraction >= notHeColoured && s.heFraction < notHeShare)
      QualityIssue.notHe,
    if (s.colouredFraction < grayColoured && s.brightness < grayMaxBrightness)
      QualityIssue.grayscale,
    if (s.sharpness < blurSharpness && !background) QualityIssue.blurry,
    if (s.brightness < darkBrightness) QualityIssue.tooDark,
    if (s.brightness > brightBrightness) QualityIssue.washedOut,
  ];
}
