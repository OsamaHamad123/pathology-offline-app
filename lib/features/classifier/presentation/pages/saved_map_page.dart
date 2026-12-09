import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/saved_map.dart';
import '../cubit/saved_maps_cubit.dart';
import '../report/report_share.dart';
import '../../../../app/design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/map_legend.dart';
import '../widgets/formatters.dart';
import '../widgets/map_canvas.dart';
import '../widgets/tile_image.dart';

/// A tissue map from the history, drawn over the tiles the model saw.
class SavedMapPage extends StatefulWidget {
  const SavedMapPage({super.key, required this.map, required this.classes});
  final SavedMap map;
  final List<String> classes;

  @override
  State<SavedMapPage> createState() => _SavedMapPageState();
}

class _SavedMapPageState extends State<SavedMapPage> {
  double _opacity = 0.55;
  bool _codes = false;
  int? _highlight;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final m = widget.map;
    final classes = widget.classes;
    final n = m.grid * m.grid;
    final counts = m.confidentCounts;
    return ViewerScaffold(
      sheetLabel: l.mapTitle,
      peekHeight: 196,
      actions: [
        ViewerChip.icon(
          key: const Key('saved-map-share'),
          icon: Icons.ios_share_rounded,
          label: l.reportShareMap,
          onPressed: () => showMapShareSheet(context, m, classes),
        ),
        ViewerChip.icon(
          key: const Key('saved-map-delete'),
          icon: Icons.delete_outline_rounded,
          label: l.savedMapDelete,
          onPressed: _confirmDelete,
        ),
      ],
      chips: [
        ViewerChip(
          key: const Key('saved-map-codes'),
          variant: ViewerChipVariant.toggle,
          label: l.mapCodesShort,
          icon: Icons.abc_rounded,
          tooltip: l.mapShowCodes,
          selected: _codes,
          onPressed: () => setState(() => _codes = !_codes),
        ),
        if (_highlight != null)
          ViewerChip(
            label: l.mapAllCells,
            icon: Icons.close_rounded,
            onPressed: () => setState(() => _highlight = null),
          ),
      ],
      image: ViewerSquare(
        child: MapCanvas(
          background: TileImage(tile: m.mosaic, size: 1000, radius: 0),
          grid: m.grid,
          classes: classes,
          cells: [
            for (var i = 0; i < n; i++)
              m.isNotTissue(i)
                  ? const MapCell.notTissue()
                  : MapCell(m.top(i), uncertain: m.abstained(i)),
          ],
          highlight: _highlight,
          showCodes: _codes,
          opacity: _opacity,
          cellLabel: (i) => l.mapCellSemantics(
            i ~/ m.grid + 1,
            i % m.grid + 1,
            m.isNotTissue(i)
                ? l.mapNotTissue
                : m.abstained(i)
                ? l.uncertainShort
                : className(context, classes[m.top(i)]),
          ),
        ),
      ),
      sheet: Builder(
        builder: (context) => _sheet(context, l, m, classes, n, counts),
      ),
    );
  }

  Widget _sheet(
    BuildContext context,
    AppLocalizations l,
    SavedMap m,
    List<String> classes,
    int n,
    Map<int, int> counts,
  ) {
    // Under the viewer theme the scaffold provides.
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.viewerGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MapSheetTitle(
            title: l.mapTitle,
            sub: formatDateTime(context, m.createdAt),
            pill: StatusPill(label: l.mapCellsCount(n), tone: PillTone.neutral),
          ),
          const SizedBox(height: AppSpace.x4),
          AreaBar(
            classes: classes,
            counts: counts,
            uncertain: m.uncertainCount,
            notTissue: m.notTissueCount,
            total: n,
          ),
          const SizedBox(height: AppSpace.x3),
          MapLegend(
            classes: classes,
            counts: {
              for (final e in counts.entries)
                if (e.key < classes.length) e.key: e.value,
            },
            uncertain: m.uncertainCount,
            notTissue: m.notTissueCount,
            total: n,
            highlight: _highlight,
            onTap: (c) =>
                setState(() => _highlight = _highlight == c ? null : c),
          ),
          const SizedBox(height: AppSpace.x3),
          Row(
            children: [
              Icon(Icons.opacity_rounded, size: 20, color: t.textSecondary),
              const SizedBox(width: AppSpace.x2),
              Text(l.mapOpacity, style: tt.labelLarge),
              Expanded(
                child: Slider(
                  value: _opacity,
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
                value: ltr('${m.grid}×${m.grid}'),
              ),
              MetricTile(
                size: MetricSize.compact,
                label: l.latencyTotal,
                value: formatMs(context, m.elapsed),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          Text(
            ltr(m.modelVersion),
            style: AppType.monoCaption.copyWith(color: t.textMuted),
          ),
          const SizedBox(height: AppSpace.x5),
          const Disclaimer(variant: DisclaimerVariant.inline),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.savedMapDelete),
        content: Text(l.savedMapDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            key: const Key('saved-map-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<SavedMapsCubit>().delete(widget.map.id);
    if (mounted) Navigator.of(context).pop();
  }
}

/// Horizontal strip of saved maps for the top of the history list.
class SavedMapsStrip extends StatelessWidget {
  const SavedMapsStrip({super.key, required this.classes});
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final maps = context.watch<SavedMapsCubit>().state;
    if (maps.isEmpty || classes.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.x2,
            AppSpace.gutter,
            AppSpace.x2,
          ),
          child: SectionHeader(l.savedMapsTitle),
        ),
        SizedBox(
          height: 96,
          child: ListView.separated(
            key: const Key('saved-maps-strip'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            itemCount: maps.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final m = maps[i];
              return Semantics(
                button: true,
                label: l.savedMapSemantics(m.grid, m.grid),
                child: InkWell(
                  key: Key('saved-map-${m.id}'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SavedMapPage(map: m, classes: classes),
                    ),
                  ),
                  child: SizedBox.square(
                    dimension: 96,
                    child: MapCanvas(
                      background: TileImage(
                        tile: m.mosaic,
                        size: 96,
                        radius: 0,
                      ),
                      grid: m.grid,
                      classes: classes,
                      zoomable: false,
                      cells: [
                        for (var k = 0; k < m.grid * m.grid; k++)
                          m.isNotTissue(k)
                              ? const MapCell.notTissue()
                              : MapCell(m.top(k), uncertain: m.abstained(k)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpace.x4),
      ],
    );
  }
}
