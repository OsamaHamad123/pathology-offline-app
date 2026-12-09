import '../entities/camera_frame.dart';

/// Why the live camera could not start.
enum LiveCameraError {
  /// The user refused camera access (or it is restricted).
  permissionDenied,

  /// The device has no usable back camera.
  noCamera,

  /// Anything else: the camera is busy, failed to open, or the stream broke.
  unavailable,
}

/// A stream of raw camera frames. Implementations wrap a camera plugin; the
/// rest of the app only sees [CameraFrame]s, so it can be tested with fakes.
abstract interface class LiveFrameSource {
  /// Opens the camera and delivers frames to [onFrame] until [stop] or
  /// [freeze]. Returns null on success, otherwise why it failed.
  Future<LiveCameraError?> start(void Function(CameraFrame frame) onFrame);

  /// Stops delivering frames and holds the current preview image.
  Future<void> freeze();

  /// Undoes [freeze]: live preview and frames again.
  Future<void> unfreeze();

  /// Turns the torch on or off. Returns false when the camera has none.
  Future<bool> setTorch(bool on);

  /// Releases the camera. [start] may be called again afterwards.
  Future<void> stop();
}
