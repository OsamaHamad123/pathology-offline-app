import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/saved_map.dart';
import '../cubit/saved_maps_cubit.dart';
import '../report/report_share.dart';
import '../widgets/class_colors.dart';
import '../widgets/disclaimer_banner.dart';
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
    final tt = Theme.of(context).textTheme;
    final m = widget.map;
    final classes = widget.classes;
    final n = m.grid * m.grid;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final counts = m.confidentCounts;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.mapTitle),
        actions: [
          IconButton(
            key: const Key('saved-map-share'),
            tooltip: l.reportShareMap,
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showMapShareSheet(context, m, classes),
          ),
          IconButton(
            key: const Key('saved-map-delete'),
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              context.read<SavedMapsCubit>().delete(m.id);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text(
              DateFormat.yMMMd(locale).add_Hm().format(m.createdAt),
              style: tt.labelLarge,
            ),
            const SizedBox(height: 8),
            MapCanvas(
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
            Row(
              children: [
                const Icon(Icons.opacity_rounded),
                Expanded(
                  child: Slider(
                    value: _opacity,
                    max: 0.9,
                    onChanged: (v) => setState(() => _opacity = v),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _codes,
              onChanged: (v) => setState(() => _codes = v),
              secondary: const Icon(Icons.abc_rounded),
              title: Text(l.mapShowCodes),
            ),
            AreaBar(
              classes: classes,
              counts: counts,
              uncertain: m.uncertainCount,
              notTissue: m.notTissueCount,
              total: n,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final MapEntry(key: c, value: k) in counts.entries)
                  if (c < classes.length)
                    FilterChip(
                      key: Key('saved-legend-$c'),
                      avatar: CircleAvatar(
                        backgroundColor: classColor(classes[c]),
                        radius: 6,
                      ),
                      label: Text('${className(context, classes[c])} · $k'),
                      selected: _highlight == c,
                      onSelected: (_) => setState(
                        () => _highlight = _highlight == c ? null : c,
                      ),
                    ),
                if (m.uncertainCount > 0)
                  Chip(
                    label: Text('${l.uncertainShort} · ${m.uncertainCount}'),
                  ),
                if (m.notTissueCount > 0)
                  Chip(
                    avatar: const CircleAvatar(
                      backgroundColor: notTissueColor,
                      radius: 6,
                    ),
                    label: Text('${l.mapNotTissue} · ${m.notTissueCount}'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${l.latencyTotal}: ${formatMs(context, m.elapsed)} · '
              '${ltr(m.modelVersion)}',
              style: tt.bodySmall,
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Text(
            l.savedMapsTitle,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        SizedBox(
          height: 96,
          child: ListView.separated(
            key: const Key('saved-maps-strip'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: maps.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final m = maps[i];
              return Semantics(
                button: true,
                label: l.savedMapSemantics(m.grid, m.grid),
                child: InkWell(
                  key: Key('saved-map-${m.id}'),
                  borderRadius: BorderRadius.circular(12),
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
        const Divider(height: 20),
      ],
    );
  }
}
