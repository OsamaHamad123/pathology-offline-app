import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../app/di.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/entities/tissue_map.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/services/input_gate.dart';
import '../../domain/entities/saved_map.dart';
import '../cubit/saved_maps_cubit.dart';
import '../cubit/tissue_map_cubit.dart';
import '../report/report_share.dart';
import '../widgets/class_colors.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/cam_overlay.dart';
import '../widgets/map_canvas.dart';
import '../widgets/not_tissue_card.dart';
import '../widgets/probability_bars.dart';
import '../../../../app/design/design.dart';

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
  _View _view = _View.model;
  double _opacity = 0.55;
  double _split = 0.5;
  int? _highlight;
  bool _codes = false;
  bool _saved = false;

  TissueMapPage get page => widget.page;
  List<String> get classes => page.model.classes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.mapTitle),
        actions: [
          BlocBuilder<TissueMapCubit, TissueMapState>(
            builder: (context, s) => IconButton(
              key: const Key('map-share'),
              tooltip: l.reportShareMap,
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: s is TissueMapDone
                  ? () => showMapShareSheet(
                      context,
                      SavedMap.of(
                        s.map,
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                      ),
                      classes,
                    )
                  : null,
            ),
          ),
          BlocBuilder<TissueMapCubit, TissueMapState>(
            builder: (context, s) => IconButton(
              key: const Key('map-save'),
              tooltip: l.mapSave,
              icon: Icon(
                _saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
              ),
              onPressed: s is TissueMapDone && !_saved
                  ? () => _save(s.map)
                  : null,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<TissueMapCubit, TissueMapState>(
          builder: (context, state) {
            final cells = switch (state) {
              TissueMapRunning(:final cells) => cells,
              TissueMapDone(:final map) => map.cells,
              TissueMapFailed() || TissueMapRefused() => const <Prediction>[],
            };
            final gates = switch (state) {
              TissueMapRunning(:final gates) => gates,
              TissueMapDone(:final map) => map.gates,
              _ => const <GateDecision>[],
            };
            final map = state is TissueMapDone ? state.map : null;
            final gt = page.groundTruth;
            final showTruth = _view == _View.truth && gt != null;
            final compare = _view == _View.compare && gt != null && map != null;
            final n = page.grid * page.grid;
            final modelCells = <MapCell?>[
              for (var i = 0; i < n; i++)
                i >= cells.length
                    ? null
                    : i < gates.length && !gates[i].isAccepted
                    ? const MapCell.notTissue()
                    : MapCell(cells[i].topIndex, uncertain: cells[i].abstained),
            ];
            final truthCells = gt == null
                ? null
                : [for (final c in gt) MapCell(c)];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                MapCanvas(
                  background: _RegionImage(
                    image: page.image,
                    region: page.region,
                  ),
                  grid: page.grid,
                  classes: classes,
                  cells: showTruth ? truthCells! : modelCells,
                  compare: compare ? truthCells : null,
                  split: _split,
                  highlight: _highlight,
                  showCodes: _codes,
                  opacity: _opacity,
                  active: state is TissueMapRunning ? cells.length : null,
                  onTap: map == null ? null : (i) => _showCell(map, i),
                  cellLabel: map == null
                      ? null
                      : (i) => _cellLabel(context, map, i, showTruth),
                ),
                if (compare)
                  // The map is laid out left to right, so its slider is too:
                  // the thumb sits on the dividing line.
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Column(
                      children: [
                        Slider(
                          key: const Key('map-compare-split'),
                          value: _split,
                          semanticFormatterCallback: (_) => l.mapCompareSplit,
                          onChanged: (v) => setState(() => _split = v),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            children: [
                              const Icon(Icons.arrow_left_rounded),
                              Text(l.mapViewModel, style: tt.labelLarge),
                              const Spacer(),
                              Text(l.mapViewTruth, style: tt.labelLarge),
                              const Icon(Icons.arrow_right_rounded),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                if (state is TissueMapRunning)
                  _Progress(done: cells.length, total: state.total)
                else if (state is TissueMapRefused)
                  NotTissueCard(
                    decision: state.decision,
                    lead: l.mapRefusedNote,
                  )
                else if (state is TissueMapFailed)
                  Text(
                    l.errorInference,
                    style: tt.bodyMedium?.copyWith(color: cs.error),
                  )
                else ...[
                  if (gt != null) ...[
                    SegmentedButton<_View>(
                      direction: segmentAxis(context),
                      style: segmentStyle(context),
                      key: const Key('map-view-toggle'),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: _View.model,
                          label: Text(l.mapViewModel),
                          icon: const Icon(Icons.memory_rounded),
                        ),
                        ButtonSegment(
                          value: _View.truth,
                          label: Text(l.mapViewTruth),
                          icon: const Icon(Icons.fact_check_outlined),
                        ),
                        ButtonSegment(
                          value: _View.compare,
                          label: Text(l.mapViewCompare),
                          icon: const Icon(Icons.compare_rounded),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (s) =>
                          setState(() => _view = s.first),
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
                          key: const Key('map-opacity'),
                          value: _opacity,
                          min: 0,
                          max: 0.9,
                          onChanged: (v) => setState(() => _opacity = v),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    key: const Key('map-codes'),
                    contentPadding: EdgeInsets.zero,
                    value: _codes,
                    onChanged: (v) => setState(() => _codes = v),
                    secondary: const Icon(Icons.abc_rounded),
                    title: Text(l.mapShowCodes),
                  ),
                ],
                if (map != null) ...[
                  AreaBar(
                    classes: classes,
                    counts: showTruth ? _truthCounts(gt) : map.confidentCounts,
                    uncertain: showTruth ? 0 : map.abstained,
                    notTissue: showTruth ? 0 : map.notTissueCount,
                    total: n,
                  ),
                  const SizedBox(height: 10),
                  _Legend(
                    classes: classes,
                    counts: showTruth ? _truthCounts(gt) : map.confidentCounts,
                    uncertain: showTruth ? 0 : map.abstained,
                    notTissue: showTruth ? 0 : map.notTissueCount,
                    total: n,
                    highlight: _highlight,
                    onTap: (c) =>
                        setState(() => _highlight = _highlight == c ? null : c),
                  ),
                  const SizedBox(height: 12),
                  MetricGrid(
                    children: [
                      MetricTile(
                        icon: Icons.grid_on_rounded,
                        size: MetricSize.compact,
                        label: l.mapTiles,
                        value: ltr('${map.grid}×${map.grid}'),
                      ),
                      MetricTile(
                        icon: Icons.timer_outlined,
                        size: MetricSize.compact,
                        label: l.latencyTotal,
                        value: formatMs(context, map.elapsed),
                      ),
                      MetricTile(
                        icon: Icons.bolt_rounded,
                        size: MetricSize.compact,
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
                    '${l.mapTapHint} ${l.mapLegendHint}',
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

  Future<void> _save(TissueMap map) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<SavedMapsCubit>().add(
      SavedMap.of(map, id: DateTime.now().microsecondsSinceEpoch.toString()),
    );
    if (!mounted) return;
    setState(() => _saved = ok);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l.mapSaved : l.errorStorage)),
    );
  }

  String _cellLabel(BuildContext context, TissueMap map, int i, bool truth) {
    final l = context.l10n;
    final p = map.cells[i];
    final gt = map.groundTruth;
    final what = truth && gt != null
        ? className(context, classes[gt[i]])
        : map.notTissue(i)
        ? l.mapNotTissue
        : p.abstained
        ? l.uncertainShort
        : className(context, classes[p.topIndex]);
    return l.mapCellSemantics(i ~/ map.grid + 1, i % map.grid + 1, what);
  }

  void _showCell(TissueMap map, int i) {
    if (map.notTissue(i)) return _showNotTissueCell(map, i);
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
                    CamTile(
                      tile: map.tiles[i],
                      cam: p.cam,
                      classIndex: p.topIndex,
                      showMap: false,
                      size: 80,
                      radius: 12,
                    ),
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
                if (p.cam != null) ...[
                  const SizedBox(height: 12),
                  Text(l.explainTitle, style: tt.titleSmall),
                  const SizedBox(height: 8),
                  Center(
                    child: CamTile(
                      tile: map.tiles[i],
                      cam: p.cam,
                      classIndex: p.topIndex,
                      showMap: true,
                      size: 200,
                      semanticLabel: l.explainSemantics(
                        className(context, classes[p.topIndex]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  HeatLegend(weak: l.heatWeak, strong: l.heatStrong),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

extension on _TissueMapViewState {
  /// A refused cell: the tile and why, never a class or probabilities.
  void _showNotTissueCell(TissueMap map, int i) {
    final l = context.l10n;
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
            key: const Key('map-cell-not-tissue'),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CamTile(
                      tile: map.tiles[i],
                      cam: null,
                      classIndex: 0,
                      showMap: false,
                      size: 80,
                      radius: 12,
                    ),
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
                            l.mapNotTissue,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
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
                Text(l.mapNotTissueCell, style: tt.bodyMedium),
                const SizedBox(height: 6),
                for (final r in map.gates[i].reasons)
                  Text('• ${gateReasonText(context, r)}', style: tt.bodyMedium),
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
    required this.total,
    this.notTissue = 0,
    this.highlight,
    this.onTap,
  });
  final List<String> classes;
  final Map<int, int> counts;
  final int uncertain;
  final int total;
  final int notTissue;
  final int? highlight;
  final void Function(int classIndex)? onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final pct = NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    Widget item(Widget swatch, String label, int n, {int? c}) {
      final on = c != null && highlight == c;
      final chip = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? cs.secondaryContainer : null,
          border: Border.all(color: on ? cs.secondary : cs.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            swatch,
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$label · $n (${pct.format(total == 0 ? 0 : n / total)})',
                style: tt.labelMedium,
              ),
            ),
          ],
        ),
      );
      if (c == null || onTap == null) return chip;
      return Semantics(
        selected: on,
        button: true,
        child: InkWell(
          key: Key('legend-$c'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => onTap!(c),
          child: chip,
        ),
      );
    }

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
              c: c,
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
        if (notTissue > 0)
          item(
            Container(
              key: const Key('legend-not-tissue'),
              width: 12,
              height: 12,
              color: notTissueColor,
              child: const Icon(Icons.close, size: 10, color: Colors.white),
            ),
            context.l10n.mapNotTissue,
            notTissue,
          ),
      ],
    );
  }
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

enum _View { model, truth, compare }

/// The chosen square of the photo, scaled to fill its box.
class _RegionImage extends StatelessWidget {
  const _RegionImage({required this.image, required this.region});
  final SourceImage image;
  final CropRegion region;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.maxWidth;
        final w = side / region.width, h = side / region.height;
        return ClipRect(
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
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
