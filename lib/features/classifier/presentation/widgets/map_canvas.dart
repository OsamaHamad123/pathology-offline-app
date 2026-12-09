import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

import 'class_colors.dart';

/// One painted map cell: a class index, uncertain, or not tissue.
class MapCell {
  const MapCell(
    this.classIndex, {
    this.uncertain = false,
    this.notTissue = false,
  });

  /// A cell the input gate refused: drawn as "not tissue", never as a class.
  const MapCell.notTissue()
    : classIndex = -1,
      uncertain = false,
      notTissue = true;
  final int classIndex;
  final bool uncertain;
  final bool notTissue;
}

/// Colour of a "not tissue" cell (map, legend and area bar).
/// Slate, the design system's "rejected" colour (AppTokens.light.rejected):
/// the same on both themes because the map always sits on the dark canvas.
const notTissueColor = Color(0xFF4A5568);

/// Standard short codes of the NCT-CRC-HE classes (used on the map so the
/// classes can be told apart without colour).
const classCodes = {
  'adipose': 'ADI',
  'background': 'BACK',
  'debris': 'DEB',
  'lymphocytes': 'LYM',
  'mucus': 'MUC',
  'smooth muscle': 'MUS',
  'normal mucosa': 'NORM',
  'stroma': 'STR',
  'tumour epithelium': 'TUM',
};

/// A square image with a grid of class colours painted over it.
///
/// [cells] is row-major, length grid², null = not computed yet. With
/// [compare] (the true labels), the left part up to [split] shows [cells] and
/// the right part shows [compare]. Pinch to zoom; tap a cell for details.
/// Always laid out left to right: it is an image, not text.
class MapCanvas extends StatefulWidget {
  const MapCanvas({
    super.key,
    required this.background,
    required this.grid,
    required this.classes,
    required this.cells,
    this.compare,
    this.split = 0.5,
    this.highlight,
    this.showCodes = false,
    this.opacity = 0.55,
    this.active,
    this.onTap,
    this.cellLabel,
    this.zoomable = true,
  });

  /// Pinch to zoom (off for thumbnails inside scrolling lists).
  final bool zoomable;

  final Widget background;
  final int grid;
  final List<String> classes;
  final List<MapCell?> cells;
  final List<MapCell>? compare;
  final double split;
  final int? highlight;
  final bool showCodes;
  final double opacity;

  /// Index of the cell being computed (drawn with a frame).
  final int? active;
  final void Function(int index)? onTap;

  /// Screen-reader text for a cell.
  final String Function(int index)? cellLabel;

  @override
  State<MapCanvas> createState() => _MapCanvasState();
}

class _MapCanvasState extends State<MapCanvas>
    with SingleTickerProviderStateMixin {
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..value = 1;
  int _filled = 0;

  int get _count => widget.cells.where((c) => c != null).length;

  @override
  void initState() {
    super.initState();
    _filled = _count;
  }

  @override
  void didUpdateWidget(MapCanvas old) {
    super.didUpdateWidget(old);
    final n = _count;
    if (n > _filled) _arrive.forward(from: 0);
    _filled = n;
  }

  @override
  void dispose() {
    _arrive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final w = widget;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, c) {
          final side = c.maxWidth;
          final cell = side / w.grid;
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InteractiveViewer(
              key: const Key('map-zoom'),
              maxScale: 5,
              scaleEnabled: w.zoomable,
              panEnabled: w.zoomable,
              child: GestureDetector(
                key: const Key('map-canvas'),
                onTapUp: w.onTap == null
                    ? null
                    : (d) {
                        final col = (d.localPosition.dx / cell).floor().clamp(
                          0,
                          w.grid - 1,
                        );
                        final row = (d.localPosition.dy / cell).floor().clamp(
                          0,
                          w.grid - 1,
                        );
                        w.onTap!(row * w.grid + col);
                      },
                child: SizedBox.square(
                  dimension: side,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ExcludeSemantics(child: w.background),
                      ),
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _arrive,
                          builder: (_, _) => CustomPaint(
                            painter: MapPainter(
                              grid: w.grid,
                              classes: w.classes,
                              cells: w.cells,
                              compare: w.compare,
                              split: w.split,
                              highlight: w.highlight,
                              showCodes: w.showCodes,
                              opacity: w.opacity,
                              active: w.active,
                              activeColor: cs.primary,
                              newest: _filled - 1,
                              arrive: _arrive.value,
                            ),
                          ),
                        ),
                      ),
                      if (w.cellLabel != null)
                        Positioned.fill(child: _SemanticsGrid(widget: w)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Invisible grid of labelled, tappable nodes for screen readers.
class _SemanticsGrid extends StatelessWidget {
  const _SemanticsGrid({required this.widget});
  final MapCanvas widget;

  @override
  Widget build(BuildContext context) {
    final g = widget.grid;
    return Column(
      children: [
        for (var r = 0; r < g; r++)
          Expanded(
            child: Row(
              children: [
                for (var c = 0; c < g; c++)
                  Expanded(
                    child: Semantics(
                      container: true,
                      button: widget.onTap != null,
                      label: widget.cellLabel!(r * g + c),
                      onTap: widget.onTap == null
                          ? null
                          : () => widget.onTap!(r * g + c),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class MapPainter extends CustomPainter {
  MapPainter({
    required this.grid,
    required this.classes,
    required this.cells,
    required this.opacity,
    required this.activeColor,
    this.compare,
    this.split = 0.5,
    this.highlight,
    this.showCodes = false,
    this.active,
    this.newest = -1,
    this.arrive = 1,
  });

  final int grid;
  final List<String> classes;
  final List<MapCell?> cells;
  final List<MapCell>? compare;
  final double split;
  final int? highlight;
  final bool showCodes;
  final double opacity;
  final int? active;
  final Color activeColor;
  final int newest;
  final double arrive;

  @override
  void paint(Canvas canvas, Size size) {
    final cmp = compare;
    if (cmp == null) {
      _layer(canvas, size, cells);
    } else {
      final x = size.width * split;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, x, size.height));
      _layer(canvas, size, cells);
      canvas.restore();
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(x, 0, size.width - x, size.height));
      _layer(canvas, size, cmp);
      canvas.restore();
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3,
      );
    }
    _gridLines(canvas, size);
    final a = active;
    if (a != null && a < grid * grid) {
      final cw = size.width / grid, ch = size.height / grid;
      final r = Rect.fromLTWH((a % grid) * cw, (a ~/ grid) * ch, cw, ch);
      canvas.drawRect(
        r.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = activeColor,
      );
    }
  }

  void _layer(Canvas canvas, Size size, List<MapCell?> layer) {
    final cw = size.width / grid, ch = size.height / grid;
    final fill = Paint();
    final hatch = Paint()
      ..color = Colors.white.withValues(alpha: (opacity + 0.1).clamp(0, 1))
      ..strokeWidth = 1.5;
    for (var i = 0; i < layer.length; i++) {
      final cell = layer[i];
      if (cell == null) continue;
      final t = (i == newest && identical(layer, cells)) ? arrive : 1.0;
      final full = Rect.fromLTWH((i % grid) * cw, (i ~/ grid) * ch, cw, ch);
      final r = Rect.fromCenter(
        center: full.center,
        width: cw * (0.6 + 0.4 * t),
        height: ch * (0.6 + 0.4 * t),
      );
      final dim =
          highlight != null &&
          (cell.uncertain || cell.notTissue || cell.classIndex != highlight);
      final a = opacity * t * (dim ? 0.25 : 1);
      if (cell.notTissue) {
        // Not tissue: a solid slate tile crossed out, unlike the hatching of
        // an uncertain cell, so it never reads as a class or as a doubt.
        canvas.drawRect(
          r,
          fill
            ..color = notTissueColor.withValues(alpha: (a + 0.25).clamp(0, 1)),
        );
        final cross = Paint()
          ..color = Colors.white.withValues(alpha: (opacity + 0.2).clamp(0, 1))
          ..strokeWidth = 1.5;
        final d = r.deflate(r.width * 0.3);
        canvas.drawLine(d.topLeft, d.bottomRight, cross);
        canvas.drawLine(d.topRight, d.bottomLeft, cross);
      } else if (cell.uncertain) {
        // Uncertain: darkened and hatched, so it never looks like a class.
        canvas.drawRect(
          r,
          fill..color = Colors.black.withValues(alpha: a * 0.6),
        );
        canvas.save();
        canvas.clipRect(r);
        final step = cw / 5;
        for (var d = -ch; d < cw; d += step) {
          canvas.drawLine(
            Offset(full.left + d, full.bottom),
            Offset(full.left + d + ch, full.top),
            hatch,
          );
        }
        canvas.restore();
      } else {
        canvas.drawRect(
          r,
          fill
            ..color = classColor(classes[cell.classIndex]).withValues(alpha: a),
        );
        if (dim) {
          canvas.drawRect(
            full,
            fill..color = Colors.black.withValues(alpha: 0.45),
          );
        }
      }
      if (showCodes && t == 1) {
        final code = cell.notTissue
            ? ''
            : cell.uncertain
            ? '?'
            : classCodes[classes[cell.classIndex]] ?? '';
        final tp = TextPainter(
          text: TextSpan(
            text: code,
            style: TextStyle(
              color: Colors.white,
              fontSize: (cw / 4.2).clamp(7, 16),
              fontWeight: FontWeight.w800,
              shadows: const [Shadow(blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: cw);
        tp.paint(canvas, full.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  void _gridLines(Canvas canvas, Size size) {
    final cw = size.width / grid, ch = size.height / grid;
    final lines = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var k = 1; k < grid; k++) {
      canvas.drawLine(Offset(k * cw, 0), Offset(k * cw, size.height), lines);
      canvas.drawLine(Offset(0, k * ch), Offset(size.width, k * ch), lines);
    }
  }

  @override
  bool shouldRepaint(MapPainter o) => true;
}

/// Stacked bar: share of the area per class (and uncertain, not tissue).
class AreaBar extends StatelessWidget {
  const AreaBar({
    super.key,
    required this.classes,
    required this.counts,
    required this.uncertain,
    required this.total,
    this.notTissue = 0,
  });

  final List<String> classes;
  final Map<int, int> counts;
  final int uncertain;
  final int total;
  final int notTissue;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ClipRRect(
      key: const Key('map-area-bar'),
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: SizedBox(
        height: 14,
        child: Row(
          // Childless boxes take the height only when stretched.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var c = 0; c < classes.length; c++)
              if ((counts[c] ?? 0) > 0)
                Expanded(
                  flex: counts[c]!,
                  child: ColoredBox(color: classColor(classes[c])),
                ),
            if (uncertain > 0)
              Expanded(
                flex: uncertain,
                child: ColoredBox(color: t.uncertain),
              ),
            if (notTissue > 0)
              Expanded(
                key: const Key('area-not-tissue'),
                flex: notTissue,
                child: const ColoredBox(color: notTissueColor),
              ),
            if (total == 0) const Expanded(child: SizedBox()),
          ],
        ),
      ),
    );
  }
}
