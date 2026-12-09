import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/services/tile_quality.dart';

import '../helpers.dart';

/// Reference values computed with numpy using the formulas in
/// results/quality_calibration.json ("definitions").
const _numpy = {
  'preprocess_0.png': [
    1265.0376303493817,
    225.19496411132818,
    0.054443359375,
    1.0,
  ],
  'preprocess_1.png': [1820.68553300104, 222.39773144531253, 0.087890625, 1.0],
  'preprocess_2.png': [41.62715988330261, 115.6150812988281, 1.0, 1.0],
};

RgbTile _map(RgbTile t, List<int> Function(int r, int g, int b) f) {
  final out = Uint8List(t.rgb.length);
  for (var i = 0; i < t.size * t.size; i++) {
    final v = f(t.rgb[3 * i], t.rgb[3 * i + 1], t.rgb[3 * i + 2]);
    out.setAll(3 * i, v);
  }
  return RgbTile(size: t.size, rgb: out);
}

void main() {
  for (final MapEntry(key: name, value: want) in _numpy.entries) {
    test('stats match numpy: $name', () {
      final tile = TileCodec.decodeTile(
        File('test/fixtures/$name').readAsBytesSync(),
        64,
      );
      final s = TileStats.of(tile);
      expect(s.sharpness, closeTo(want[0], 1e-6));
      expect(s.brightness, closeTo(want[1], 1e-9));
      expect(s.colouredFraction, closeTo(want[2], 1e-12));
      expect(s.heFraction, closeTo(want[3], 1e-12));
    });
  }

  test('real fixture tiles pass every check', () {
    for (final name in _numpy.keys) {
      final t = TileCodec.decodeTile(
        File('test/fixtures/$name').readAsBytesSync(),
        64,
      );
      // preprocess_2 is a background tile (smooth glass), labelled as such.
      final bg = name == 'preprocess_2.png';
      expect(TileQuality.check(t, background: bg), isEmpty, reason: name);
    }
  });

  test('channel-swapped tissue is flagged as not H&E', () {
    final t = TileCodec.decodeTile(
      File('test/fixtures/preprocess_2.png').readAsBytesSync(),
      64,
    );
    final swapped = _map(t, (r, g, b) => [g, b, r]);
    expect(TileQuality.check(swapped), contains(QualityIssue.notHe));
  });

  test('blur is not reported when the model says background', () {
    final flat = solidTile(200, 120, 180);
    expect(TileQuality.check(flat), contains(QualityIssue.blurry));
    expect(
      TileQuality.check(flat, background: true),
      isNot(contains(QualityIssue.blurry)),
    );
  });

  test('grey, flat and dark tiles are flagged', () {
    final grey = TileQuality.check(solidTile(120, 120, 120));
    expect(grey, containsAll([QualityIssue.grayscale, QualityIssue.blurry]));
    expect(
      TileQuality.check(solidTile(40, 20, 50)),
      contains(QualityIssue.tooDark),
    );
    expect(
      TileQuality.check(solidTile(250, 245, 250)),
      contains(QualityIssue.washedOut),
    );
  });
}
