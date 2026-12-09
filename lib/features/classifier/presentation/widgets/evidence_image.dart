import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/class_activation_map.dart';
import '../../domain/entities/rgb_tile.dart';
import 'cam_overlay.dart';
import 'tile_image.dart';

/// How the viewer shows a tile: the pixels, the evidence map over them, or
/// both side by side with a draggable split.
enum EvidenceMode { image, evidence, compare }

/// A tile in the viewer, pixel-crisp, filling the square it is given. In
/// [EvidenceMode.compare] the left part shows the tile and the right part
/// the evidence map, split by an eosin handle that can be dragged. Never
/// mirrored in right-to-left layouts: it is an image.
class EvidenceImage extends StatefulWidget {
  const EvidenceImage({
    super.key,
    required this.tile,
    required this.cam,
    required this.classIndex,
    this.mode = EvidenceMode.image,
    this.semanticLabel,
    this.heroTag,
  });

  final RgbTile tile;
  final ClassActivationMap? cam;
  final int classIndex;
  final EvidenceMode mode;
  final String? semanticLabel;
  final Object? heroTag;

  @override
  State<EvidenceImage> createState() => _EvidenceImageState();
}

class _EvidenceImageState extends State<EvidenceImage> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    final mode = cam == null ? EvidenceMode.image : widget.mode;
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: LayoutBuilder(
          builder: (context, c) {
            final side = c.biggest.shortestSide;
            Widget tile = TileImage(tile: widget.tile, size: side, radius: 0);
            if (widget.heroTag case final tag?) {
              tile = Hero(tag: tag, child: tile);
            }
            final overlay = cam == null
                ? null
                : CustomPaint(
                    size: Size.square(side),
                    painter: CamPainter(
                      cam.normalised(widget.classIndex),
                      cam.size,
                    ),
                  );
            return ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.sm),
              ),
              child: SizedBox.square(
                dimension: side,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    tile,
                    if (overlay != null)
                      AnimatedOpacity(
                        opacity: mode == EvidenceMode.image ? 0 : 1,
                        duration: AppMotion.d(context, AppMotion.base),
                        child: mode == EvidenceMode.compare
                            ? ClipRect(clipper: _FromX(_split), child: overlay)
                            : overlay,
                      ),
                    if (mode == EvidenceMode.compare)
                      _SplitHandle(
                        split: _split,
                        side: side,
                        onChanged: (v) => setState(() => _split = v),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Clips to the part right of [split] (0..1 of the width).
class _FromX extends CustomClipper<Rect> {
  _FromX(this.split);
  final double split;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(size.width * split, 0, size.width, size.height);

  @override
  bool shouldReclip(_FromX old) => old.split != split;
}

class _SplitHandle extends StatelessWidget {
  const _SplitHandle({
    required this.split,
    required this.side,
    required this.onChanged,
  });
  final double split, side;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final x = split * side;
    return Stack(
      children: [
        Positioned(
          left: x - 1,
          top: 0,
          bottom: 0,
          child: const SizedBox(
            width: 2,
            child: ColoredBox(color: ViewerColors.chipSelected),
          ),
        ),
        Positioned(
          left: x - 24,
          top: side / 2 - 24,
          child: GestureDetector(
            key: const Key('evidence-split'),
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) =>
                onChanged(((x + d.delta.dx) / side).clamp(0.05, 0.95)),
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: ViewerColors.chipSelected,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.compare_arrows_rounded,
                    size: 18,
                    color: ViewerColors.chipSelectedText,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
