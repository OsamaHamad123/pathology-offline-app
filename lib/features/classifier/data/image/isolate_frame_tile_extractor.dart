import 'dart:isolate';

import '../../../../core/result.dart';
import '../../domain/entities/camera_frame.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/frame_tile_extractor.dart';
import 'frame_converter.dart';

/// Runs [FrameConverter.tileFromFrame] off the UI isolate, so converting a
/// frame never drops preview frames.
class IsolateFrameTileExtractor implements FrameTileExtractor {
  const IsolateFrameTileExtractor({this.fraction = liveSquareFraction});

  final double fraction;

  @override
  Future<Result<RgbTile>> call(CameraFrame frame, int size) async {
    try {
      final f = fraction;
      return Ok(
        await Isolate.run(
          () => FrameConverter.tileFromFrame(frame, size, fraction: f),
        ),
      );
    } catch (e) {
      return Err(Failure(FailureKind.imageDecode, e));
    }
  }
}
