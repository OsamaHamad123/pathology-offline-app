import 'package:flutter/material.dart';

import '../../domain/entities/crop_region.dart';
import '../../domain/repositories/image_repository.dart';
import '../../../../app/design/design.dart';
import '../../../../app/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/formatters.dart';

/// What the user chose: a square region, analysed as one tile ([grid] 1) or
/// split into a grid x grid tissue map.
class CropChoice {
  const CropChoice(this.region, this.grid);
  final CropRegion region;
  final int grid;
  bool get isMap => grid > 1;
}

/// Lets the user frame a square region of the photo by pinching and
/// dragging. The default framing is the largest centred square. Returns a
/// [CropChoice], or null if the user goes back.
class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.image, required this.tileSize});

  final SourceImage image;
  final int tileSize;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  static const mapGrids = [4, 6, 8];
  final _controller = TransformationController();
  double _viewport = 0;
  int _grid = 1;
  int _lastMapGrid = 6;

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
    return Theme(
      data: AppTheme.viewer(),
      child: Builder(builder: (context) => _scaffold(context, l)),
    );
  }

  Widget _scaffold(BuildContext context, AppLocalizations l) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    return ViewerScaffold(
      fixedSheet: true,
      sheetLabel: l.cropTitle,
      chips: [
        ViewerChip(
          key: const Key('crop-mode-single'),
          variant: ViewerChipVariant.toggle,
          label: l.cropModeSingle,
          icon: Icons.center_focus_strong_outlined,
          selected: _grid == 1,
          onPressed: () => setState(() => _grid = 1),
        ),
        ViewerChip(
          key: const Key('crop-mode'),
          variant: ViewerChipVariant.toggle,
          label: l.cropModeMap,
          icon: Icons.grid_on_rounded,
          selected: _grid > 1,
          onPressed: () => setState(() => _grid = _lastMapGrid),
        ),
        if (_grid > 1)
          for (final g in mapGrids)
            ViewerChip(
              key: Key('grid-$g'),
              variant: ViewerChipVariant.toggle,
              label: ltr('$g×$g'),
              selected: _grid == g,
              onPressed: () => setState(() => _grid = _lastMapGrid = g),
            ),
      ],
      image: LayoutBuilder(
        builder: (context, c) {
          final side = c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight;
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
                        border: Border.all(color: t.signal, width: 2),
                      ),
                      child: CustomPaint(
                        painter: _GridPainter(
                          Colors.white.withValues(alpha: 0.6),
                          _grid == 1 ? 3 : _grid,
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
      sheet: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.viewerGutter,
          AppSpace.x2,
          AppSpace.viewerGutter,
          AppSpace.x4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l.cropTitle, style: tt.titleLarge),
            ),
            const SizedBox(height: AppSpace.x1),
            Text(
              _grid == 1
                  ? l.cropHint(widget.tileSize)
                  : l.cropMapHint(_grid, widget.tileSize),
              style: tt.bodyMedium?.copyWith(
                color: AppTokens.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: AppSpace.x4),
            PrimaryButton(
              buttonKey: const Key('crop-analyse'),
              onPressed: () =>
                  Navigator.of(context).pop(CropChoice(_region(), _grid)),
              icon: _grid == 1 ? Icons.biotech_outlined : Icons.grid_on_rounded,
              label: _grid == 1 ? l.cropAnalyse : l.cropMap,
            ),
            const SizedBox(height: AppSpace.x1),
            TertiaryButton(
              buttonKey: const Key('crop-reset'),
              onPressed: () => setState(_centre),
              icon: Icons.center_focus_strong_outlined,
              label: l.cropReset,
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color, this.divisions);
  final Color color;
  final int divisions;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 1; i < divisions; i++) {
      final dx = size.width * i / divisions;
      final dy = size.height * i / divisions;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), p);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.color != color || old.divisions != divisions;
}
