import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import '../widgets/map_legend.dart';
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
    return BlocBuilder<TissueMapCubit, TissueMapState>(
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
        final truthCells = gt == null ? null : [for (final c in gt) MapCell(c)];

        ViewerChip view(_View v, String label, IconData icon) => ViewerChip(
          variant: ViewerChipVariant.toggle,
          label: label,
          icon: icon,
          selected: _view == v,
          onPressed: map == null ? null : () => setState(() => _view = v),
        );

        return ViewerScaffold(
          sheetLabel: l.mapTitle,
          peekHeight: 196,
          actions: [
            ViewerChip.icon(
              key: const Key('map-share'),
              icon: Icons.ios_share_rounded,
              label: l.reportShareMap,
              onPressed: map == null
                  ? null
                  : () => showMapShareSheet(
                      context,
                      SavedMap.of(
                        map,
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                      ),
                      classes,
                    ),
            ),
            ViewerChip.icon(
              key: const Key('map-save'),
              icon: _saved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_add_outlined,
              label: l.mapSave,
              selected: _saved,
              onPressed: map != null && !_saved ? () => _save(map) : null,
            ),
          ],
          chips: [
            if (gt != null) ...[
              view(_View.model, l.mapViewModel, Icons.memory_rounded),
              view(_View.truth, l.mapViewTruth, Icons.fact_check_outlined),
              view(_View.compare, l.mapViewCompare, Icons.compare_rounded),
            ],
            ViewerChip(
              key: const Key('map-codes'),
              variant: ViewerChipVariant.toggle,
              label: l.mapCodesShort,
              icon: Icons.abc_rounded,
              tooltip: l.mapShowCodes,
              selected: _codes,
              onPressed: () => setState(() => _codes = !_codes),
            ),
            if (_highlight != null)
              ViewerChip(
                key: const Key('map-all-cells'),
                label: l.mapAllCells,
                icon: Icons.close_rounded,
                onPressed: () => setState(() => _highlight = null),
              ),
          ],
          aboveSheet: compare
              // The map is laid out left to right, so its slider is too: the
              // thumb sits on the dividing line.
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpace.viewerGutter,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x3,
                    ),
                    decoration: const BoxDecoration(
                      color: ViewerColors.chip,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.pill),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          l.mapViewModel,
                          style: const TextStyle(
                            color: ViewerColors.chipText,
                            fontSize: 12,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            key: const Key('map-compare-split'),
                            value: _split,
                            semanticFormatterCallback: (_) => l.mapCompareSplit,
                            onChanged: (v) => setState(() => _split = v),
                          ),
                        ),
                        Text(
                          l.mapViewTruth,
                          style: const TextStyle(
                            color: ViewerColors.chipText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          image: ViewerSquare(
            child: MapCanvas(
              background: _RegionImage(image: page.image, region: page.region),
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
          ),
          // Built under the viewer theme the scaffold provides.
          sheet: Builder(
            builder: (context) => _sheet(context, state, map, gt, showTruth, n),
          ),
        );
      },
    );
  }

  Widget _sheet(
    BuildContext context,
    TissueMapState state,
    TissueMap? map,
    List<int>? gt,
    bool showTruth,
    int n,
  ) {
    final l = context.l10n;
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final pill = switch (state) {
      TissueMapRunning(:final cells, :final total) => StatusPill(
        label: ltr('${cells.length}/$total'),
        tone: PillTone.neutral,
      ),
      TissueMapDone(:final map) when map.confidentAccuracy != null =>
        StatusPill(
          label: l.mapAgreementPill(
            formatPercent(context, map.confidentAccuracy!),
          ),
          tone: PillTone.neutral,
        ),
      _ => StatusPill(label: l.mapCellsCount(n), tone: PillTone.neutral),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.viewerGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MapSheetTitle(
            title: l.mapTitle,
            pill: state is TissueMapRefused ? null : pill,
          ),
          const SizedBox(height: AppSpace.x4),
          if (state is TissueMapRunning)
            _Progress(done: state.cells.length, total: state.total)
          else if (state is TissueMapRefused)
            NotTissueCard(decision: state.decision, lead: l.mapRefusedNote)
          else if (state is TissueMapFailed)
            StatusNote(title: l.errorInference)
          else if (map != null) ...[
            AreaBar(
              classes: classes,
              counts: showTruth ? _truthCounts(gt!) : map.confidentCounts,
              uncertain: showTruth ? 0 : map.abstained,
              notTissue: showTruth ? 0 : map.notTissueCount,
              total: n,
            ),
            const SizedBox(height: AppSpace.x3),
            MapLegend(
              classes: classes,
              counts: showTruth ? _truthCounts(gt!) : map.confidentCounts,
              uncertain: showTruth ? 0 : map.abstained,
              notTissue: showTruth ? 0 : map.notTissueCount,
              total: n,
              highlight: _highlight,
              onTap: (c) =>
                  setState(() => _highlight = _highlight == c ? null : c),
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              '${l.mapTapHint} ${l.mapLegendHint}',
              style: tt.bodySmall?.copyWith(color: t.textMuted),
            ),
            const SizedBox(height: AppSpace.x3),
            Row(
              children: [
                Icon(Icons.opacity_rounded, size: 20, color: t.textSecondary),
                const SizedBox(width: AppSpace.x2),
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
            const SizedBox(height: AppSpace.x2),
            MetricGrid(
              children: [
                MetricTile(
                  size: MetricSize.compact,
                  label: l.mapTiles,
                  value: ltr('${map.grid}×${map.grid}'),
                ),
                MetricTile(
                  size: MetricSize.compact,
                  label: l.latencyTotal,
                  value: formatMs(context, map.elapsed),
                ),
                MetricTile(
                  size: MetricSize.compact,
                  label: l.mapPerTile,
                  value: formatMs(context, map.meanPerTile),
                ),
              ],
            ),
            if (gt != null) ...[
              const SizedBox(height: AppSpace.x4),
              Text(
                map.confidentAccuracy == null
                    ? l.mapAgreementNone
                    : l.mapAgreement(
                        formatPercent(context, map.confidentAccuracy!),
                      ),
                key: const Key('map-agreement'),
                style: tt.bodyMedium,
              ),
              const SizedBox(height: AppSpace.x1),
              Text(
                l.mapMosaicNote,
                style: tt.bodySmall?.copyWith(color: t.textMuted),
              ),
            ],
          ],
          const SizedBox(height: AppSpace.x5),
          const Disclaimer(variant: DisclaimerVariant.inline),
        ],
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
        final t = AppTokens.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.gutter,
            ),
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
                      radius: AppRadius.md,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.mapCellTitle(i ~/ map.grid + 1, i % map.grid + 1),
                            style: tt.labelMedium?.copyWith(color: t.textMuted),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          StatusPill(
                            label: p.abstained
                                ? l.uncertainShort
                                : l.pillConfident,
                            tone: p.abstained
                                ? PillTone.uncertain
                                : PillTone.confident,
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            p.abstained
                                ? l.verdictUncertain
                                : className(context, classes[p.topIndex]),
                            style: tt.titleMedium,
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
        final t = AppTokens.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            key: const Key('map-cell-not-tissue'),
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.gutter,
            ),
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
                      radius: AppRadius.md,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.mapCellTitle(i ~/ map.grid + 1, i % map.grid + 1),
                            style: tt.labelMedium?.copyWith(color: t.textMuted),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          StatusPill(
                            label: map.gates[i].isOnlyDark
                                ? l.pillTooDark
                                : l.pillRejected,
                            tone: PillTone.rejected,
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
                const SizedBox(height: AppSpace.x4),
                Text(
                  map.gates[i].isOnlyDark
                      ? l.mapTooDarkCell
                      : l.mapNotTissueCell,
                  style: tt.bodyMedium,
                ),
                for (final r in map.gates[i].reasons)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.x2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.close_rounded, size: 16, color: t.rejected),
                        const SizedBox(width: AppSpace.x2),
                        Expanded(
                          child: Text(
                            gateReasonText(context, r),
                            style: tt.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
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
          borderRadius: BorderRadius.circular(AppRadius.xs),
          minHeight: 4,
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          context.l10n.mapRunning(done, total),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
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
