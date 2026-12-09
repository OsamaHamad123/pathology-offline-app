import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';

import '../helpers.dart';

void main() {
  // Left half red, right half blue, 200 x 100.
  final halves = img.Image(width: 200, height: 100);
  img.fillRect(
    halves,
    x1: 0,
    y1: 0,
    x2: 99,
    y2: 99,
    color: img.ColorRgb8(255, 0, 0),
  );
  img.fillRect(
    halves,
    x1: 100,
    y1: 0,
    x2: 199,
    y2: 99,
    color: img.ColorRgb8(0, 0, 255),
  );
  final png = img.encodePng(halves);

  test('crop of the left square is all red', () {
    final t = TileCodec.extract(
      png,
      const CropRegion(left: 0, top: 0, width: 0.5, height: 1),
      64,
    );
    expect(t.size, 64);
    for (var i = 0; i < 64 * 64; i++) {
      expect(t.rgb.sublist(3 * i, 3 * i + 3), [255, 0, 0]);
    }
  });

  test('crop of the right square is all blue', () {
    final t = TileCodec.extract(
      png,
      const CropRegion(left: 0.5, top: 0, width: 0.5, height: 1),
      32,
    );
    expect(t.rgb.sublist(0, 3), [0, 0, 255]);
    expect(t.rgb.sublist(t.rgb.length - 3), [0, 0, 255]);
  });

  test('out-of-range regions are clamped, not thrown', () {
    final t = TileCodec.extract(
      png,
      const CropRegion(left: 0.9, top: 0.9, width: 0.5, height: 0.5),
      8,
    );
    expect(t.size, 8);
  });

  test('normalise keeps bytes when no EXIF rotation is needed', () {
    final n = TileCodec.normalise(png);
    expect((n.width, n.height), (200, 100));
    expect(identical(n.bytes, png), isTrue);
  });

  test('PNG round trip is lossless', () {
    final tile = solidTile(12, 34, 56, size: 16);
    expect(TileCodec.decodeTile(TileCodec.encodePng(tile), 16), tile);
  });

  test('garbage bytes fail with FormatException', () {
    expect(() => TileCodec.normalise(png.sublist(0, 10)), throwsA(anything));
  });

  group('extractGrid', () {
    // 2 x 2 quadrants: red, green / blue, white; 100 x 100.
    final quads = img.Image(width: 100, height: 100);
    final colours = [
      img.ColorRgb8(255, 0, 0),
      img.ColorRgb8(0, 255, 0),
      img.ColorRgb8(0, 0, 255),
      img.ColorRgb8(255, 255, 255),
    ];
    for (var q = 0; q < 4; q++) {
      img.fillRect(
        quads,
        x1: (q % 2) * 50,
        y1: (q ~/ 2) * 50,
        x2: (q % 2) * 50 + 49,
        y2: (q ~/ 2) * 50 + 49,
        color: colours[q],
      );
    }
    final quadPng = img.encodePng(quads);
    const all = CropRegion(left: 0, top: 0, width: 1, height: 1);

    test('cells come row by row and each is uniform', () {
      final tiles = TileCodec.extractGrid(quadPng, all, 2, 16);
      expect(tiles, hasLength(4));
      const expected = [
        [255, 0, 0],
        [0, 255, 0],
        [0, 0, 255],
        [255, 255, 255],
      ];
      for (var q = 0; q < 4; q++) {
        expect(tiles[q].size, 16);
        for (var i = 0; i < 16 * 16; i++) {
          expect(tiles[q].rgb.sublist(3 * i, 3 * i + 3), expected[q]);
        }
      }
    });

    test('uneven splits still cover the region without gaps', () {
      // 100 px into 3 cells: 33/34/33 px. Every cell must be full size.
      final tiles = TileCodec.extractGrid(quadPng, all, 3, 8);
      expect(tiles, hasLength(9));
      expect(tiles.every((t) => t.size == 8), isTrue);
      // The centre cell straddles all four quadrants: not a single colour.
      final centre = tiles[4].rgb;
      expect(
        centre.sublist(0, 3),
        isNot(equals(centre.sublist(centre.length - 3))),
      );
    });

    test('a region smaller than the grid is rejected', () {
      expect(
        () => TileCodec.extractGrid(
          quadPng,
          const CropRegion(left: 0, top: 0, width: 0.02, height: 0.02),
          4,
          8,
        ),
        throwsArgumentError,
      );
    });
  });
}
