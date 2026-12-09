import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../entities/rgb_tile.dart';
import 'input_gate_params.g.dart';
import 'tile_quality.dart';

/// What the gate lets through.
enum GateLevel {
  /// Looks like an H&E tile: classify and show the result.
  accept,

  /// Probably not a usable H&E tile. The class is held back; the user may
  /// still ask for it ("Classify anyway (research)").
  warn,

  /// Not an H&E tissue image. No class is shown, and there is no override.
  reject,
}

/// Why the gate did not accept, from the cheapest check to the dearest.
enum GateReason {
  /// Stage 1: the colours are not the pink/purple of an H&E stain.
  notHeColours,

  /// Stage 1: too many nearly black pixels. Dense H&E from a darker stain
  /// can fail this too; the answer is held back because the model is
  /// unreliable on such tiles (results/external_pack_eval.md).
  mostlyDark,

  /// Stage 2: far darker than any training tile.
  tooDark,

  /// Stage 2: far brighter (washed out) than any training tile.
  tooBright,

  /// Stage 2: far less detail than any tissue training tile.
  blurred,

  /// Stage 3: the model finds it unlike the tiles it was trained on.
  unfamiliar,
}

/// The gate's verdict on one tile or region.
class GateDecision extends Equatable {
  const GateDecision(this.level, [this.reasons = const []]);

  static const accepted = GateDecision(GateLevel.accept);

  final GateLevel level;
  final List<GateReason> reasons;

  bool get isAccepted => level == GateLevel.accept;
  bool get isRejected => level == GateLevel.reject;

  /// Only a warning can be overridden, never a reject.
  bool get canOverride => level == GateLevel.warn;

  /// Refused only because it is mostly dark. The colours are H&E, so it may
  /// well be tissue: say that the model can't judge it, not "not tissue".
  bool get isOnlyDark =>
      isRejected &&
      reasons.length == 1 &&
      reasons.single == GateReason.mostlyDark;

  /// Stage of the first reason (1 colour, 2 exposure/texture, 3 model);
  /// 0 when accepted.
  int get stage => reasons.isEmpty ? 0 : InputGate.stageOf(reasons.first);

  @override
  List<Object?> get props => [level, reasons];
}

/// Stage-1 colour statistics of any RGB buffer (a tile or a whole region).
/// Definitions match tools/calibrate_ood_gate.py exactly.
class ColourStats {
  const ColourStats({
    required this.stainFraction,
    required this.offHueFraction,
    required this.darkFraction,
  });

  /// Share of pixels with min(R, B) - G >= stainDelta: the magenta cast every
  /// H&E pixel has, bare glass included.
  final double stainFraction;

  /// Share of clearly coloured pixels whose hue is outside the H&E band
  /// (greens, yellows, oranges, blues).
  final double offHueFraction;

  /// Share of nearly black pixels.
  final double darkFraction;

  factory ColourStats.of(Uint8List rgb) {
    final n = rgb.length ~/ 3;
    var stain = 0, off = 0, dark = 0;
    for (var i = 0; i < n; i++) {
      final r = rgb[3 * i], g = rgb[3 * i + 1], b = rgb[3 * i + 2];
      if ((r < b ? r : b) - g >= InputGateParams.stainDelta) stain++;
      if (0.299 * r + 0.587 * g + 0.114 * b < InputGateParams.darkLuma) dark++;
      final mx = r > g ? (r > b ? r : b) : (g > b ? g : b);
      final mn = r < g ? (r < b ? r : b) : (g < b ? g : b);
      if (mx < InputGateParams.chromaMinMax) continue;
      if ((mx - mn) / mx < InputGateParams.chromaSat) continue;
      if (!_inBand(_hue(r, g, b, mx, mn))) off++;
    }
    final d = n == 0 ? 1 : n;
    return ColourStats(
      stainFraction: stain / d,
      offHueFraction: off / d,
      darkFraction: dark / d,
    );
  }

  /// HSV hue in degrees, same formula and order of operations as numpy.
  static double _hue(int r, int g, int b, int mx, int mn) {
    final c = (mx - mn).toDouble();
    if (c <= 0) return 0;
    final double h;
    if (mx == r) {
      h = ((g - b) / c) % 6.0;
    } else if (mx == g) {
      h = (b - r) / c + 2.0;
    } else {
      h = (r - g) / c + 4.0;
    }
    return h * 60.0;
  }

  static bool _inBand(double h) {
    const lo = InputGateParams.hueLo, hi = InputGateParams.hueHi;
    return lo <= hi ? (h >= lo && h <= hi) : (h >= lo || h <= hi);
  }
}

/// Refuses inputs that are not H&E tissue tiles before any class is shown.
///
/// Three stages, cheapest first, all thresholds chosen on data by
/// tools/calibrate_ood_gate.py (rates in results/ood_gate_eval.json):
///  1. colour: is it pink/purple like an H&E stain? (also for a whole region)
///  2. exposure/texture: far darker, brighter or blurrier than training tiles?
///  3. model: is the out-of-distribution score of its logits unusually high?
class InputGate {
  const InputGate({this.enabled = true});

  /// A gate that accepts everything (tests of unrelated flows).
  const InputGate.disabled() : enabled = false;

  final bool enabled;

  /// Index of the "background" class: blur is not checked for it, bare
  /// glass is smooth by nature.
  static const backgroundIndex = 1;

  static int stageOf(GateReason r) => switch (r) {
    GateReason.notHeColours || GateReason.mostlyDark => 1,
    GateReason.tooDark || GateReason.tooBright || GateReason.blurred => 2,
    GateReason.unfamiliar => 3,
  };

  /// Stage 1 on any RGB buffer: a tile, or every pixel of a selected region.
  GateDecision colour(Uint8List rgb) {
    if (!enabled) return GateDecision.accepted;
    final s = ColourStats.of(rgb);
    final reasons = [
      if (s.stainFraction < InputGateParams.minStainFraction ||
          s.offHueFraction > InputGateParams.maxOffHueFraction)
        GateReason.notHeColours,
      if (s.darkFraction > InputGateParams.maxDarkFraction)
        GateReason.mostlyDark,
    ];
    return reasons.isEmpty
        ? GateDecision.accepted
        : GateDecision(GateLevel.reject, reasons);
  }

  /// Stage 1 on the union of the pixels of [tiles] (a whole map region).
  GateDecision region(List<RgbTile> tiles) {
    if (!enabled || tiles.isEmpty) return GateDecision.accepted;
    final all = Uint8List(tiles.fold(0, (n, t) => n + t.rgb.length));
    var o = 0;
    for (final t in tiles) {
      all.setRange(o, o + t.rgb.length, t.rgb);
      o += t.rgb.length;
    }
    return colour(all);
  }

  /// All the stages that can run: 1 and the exposure part of 2 always; blur
  /// and stage 3 only when [logits] are given (after the model ran).
  GateDecision check(RgbTile tile, {List<double>? logits}) {
    if (!enabled) return GateDecision.accepted;
    final c = colour(tile.rgb);
    if (c.isRejected) return c;
    final s = TileStats.of(tile);
    final score = logits == null ? null : oodScore(logits);
    final reject = score != null && score > InputGateParams.oodReject;
    final reasons = [
      if (s.brightness < InputGateParams.darkBrightness) GateReason.tooDark,
      if (s.brightness > InputGateParams.brightBrightness) GateReason.tooBright,
      if (logits != null &&
          _argmax(logits) != backgroundIndex &&
          s.sharpness < InputGateParams.blurSharpness)
        GateReason.blurred,
      if (score != null && score > InputGateParams.oodWarn)
        GateReason.unfamiliar,
    ];
    if (reject) {
      return GateDecision(GateLevel.reject, [
        GateReason.unfamiliar,
        ...reasons.where((r) => r != GateReason.unfamiliar),
      ]);
    }
    return reasons.isEmpty
        ? GateDecision.accepted
        : GateDecision(GateLevel.warn, reasons);
  }

  /// Out-of-distribution score of the logits (higher = more unusual):
  /// the score named in [InputGateParams.oodScore].
  static double oodScore(List<double> z) => switch (InputGateParams.oodScore) {
    'energy' => -_logSumExp(z),
    'neg_max_logit' => -z.reduce(math.max),
    'logit_mahalanobis' => _mahalanobis(z),
    _ => throw StateError('unknown score ${InputGateParams.oodScore}'),
  };

  static double _logSumExp(List<double> z) {
    final m = z.reduce(math.max);
    var s = 0.0;
    for (final v in z) {
      s += math.exp(v - m);
    }
    return m + math.log(s);
  }

  /// Smallest Mahalanobis distance (squared) to a class mean of the logits.
  static double _mahalanobis(List<double> z) {
    const mu = InputGateParams.logitMeans, p = InputGateParams.logitPrecision;
    var best = double.infinity;
    final d = List<double>.filled(z.length, 0);
    for (final m in mu) {
      for (var i = 0; i < z.length; i++) {
        d[i] = z[i] - m[i];
      }
      var q = 0.0;
      for (var i = 0; i < z.length; i++) {
        var row = 0.0;
        for (var j = 0; j < z.length; j++) {
          row += p[i][j] * d[j];
        }
        q += d[i] * row;
      }
      if (q < best) best = q;
    }
    return best;
  }

  static int _argmax(List<double> z) {
    var best = 0;
    for (var i = 1; i < z.length; i++) {
      if (z[i] > z[best]) best = i;
    }
    return best;
  }
}
