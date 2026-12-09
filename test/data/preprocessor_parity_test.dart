import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/data/preprocessing/scale_shift_preprocessor.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/services/preprocessor.dart';

import '../helpers.dart';

/// Python (tools/export_model.py) wrote, for real PathMNIST test tiles, the
/// PNG and the exact float32 tensor PyTorch's `to_input` produces. The app's
/// decode + preprocess path must reproduce that tensor.
void main() {
  const pre = ScaleShiftPreprocessor(scale: 1 / 255, offset: -0.5);
  final fixtures = Directory('test/fixtures')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.png'))
      .toList();

  test('fixtures exist', () => expect(fixtures, isNotEmpty));

  for (final png in fixtures) {
    test('matches PyTorch to_input: ${png.uri.pathSegments.last}', () {
      final tile = TileCodec.decodeTile(png.readAsBytesSync(), 64);
      final got = pre(tile);
      final want = File(png.path.replaceAll('.png', '.bin'))
          .readAsBytesSync()
          .buffer
          .asFloat32List();
      expect(got.length, want.length);
      var maxDiff = 0.0;
      for (var i = 0; i < got.length; i++) {
        final d = (got[i] - want[i]).abs();
        if (d > maxDiff) maxDiff = d;
      }
      // float32 spacing near 0.5 is 6e-8; allow a few ulps for the
      // multiply-vs-divide difference between Dart and NumPy.
      expect(maxDiff, lessThanOrEqualTo(1e-6));
    });
  }

  test('layout is NCHW (all red plane, then green, then blue)', () {
    final x = pre(solidTile(255, 0, 51, size: 2));
    expect(
      x,
      Float32List.fromList([
        0.5,
        0.5,
        0.5,
        0.5,
        -0.5,
        -0.5,
        -0.5,
        -0.5,
        -0.3,
        -0.3,
        -0.3,
        -0.3,
      ]).map((v) => closeTo(v, 1e-6)).toList(),
    );
  });

  test(
    'TileTransforms run before the tensor is built (stain-normaliser hook)',
    () {
      final p = ScaleShiftPreprocessor(
        scale: 1 / 255,
        offset: -0.5,
        transforms: [_ToWhite()],
      );
      expect(
        p(solidTile(0, 0, 0, size: 2)).every((v) => (v - 0.5).abs() < 1e-6),
        isTrue,
      );
    },
  );

  test('area resize of a uniform image keeps the colour', () {
    final big = img.Image(width: 300, height: 200)
      ..clear(img.ColorRgb8(10, 200, 30));
    final tile = TileCodec.decodeTile(img.encodePng(big), 64);
    expect(tile.size, 64);
    expect(tile.rgb.sublist(0, 3), [10, 200, 30]);
  });
}

class _ToWhite implements TileTransform {
  @override
  String get id => 'white';
  @override
  RgbTile call(RgbTile t) => RgbTile(
    size: t.size,
    rgb: Uint8List(t.rgb.length)..fillRange(0, t.rgb.length, 255),
  );
}
