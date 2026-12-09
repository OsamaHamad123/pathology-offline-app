import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/history_entry.dart';
import '../widgets/cam_overlay.dart';
import '../widgets/evidence_image.dart';
import '../widgets/formatters.dart';
import '../widgets/report_sheet.dart';
import '../widgets/result_sheet.dart';
import 'atlas_page.dart';
import 'how_it_works_page.dart';

/// One classified tile in the slide viewer: the tile is the hero on a dark
/// canvas, Image / Evidence / Compare chips float over it, and the answer
/// sits in a draggable sheet.
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.entry, required this.classes});

  final HistoryEntry entry;
  final List<String> classes;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  EvidenceMode _mode = EvidenceMode.image;
  late int _class = widget.entry.prediction.topIndex;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entry = widget.entry;
    final p = entry.prediction;
    final classes = widget.classes;
    final hasCam = p.cam != null;
    final choices = p.abstained ? p.ranking.take(2).toList() : [p.topIndex];
    final name = className(context, classes[_class]);
    final size = entry.tile.size;

    ViewerChip mode(EvidenceMode m, String label, IconData icon, String key) =>
        ViewerChip(
          key: Key(key),
          variant: ViewerChipVariant.toggle,
          label: label,
          icon: icon,
          selected: _mode == m,
          onPressed: () => setState(() => _mode = m),
        );

    return ViewerScaffold(
      sheetLabel: l.resultTitle,
      handleKey: const Key('toggle-all-classes'),
      peekHeight: p.abstained ? 232 : 160,
      actions: [
        ViewerChip.icon(
          key: const Key('open-report'),
          icon: Icons.ios_share_rounded,
          label: l.reportShare,
          onPressed: () => showReportSheet(context, entry, classes),
        ),
      ],
      chips: [
        mode(
          EvidenceMode.image,
          l.viewerImage,
          Icons.image_outlined,
          'viewer-image',
        ),
        if (hasCam) ...[
          mode(
            EvidenceMode.evidence,
            l.viewerEvidence,
            Icons.blur_on_rounded,
            'viewer-evidence',
          ),
          mode(
            EvidenceMode.compare,
            l.mapViewCompare,
            Icons.compare_rounded,
            'viewer-compare',
          ),
          if (_mode != EvidenceMode.image && choices.length > 1)
            for (final c in choices)
              ViewerChip(
                key: Key('explain-class-$c'),
                variant: ViewerChipVariant.toggle,
                label:
                    '${className(context, classes[c])} · '
                    '${formatPercent(context, p.probabilities[c])}',
                selected: _class == c,
                onPressed: () => setState(() => _class = c),
              ),
        ],
      ],
      aboveSheet: hasCam && _mode != EvidenceMode.image
          ? Center(
              child: Container(
                key: const Key('heat-legend'),
                width: 240,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.x3,
                  vertical: AppSpace.x1,
                ),
                decoration: const BoxDecoration(
                  color: ViewerColors.chip,
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                ),
                child: HeatLegend(weak: l.heatWeak, strong: l.heatStrong),
              ),
            )
          : null,
      image: ViewerSquare(
        child: EvidenceImage(
          tile: entry.tile,
          cam: p.cam,
          classIndex: _class,
          mode: _mode,
          heroTag: 'tile-${entry.id}',
          semanticLabel: _mode == EvidenceMode.image || !hasCam
              ? l.inputTileSemantics(size)
              : l.explainSemantics(name),
        ),
      ),
      sheet: ResultSheetBody(
        prediction: p,
        classes: classes,
        tile: entry.tile,
        meta: l.resultMeta(
          size,
          sourceName(context, entry.sourceLabel),
          formatDateTime(context, entry.createdAt),
        ),
        onShare: () => showReportSheet(context, entry, classes),
        onCompare: (c) => AtlasPage.open(context, c),
        onHowItWorks: () => HowItWorksPage.open(context),
      ),
    );
  }
}
