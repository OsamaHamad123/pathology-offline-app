import 'package:flutter/material.dart';

import '../../domain/entities/crop_region.dart';
import '../../domain/repositories/image_repository.dart';
import '../widgets/formatters.dart';

/// Lets the user frame a square region of the photo by pinching and
/// dragging. The default framing is the largest centred square. Returns a
/// [CropRegion] (normalised), or null if the user goes back.
class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.image, required this.tileSize});

  final SourceImage image;
  final int tileSize;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  final _controller = TransformationController();
  double _viewport = 0;

  /// Scale that makes the image cover the square viewport ("cover" fit).
  double get _cover => _viewport / _shortSide;
  int get _shortSide => widget.image.width < widget.image.height
      ? widget.image.width
      : widget.image.height;

  void _centre() {
    final w = widget.image.width * _cover, h = widget.image.height * _cover;
    _controller.value = Matrix4.identity()
      ..translateByDouble(-(w - _viewport) / 2, -(h - _viewport) / 2, 0, 1);
  }

  /// Maps the visible square back to image coordinates.
  CropRegion _region() {
    final m = _controller.value;
    final s = m.getMaxScaleOnAxis();
    final t = m.getTranslation();
    final side = _viewport / s / _cover; // in image pixels
    final x = -t.x / s / _cover, y = -t.y / s / _cover;
    return CropRegion(
      left: x / widget.image.width,
      top: y / widget.image.height,
      width: side / widget.image.width,
      height: side / widget.image.height,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.cropTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(l.cropHint(widget.tileSize), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final side = c.maxWidth < c.maxHeight
                          ? c.maxWidth
                          : c.maxHeight;
                      if (side != _viewport) {
                        final first = _viewport == 0;
                        _viewport = side;
                        // The viewer is not listening yet on the first layout;
                        // later (rotation) re-centre after the frame.
                        first
                            ? _centre()
                            : WidgetsBinding.instance.addPostFrameCallback(
                                (_) => _centre(),
                              );
                      }
                      // Image layout is left-to-right regardless of locale.
                      return Directionality(
                        textDirection: TextDirection.ltr,
                        child: SizedBox.square(
                          dimension: side,
                          child: Stack(
                            children: [
                              ClipRect(
                                child: InteractiveViewer(
                                  key: const Key('crop-viewer'),
                                  transformationController: _controller,
                                  constrained: false,
                                  minScale: 1,
                                  maxScale: 40,
                                  boundaryMargin: EdgeInsets.zero,
                                  child: Image.memory(
                                    widget.image.bytes,
                                    width: widget.image.width * _cover,
                                    height: widget.image.height * _cover,
                                    fit: BoxFit.fill,
                                    gaplessPlayback: true,
                                  ),
                                ),
                              ),
                              IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: cs.primary,
                                      width: 3,
                                    ),
                                  ),
                                  child: CustomPaint(
                                    painter: _GridPainter(
                                      Colors.white.withValues(alpha: 0.5),
                                    ),
                                    size: Size.infinite,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(_centre),
                      icon: const Icon(Icons.center_focus_strong_outlined),
                      label: Text(l.cropReset),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('crop-analyse'),
                      onPressed: () => Navigator.of(context).pop(_region()),
                      icon: const Icon(Icons.biotech_outlined),
                      label: Text(l.cropAnalyse),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final dx = size.width * i / 3, dy = size.height * i / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), p);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
