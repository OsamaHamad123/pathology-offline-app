import '../../../../core/result.dart';
import '../entities/camera_frame.dart';
import '../entities/rgb_tile.dart';

/// Turns the centre square of a camera frame into a model-sized RGB tile,
/// with the same resize as a framed photo.
abstract interface class FrameTileExtractor {
  Future<Result<RgbTile>> call(CameraFrame frame, int size);
}

/// Share of the frame's shorter side the live square covers. A design
/// choice (it leaves room to aim), not a measured value; the reticle on
/// screen is drawn from the same constant.
const liveSquareFraction = 0.6;
