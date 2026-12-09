import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../domain/entities/camera_frame.dart';
import '../../domain/repositories/live_frame_source.dart';

/// The live camera through the official `camera` plugin (CameraX on
/// Android). Frames are YUV420 on Android and BGRA8888 on iOS.
///
/// Not verified on a device yet: written against camera 0.12.2 /
/// camera_android_camerax 0.7.6+4 and tested only through fakes.
class CameraFrameSource implements LiveFrameSource {
  CameraFrameSource({
    Future<List<CameraDescription>> Function()? cameras,
    this.preset = ResolutionPreset.medium,
  }) : _cameras = cameras ?? availableCameras;

  final Future<List<CameraDescription>> Function() _cameras;

  /// Medium is enough: the model sees 64 x 64 pixels, and smaller frames
  /// convert faster.
  final ResolutionPreset preset;

  /// Rebuilds the preview when the controller changes.
  final controller = ValueNotifier<CameraController?>(null);

  int _rotation = 0;

  @override
  Future<LiveCameraError?> start(void Function(CameraFrame) onFrame) async {
    await stop();
    final List<CameraDescription> all;
    try {
      all = await _cameras();
    } on CameraException catch (e) {
      return _errorOf(e);
    } catch (_) {
      return LiveCameraError.unavailable;
    }
    if (all.isEmpty) return LiveCameraError.noCamera;
    final back = all.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => all.first,
    );
    _rotation = back.sensorOrientation;
    final c = CameraController(
      back,
      preset,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );
    try {
      await c.initialize();
      // The tile is rotated by the sensor orientation, which is right for a
      // phone held upright; locking keeps preview and tile in agreement.
      await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await c.startImageStream((image) {
        final frame = _toFrame(image);
        if (frame != null) onFrame(frame);
      });
    } on CameraException catch (e) {
      await c.dispose();
      return _errorOf(e);
    } catch (_) {
      await c.dispose();
      return LiveCameraError.unavailable;
    }
    controller.value = c;
    _onFrame = onFrame;
    return null;
  }

  void Function(CameraFrame)? _onFrame;

  CameraFrame? _toFrame(CameraImage image) {
    final format = switch (image.format.group) {
      ImageFormatGroup.yuv420 => FramePixelFormat.yuv420,
      ImageFormatGroup.bgra8888 => FramePixelFormat.bgra8888,
      _ => null,
    };
    if (format == null) return null;
    return CameraFrame(
      width: image.width,
      height: image.height,
      format: format,
      rotationDegrees: _rotation,
      planes: [
        for (final p in image.planes)
          FramePlane(
            bytes: p.bytes,
            rowStride: p.bytesPerRow,
            pixelStride:
                p.bytesPerPixel ??
                (format == FramePixelFormat.bgra8888 ? 4 : 1),
          ),
      ],
    );
  }

  @override
  Future<void> freeze() async {
    final c = controller.value;
    if (c == null || !c.value.isInitialized) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
      await c.pausePreview();
    } on CameraException {
      // Best effort: a frozen preview is cosmetic.
    }
  }

  @override
  Future<void> unfreeze() async {
    final c = controller.value;
    final onFrame = _onFrame;
    if (c == null || onFrame == null || !c.value.isInitialized) return;
    try {
      if (c.value.isPreviewPaused) await c.resumePreview();
      if (!c.value.isStreamingImages) {
        await c.startImageStream((image) {
          final frame = _toFrame(image);
          if (frame != null) onFrame(frame);
        });
      }
    } on CameraException {
      // The cubit restarts the camera if frames never come back.
    }
  }

  @override
  Future<bool> setTorch(bool on) async {
    final c = controller.value;
    if (c == null || !c.value.isInitialized) return false;
    try {
      await c.setFlashMode(on ? FlashMode.torch : FlashMode.off);
      return true;
    } on CameraException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    final c = controller.value;
    controller.value = null;
    _onFrame = null;
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } on CameraException {
      // Disposing below releases the stream anyway.
    }
    await c.dispose();
  }

  static LiveCameraError _errorOf(CameraException e) => switch (e.code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' ||
    'cameraPermission' => LiveCameraError.permissionDenied,
    _ => LiveCameraError.unavailable,
  };

  /// The live preview, or nothing while the camera is closed.
  Widget buildPreview(BuildContext context) =>
      ValueListenableBuilder<CameraController?>(
        valueListenable: controller,
        builder: (context, c, _) => c == null || !c.value.isInitialized
            ? const SizedBox.expand()
            : CameraPreview(c),
      );

  /// Size of the preview in portrait (width < height), once open.
  Size? get previewSize {
    final s = controller.value?.value.previewSize;
    if (s == null) return null;
    return Size(
      s.shortestSide,
      s.longestSide,
    ); // previewSize is reported landscape
  }
}
