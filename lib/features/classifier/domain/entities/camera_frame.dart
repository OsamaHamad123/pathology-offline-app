import 'dart:typed_data';

/// Pixel layouts a live camera frame can arrive in.
enum FramePixelFormat {
  /// Android YUV_420_888: a full-size Y plane and two half-size chroma
  /// planes (U, V), each with its own row and pixel stride.
  yuv420,

  /// iOS BGRA8888: one plane, 4 bytes per pixel.
  bgra8888,
}

/// One plane of a camera frame, exactly as the camera delivered it
/// (rows may be padded: [rowStride] can be larger than the visible width).
class FramePlane {
  const FramePlane({
    required this.bytes,
    required this.rowStride,
    required this.pixelStride,
  });

  final Uint8List bytes;

  /// Bytes from the start of one row to the start of the next.
  final int rowStride;

  /// Bytes from one pixel to the next in a row (2 when U and V interleave).
  final int pixelStride;
}

/// A raw frame from the live camera stream, independent of any plugin, so
/// the conversion to RGB is plain Dart that can be tested on the desktop.
class CameraFrame {
  const CameraFrame({
    required this.width,
    required this.height,
    required this.format,
    required this.planes,
    this.rotationDegrees = 0,
  });

  /// Size of the frame in sensor orientation.
  final int width, height;
  final FramePixelFormat format;
  final List<FramePlane> planes;

  /// Clockwise rotation that makes the frame upright on screen
  /// (the sensor orientation for a back camera held in portrait).
  final int rotationDegrees;
}
