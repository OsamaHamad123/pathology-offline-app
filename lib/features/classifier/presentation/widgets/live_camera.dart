import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../domain/repositories/live_frame_source.dart';

/// What the live page needs from a camera: frames, a preview widget and the
/// preview's size. Built in di.dart; tests pass a fake.
class LiveCamera {
  const LiveCamera({
    required this.source,
    required this.preview,
    required this.previewSize,
    this.clockMicros,
  });

  final LiveFrameSource source;

  /// Fills the box it is given with the preview at its own aspect ratio.
  final WidgetBuilder preview;

  /// Portrait size of the preview (width < height), null until it is open.
  final Size? Function() previewSize;

  /// Clock for the frame-rate and latency readouts; a stopwatch when null.
  /// Tests pass a fake so screenshots do not depend on the machine.
  final int Function()? clockMicros;
}

/// Where the classified square of the frame appears on screen when the
/// preview of size [preview] covers [box] (BoxFit.cover, centred) and the
/// square spans [fraction] of the frame's shorter side.
Rect reticleRect(Size box, Size preview, double fraction) {
  final scale = math.max(
    box.width / preview.width,
    box.height / preview.height,
  );
  final side = preview.shortestSide * fraction * scale;
  return Rect.fromCenter(
    center: box.center(Offset.zero),
    width: side,
    height: side,
  );
}
