import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pathology_offline/features/classifier/data/image/frame_converter.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/entities/camera_frame.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';

/// A planar (I420) frame with padded rows, built from plain Y/U/V arrays.
CameraFrame i420(
  List<List<int>> y,
  List<List<int>> u,
  List<List<int>> v, {
  int pad = 3,
  int rotation = 0,
}) {
  final h = y.length, w = y.first.length;
  final cw = u.first.length;
  Uint8List plane(List<List<int>> rows, int width, int stride) {
    final b = Uint8List(stride * rows.length)
      ..fillRange(0, stride * rows.length, 7);
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < width; c++) {
        b[r * stride + c] = rows[r][c];
      }
    }
    return b;
  }

  return CameraFrame(
    width: w,
    height: h,
    format: FramePixelFormat.yuv420,
    rotationDegrees: rotation,
    planes: [
      FramePlane(
        bytes: plane(y, w, w + pad),
        rowStride: w + pad,
        pixelStride: 1,
      ),
      FramePlane(
        bytes: plane(u, cw, cw + pad),
        rowStride: cw + pad,
        pixelStride: 1,
      ),
      FramePlane(
        bytes: plane(v, cw, cw + pad),
        rowStride: cw + pad,
        pixelStride: 1,
      ),
    ],
  );
}

/// The same pixels as an NV21 frame: V and U interleaved in one buffer, so
/// the U and V planes are offset views with pixel stride 2 (what many
/// Android cameras deliver as YUV_420_888).
CameraFrame nv21(List<List<int>> y, List<List<int>> u, List<List<int>> v) {
  final h = y.length, w = y.first.length;
  final ch = u.length, cw = u.first.length;
  final yb = Uint8List.fromList([for (final r in y) ...r]);
  final rowStride = cw * 2;
  final vu = Uint8List(rowStride * ch);
  for (var r = 0; r < ch; r++) {
    for (var c = 0; c < cw; c++) {
      vu[r * rowStride + 2 * c] = v[r][c];
      vu[r * rowStride + 2 * c + 1] = u[r][c];
    }
  }
  return CameraFrame(
    width: w,
    height: h,
    format: FramePixelFormat.yuv420,
    planes: [
      FramePlane(bytes: yb, rowStride: w, pixelStride: 1),
      FramePlane(
        bytes: Uint8List.sublistView(vu, 1),
        rowStride: rowStride,
        pixelStride: 2,
      ),
      FramePlane(bytes: vu, rowStride: rowStride, pixelStride: 2),
    ],
  );
}

List<List<int>> triples(Uint8List rgb) => [
  for (var i = 0; i < rgb.length; i += 3) [rgb[i], rgb[i + 1], rgb[i + 2]],
];

/// Float BT.601 full-range reference, independent of the fixed-point code.
List<int> reference(int y, int u, int v) {
  int c(double x) => (x + 0.5).floor().clamp(0, 255);
  final du = u - 128, dv = v - 128;
  return [
    c(y + 1.402 * dv),
    c(y - 0.344136 * du - 0.714136 * dv),
    c(y + 1.772 * du),
  ];
}

void main() {
  // 4 x 2 pixels, two 2x2 chroma blocks. Expected values worked out with the
  // BT.601 full-range formula (float, rounded, clamped):
  //   left block  U=85, V=255 -> reds;  right block U=43, V=21 -> greens.
  const y = [
    [76, 76, 149, 149],
    [128, 200, 30, 100],
  ];
  const u = [
    [85, 43],
  ];
  const v = [
    [255, 21],
  ];
  const expected = [
    [254, 0, 0], [254, 0, 0], [0, 255, 0], [0, 255, 0], //
    [255, 52, 52], [255, 124, 124], [0, 136, 0], [0, 206, 0],
  ];

  group('YUV420 -> RGB', () {
    test('known planar fixture with padded rows gives the expected RGB', () {
      final rgb = FrameConverter.yuv420ToRgb(i420(y, u, v), 0, 0, 4, 2);
      expect(triples(rgb), expected);
    });

    test('NV21 (interleaved chroma, pixel stride 2) gives the same RGB', () {
      final rgb = FrameConverter.yuv420ToRgb(nv21(y, u, v), 0, 0, 4, 2);
      expect(triples(rgb), expected);
    });

    test('neutral chroma is grey: R = G = B = Y', () {
      final f = i420(
        [
          [0, 17, 128, 255],
          [1, 2, 3, 4],
        ],
        [
          [128, 128],
        ],
        [
          [128, 128],
        ],
      );
      expect(triples(FrameConverter.yuv420ToRgb(f, 0, 0, 4, 2)), [
        [0, 0, 0], [17, 17, 17], [128, 128, 128], [255, 255, 255], //
        [1, 1, 1], [2, 2, 2], [3, 3, 3], [4, 4, 4],
      ]);
    });

    test('a sub-region starting on an odd column uses the right chroma', () {
      final rgb = FrameConverter.yuv420ToRgb(i420(y, u, v), 1, 0, 2, 2);
      expect(triples(rgb), [
        expected[1], expected[2], //
        expected[5], expected[6],
      ]);
    });

    test('matches a float reference within 1 on random frames', () {
      final rnd = Random(7);
      const w = 10, h = 6;
      List<List<int>> plane(int pw, int ph) => [
        for (var r = 0; r < ph; r++)
          [for (var c = 0; c < pw; c++) rnd.nextInt(256)],
      ];
      final yy = plane(w, h),
          uu = plane(w ~/ 2, h ~/ 2),
          vv = plane(w ~/ 2, h ~/ 2);
      final rgb = triples(
        FrameConverter.yuv420ToRgb(i420(yy, uu, vv), 0, 0, w, h),
      );
      for (var r = 0; r < h; r++) {
        for (var c = 0; c < w; c++) {
          final ref = reference(
            yy[r][c],
            uu[r ~/ 2][c ~/ 2],
            vv[r ~/ 2][c ~/ 2],
          );
          final got = rgb[r * w + c];
          for (var k = 0; k < 3; k++) {
            expect(
              (got[k] - ref[k]).abs(),
              lessThanOrEqualTo(1),
              reason: '($r,$c)',
            );
          }
        }
      }
    });

    test('rejects a frame with missing planes', () {
      final f = CameraFrame(
        width: 2,
        height: 2,
        format: FramePixelFormat.yuv420,
        planes: [FramePlane(bytes: Uint8List(4), rowStride: 2, pixelStride: 1)],
      );
      expect(
        () => FrameConverter.yuv420ToRgb(f, 0, 0, 2, 2),
        throwsArgumentError,
      );
    });
  });

  test('BGRA8888 -> RGB drops alpha and swaps channels', () {
    final f = CameraFrame(
      width: 2,
      height: 1,
      format: FramePixelFormat.bgra8888,
      planes: [
        FramePlane(
          // B G R A, then 4 bytes of row padding.
          bytes: Uint8List.fromList([
            1,
            2,
            3,
            255,
            10,
            20,
            30,
            255,
            0,
            0,
            0,
            0,
          ]),
          rowStride: 12,
          pixelStride: 4,
        ),
      ],
    );
    expect(FrameConverter.squareToRgb(f, (left: 0, top: 0, side: 1)), [
      3,
      2,
      1,
    ]);
    expect(FrameConverter.bgraToRgb(f, 0, 0, 2, 1), [3, 2, 1, 30, 20, 10]);
  });

  group('centre square', () {
    test('is centred and covers the given share of the short side', () {
      expect(FrameConverter.centreSquare(720, 480, 1), (
        left: 120,
        top: 0,
        side: 480,
      ));
      expect(FrameConverter.centreSquare(720, 480, 0.5), (
        left: 240,
        top: 120,
        side: 240,
      ));
      expect(FrameConverter.centreSquare(480, 720, 0.5), (
        left: 120,
        top: 240,
        side: 240,
      ));
    });

    test('rejects bad input', () {
      expect(() => FrameConverter.centreSquare(0, 10, 1), throwsArgumentError);
      expect(() => FrameConverter.centreSquare(10, 10, 0), throwsArgumentError);
      expect(
        () => FrameConverter.centreSquare(10, 10, 1.5),
        throwsArgumentError,
      );
    });

    test('a square outside the frame is refused', () {
      expect(
        () => FrameConverter.squareToRgb(i420(y, u, v), (
          left: 3,
          top: 0,
          side: 2,
        )),
        throwsRangeError,
      );
    });
  });

  group('rotate', () {
    // 2 x 2: A B / C D, one grey level per pixel.
    final t = RgbTile(
      size: 2,
      rgb: Uint8List.fromList([1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]),
    );
    List<int> px(RgbTile r) => [for (var i = 0; i < 4; i++) r.rgb[3 * i]];

    test('clockwise by 90, 180 and 270 degrees', () {
      expect(px(FrameConverter.rotate(t, 90)), [3, 1, 4, 2]);
      expect(px(FrameConverter.rotate(t, 180)), [4, 3, 2, 1]);
      expect(px(FrameConverter.rotate(t, 270)), [2, 4, 1, 3]);
    });

    test('0 and 360 are the identity; other angles are refused', () {
      expect(FrameConverter.rotate(t, 0), t);
      expect(FrameConverter.rotate(t, 360), t);
      expect(() => FrameConverter.rotate(t, 45), throwsArgumentError);
    });
  });

  group('tileFromFrame', () {
    /// A 160 x 120 YUV frame with a horizontal luma ramp and coloured
    /// chroma, so cropping and resizing both matter.
    CameraFrame ramp({int rotation = 0}) {
      const w = 160, h = 120;
      return i420(
        [
          for (var r = 0; r < h; r++)
            [for (var c = 0; c < w; c++) (c * 255 ~/ (w - 1))],
        ],
        [
          for (var r = 0; r < h ~/ 2; r++)
            [for (var c = 0; c < w ~/ 2; c++) 100 + (r % 40)],
        ],
        [
          for (var r = 0; r < h ~/ 2; r++)
            [for (var c = 0; c < w ~/ 2; c++) 170 - (c % 30)],
        ],
        rotation: rotation,
      );
    }

    test('resizes exactly like a framed photo (TileCodec.extract)', () {
      final frame = ramp();
      final sq = FrameConverter.centreSquare(frame.width, frame.height, 0.6);
      final rgb = FrameConverter.squareToRgb(frame, sq);
      // The same square as a lossless photo, through the photo path.
      final photo = img.encodePng(
        img.Image.fromBytes(
          width: sq.side,
          height: sq.side,
          bytes: rgb.buffer,
          numChannels: 3,
          order: img.ChannelOrder.rgb,
        ),
      );
      final viaPhoto = TileCodec.extract(
        photo,
        const CropRegion(left: 0, top: 0, width: 1, height: 1),
        64,
      );
      final live = FrameConverter.tileFromFrame(frame, 64, fraction: 0.6);
      expect(live.size, 64);
      expect(live.rgb, viaPhoto.rgb);
    });

    test('turns the tile upright by the frame rotation', () {
      final straight = FrameConverter.tileFromFrame(ramp(), 64, fraction: 0.6);
      final turned = FrameConverter.tileFromFrame(
        ramp(rotation: 90),
        64,
        fraction: 0.6,
      );
      expect(turned.rgb, FrameConverter.rotate(straight, 90).rgb);
    });
  });

  test('TileCodec.fromRgb checks the buffer length', () {
    expect(
      () => TileCodec.fromRgb(Uint8List(5), 2, 1, 64),
      throwsArgumentError,
    );
  });
}
