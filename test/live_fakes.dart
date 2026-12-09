import 'dart:async';
import 'dart:typed_data';

import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/camera_frame.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/live_frame_source.dart';
import 'package:pathology_offline/features/classifier/domain/services/frame_tile_extractor.dart';

import 'helpers.dart';

/// Fakes for live mode: a camera driven by the test, and a tile extractor
/// with a controllable clock.
final frame = CameraFrame(
  width: 4,
  height: 4,
  format: FramePixelFormat.yuv420,
  planes: [
    for (var i = 0; i < 3; i++)
      FramePlane(bytes: Uint8List(16), rowStride: 4, pixelStride: 1),
  ],
);

/// Frames are pushed by the test, never by a timer.
class FakeSource implements LiveFrameSource {
  LiveCameraError? error;
  bool torch = true;
  void Function(CameraFrame)? onFrame;
  int starts = 0, stops = 0, freezes = 0, unfreezes = 0;
  final torchCalls = <bool>[];

  void push() => onFrame?.call(frame);

  @override
  Future<LiveCameraError?> start(void Function(CameraFrame) callback) async {
    starts++;
    if (error != null) return error;
    onFrame = callback;
    return null;
  }

  @override
  Future<void> freeze() async => freezes++;
  @override
  Future<void> unfreeze() async => unfreezes++;
  @override
  Future<bool> setTorch(bool on) async {
    torchCalls.add(on);
    return torch;
  }

  @override
  Future<void> stop() async {
    stops++;
    onFrame = null;
  }
}

/// Returns [tile] (or a failure); when [manual], each call waits for the
/// test to complete it. Advances the fake clock by [cost].
class FakeExtract implements FrameTileExtractor {
  FakeExtract(this.clock);
  final FakeClock clock;
  RgbTile tile = solidTile(200, 120, 180);
  bool fail = false;
  bool manual = false;
  int cost = 20000;
  final pending = <Completer<void>>[];
  int calls = 0;

  @override
  Future<Result<RgbTile>> call(CameraFrame frame, int size) async {
    calls++;
    if (manual) {
      final c = Completer<void>();
      pending.add(c);
      await c.future;
    }
    clock.now += cost;
    if (fail) return const Err(Failure(FailureKind.imageDecode));
    return Ok(tile);
  }
}

class FakeClock {
  int now = 0;
}
