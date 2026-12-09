import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/entities/tissue_map.dart';
import '../../domain/repositories/image_repository.dart';
import '../cubit/tissue_map_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/probability_bars.dart';
import '../widgets/tile_image.dart';
import 'result_page.dart' show MetricChip;

/// Splits the chosen square into grid x grid tiles, classifies each tile on
/// the device and paints the result over the photo.
class TissueMapPage extends StatelessWidget {
  const TissueMapPage({
    super.key,
    required this.image,
    required this.region,
    required this.grid,
    required this.model,
    this.groundTruth,
  });

  final SourceImage image;
  final CropRegion region;
  final int grid;
  final ModelInfo model;

  /// Known labels (the demo mosaic only).
  final List<int>? groundTruth;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TissueMapCubit(sl())
        ..run(
          image: image,
          region: region,
          grid: grid,
          model: model,
          groundTruth: groundTruth,
        ),
      child: _TissueMapView(page: this),
    );
  }
}

class _TissueMapView extends StatefulWidget {
  const _TissueMapView({required this.page});
  final TissueMapPage page;

  @override
  State<_TissueMapView> createState() => _TissueMapViewState();
}

class _TissueMapViewState extends State<_TissueMapView> {
  bool _truth = false;
  double _opacity = 0.55;

  TissueMapPage get page => widget.page;
  List<String> get classes => page.model.classes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.mapTitle)),
      body: SafeArea(
        child: BlocBuilder<TissueMapCubit, TissueMapState>(
          builder: (context, state) {
            final cells = switch (state) {
              TissueMapRunning(:final cells) => cells,
              TissueMapDone(:final map) => map.cells,
              TissueMapFailed() => const <Prediction>[],
            };
            final map = state is TissueMapDone ? state.map : null;
            final gt = page.groundTruth;
            final showTruth = _truth && gt != null;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _MapCanvas(
                  image: page.image,
                  region: page.region,
                  grid: page.grid,
                  cells: [
                    for (var i = 0; i < page.grid * page.grid; i++)
                      if (showTruth)
                        _Cell(classColor(classes[gt[i]]), false)
                      else if (i < cells.length)
                        _Cell(
                          classColor(classes[cells[i].topIndex]),
                          cells[i].abstained,
                        )
                      else
                        null,
                  ],
                  active: state is TissueMapRunning ? cells.length : null,
                  opacity: _opacity,
                  onTap: map == null ? null : (i) => _showCell(map, i),
                ),
                const SizedBox(height: 12),
                if (state is TissueMapRunning)
                  _Progress(done: cells.length, total: state.total)
                else if (state is TissueMapFailed)
                  Text(
                    l.errorInference,
                    style: tt.bodyMedium?.copyWith(color: cs.error),
                  )
                else ...[
                  if (gt != null) ...[
                    SegmentedButton<bool>(
                      key: const Key('map-view-toggle'),
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(l.mapViewModel),
                          icon: const Icon(Icons.memory_rounded),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(l.mapViewTruth),
                          icon: const Icon(Icons.fact_check_outlined),
                        ),
                      ],
                      selected: {_truth},
                      onSelectionChanged: (s) =>
                          setState(() => _truth = s.first),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Icon(Icons.opacity_rounded, color: cs.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Text(l.mapOpacity, style: tt.labelLarge),
                      Expanded(
                        child: Slider(
                          value: _opacity,
                          min: 0,
                          max: 0.9,
                          onChanged: (v) => setState(() => _opacity = v),
                        ),
                      ),
                    ],
                  ),
                ],
                if (map != null) ...[
                  _Legend(
                    classes: classes,
                    counts: showTruth ? _truthCounts(gt) : map.confidentCounts,
                    uncertain: showTruth ? 0 : map.abstained,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MetricChip(
                        icon: Icons.grid_on_rounded,
                        label: l.mapTiles,
                        value: ltr('${map.grid}×${map.grid}'),
                      ),
                      MetricChip(
                        icon: Icons.timer_outlined,
                        label: l.latencyTotal,
                        value: formatMs(context, map.elapsed),
                      ),
                      MetricChip(
                        icon: Icons.bolt_rounded,
                        label: l.mapPerTile,
                        value: formatMs(context, map.meanPerTile),
                      ),
                    ],
                  ),
                  if (gt != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      map.confidentAccuracy == null
                          ? l.mapAgreementNone
                          : l.mapAgreement(
                              formatPercent(context, map.confidentAccuracy!),
                            ),
                      key: const Key('map-agreement'),
                      style: tt.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.mapMosaicNote,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    l.mapTapHint,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 16),
                const DisclaimerBanner(),
              ],
            );
          },
        ),
      ),
    );
  }

  Map<int, int> _truthCounts(List<int> gt) {
    final m = <int, int>{};
    for (final c in gt) {
      m.update(c, (n) => n + 1, ifAbsent: () => 1);
    }
    return m;
  }

  void _showCell(TissueMap map, int i) {
    final l = context.l10n;
    final p = map.cells[i];
    final gt = map.groundTruth;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final tt = Theme.of(context).textTheme;
        final cs = Theme.of(context).colorScheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TileImage(tile: map.tiles[i], size: 80),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.mapCellTitle(i ~/ map.grid + 1, i % map.grid + 1),
                            style: tt.labelLarge?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.abstained
                                ? l.verdictUncertain
                                : className(context, classes[p.topIndex]),
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: p.abstained ? cs.tertiary : null,
                            ),
                          ),
                          if (gt != null)
                            Text(
                              l.mapTrueLabel(
                                className(context, classes[gt[i]]),
                              ),
                              style: tt.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ProbabilityBars(prediction: p, classes: classes, limit: 3),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.total});
  final int done, total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: total == 0 ? null : done / total,
          borderRadius: BorderRadius.circular(4),
          minHeight: 6,
        ),
        const SizedBox(height: 8),
        Text(
          context.l10n.mapRunning(done, total),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.classes,
    required this.counts,
    required this.uncertain,
  });
  final List<String> classes;
  final Map<int, int> counts;
  final int uncertain;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    Widget item(Widget swatch, String label, int n) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          swatch,
          const SizedBox(width: 6),
          Text('$label · $n', style: tt.labelMedium),
        ],
      ),
    );
    return Wrap(
      key: const Key('map-legend'),
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var c = 0; c < classes.length; c++)
          if ((counts[c] ?? 0) > 0)
            item(
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: classColor(classes[c]),
                  shape: BoxShape.circle,
                ),
              ),
              className(context, classes[c]),
              counts[c]!,
            ),
        if (uncertain > 0)
          item(
            SizedBox.square(
              dimension: 12,
              child: CustomPaint(
                painter: _HatchSwatch(cs.onSurface.withValues(alpha: 0.7)),
              ),
            ),
            context.l10n.uncertainShort,
            uncertain,
          ),
      ],
    );
  }
}

class _Cell {
  const _Cell(this.color, this.uncertain);
  final Color color;
  final bool uncertain;
}

/// The photo region with the map painted over it. Always laid out left to
/// right: it is an image, not text.
class _MapCanvas extends StatelessWidget {
  const _MapCanvas({
    required this.image,
    required this.region,
    required this.grid,
    required this.cells,
    required this.active,
    required this.opacity,
    required this.onTap,
  });

  final SourceImage image;
  final CropRegion region;
  final int grid;
  final List<_Cell?> cells;
  final int? active;
  final double opacity;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, c) {
          final side = c.maxWidth;
          final w = side / region.width, h = side / region.height;
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GestureDetector(
              key: const Key('map-canvas'),
              onTapUp: onTap == null
                  ? null
                  : (d) {
                      final col = (d.localPosition.dx / side * grid)
                          .floor()
                          .clamp(0, grid - 1);
                      final row = (d.localPosition.dy / side * grid)
                          .floor()
                          .clamp(0, grid - 1);
                      onTap!(row * grid + col);
                    },
              child: SizedBox.square(
                dimension: side,
                child: Stack(
                  children: [
                    Positioned(
                      left: -region.left * w,
                      top: -region.top * h,
                      width: w,
                      height: h,
                      child: Image.memory(
                        image.bytes,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        // Small images (the demo mosaic) stay crisp.
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MapPainter(
                          grid: grid,
                          cells: cells,
                          active: active,
                          opacity: opacity,
                          activeColor: cs.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.grid,
    required this.cells,
    required this.active,
    required this.opacity,
    required this.activeColor,
  });

  final int grid;
  final List<_Cell?> cells;
  final int? active;
  final double opacity;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / grid, ch = size.height / grid;
    final fill = Paint();
    final hatch = Paint()
      ..color = Colors.white.withValues(alpha: (opacity + 0.1).clamp(0, 1))
      ..strokeWidth = 1.5;
    for (var i = 0; i < cells.length; i++) {
      final cell = cells[i];
      if (cell == null) continue;
      final r = Rect.fromLTWH((i % grid) * cw, (i ~/ grid) * ch, cw, ch);
      if (cell.uncertain) {
        // Uncertain: darkened and hatched, so it never looks like a class.
        canvas.drawRect(
          r,
          fill..color = Colors.black.withValues(alpha: opacity * 0.6),
        );
        canvas.save();
        canvas.clipRect(r);
        final step = cw / 5;
        for (var d = -ch; d < cw; d += step) {
          canvas.drawLine(
            Offset(r.left + d, r.bottom),
            Offset(r.left + d + ch, r.top),
            hatch,
          );
        }
        canvas.restore();
      } else {
        canvas.drawRect(r, fill..color = cell.color.withValues(alpha: opacity));
      }
    }
    final lines = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var k = 1; k < grid; k++) {
      canvas.drawLine(Offset(k * cw, 0), Offset(k * cw, size.height), lines);
      canvas.drawLine(Offset(0, k * ch), Offset(size.width, k * ch), lines);
    }
    final a = active;
    if (a != null && a < grid * grid) {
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

  @override
  bool shouldRepaint(_MapPainter o) => true;
}

class _HatchSwatch extends CustomPainter {
  _HatchSwatch(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color,
    );
    for (var d = -size.height; d < size.width; d += 4) {
      canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_HatchSwatch o) => o.color != color;
}
