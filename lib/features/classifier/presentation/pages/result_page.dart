import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/history_entry.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/explain_card.dart';
import '../widgets/quality_banner.dart';
import '../widgets/report_sheet.dart';
import 'atlas_page.dart';
import 'how_it_works_page.dart';
import '../widgets/formatters.dart';
import '../widgets/probability_bars.dart';
import '../widgets/tile_image.dart';
import '../widgets/verdict_card.dart';

class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.entry, required this.classes});

  final HistoryEntry entry;
  final List<String> classes;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  static const _topN = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final entry = widget.entry;
    final p = entry.prediction;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.resultTitle),
        actions: [
          IconButton(
            key: const Key('open-report'),
            tooltip: l.reportShare,
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showReportSheet(context, entry, widget.classes),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            QualityBanner(
              tile: entry.tile,
              modelSaysBackground: widget.classes[p.topIndex] == 'background',
            ),
            VerdictCard(
              prediction: p,
              classes: widget.classes,
              onCompare: (c) => AtlasPage.open(context, c),
            ),
            const SizedBox(height: 12),
            ExplainCard(
              tile: entry.tile,
              prediction: p,
              classes: widget.classes,
              heroTag: 'tile-${entry.id}',
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l.probabilities, style: tt.titleMedium),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 2,
                              height: 14,
                              color: cs.onSurface.withValues(alpha: 0.55),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${l.thresholdMarker} '
                                '${formatPercent(context, p.threshold)}',
                                style: tt.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: ProbabilityBars(
                        prediction: p,
                        classes: widget.classes,
                        limit: _all ? null : _topN,
                      ),
                    ),
                    if (widget.classes.length > _topN)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('toggle-all-classes'),
                          onPressed: () => setState(() => _all = !_all),
                          icon: Icon(
                            _all
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                          ),
                          label: Text(
                            _all
                                ? l.showFewerClasses(_topN)
                                : l.showAllClasses(widget.classes.length),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TileImage(tile: entry.tile, size: 72),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.inputTile, style: tt.titleSmall),
                              const SizedBox(height: 2),
                              Text(
                                '${entry.tile.size}×${entry.tile.size} · '
                                '${sourceName(context, entry.sourceLabel)}',
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                DateFormat.yMMMd(locale)
                                    .add_Hm()
                                    .format(entry.createdAt),
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        MetricChip(
                          icon: Icons.bolt_rounded,
                          label: l.latencyInference,
                          value: formatMs(context, p.inferenceTime),
                        ),
                        MetricChip(
                          icon: Icons.timer_outlined,
                          label: l.latencyTotal,
                          value: formatMs(context, p.totalTime),
                        ),
                        MetricChip(
                          icon: Icons.memory_rounded,
                          label: l.variantLabel,
                          value: ltr('${p.variant.name} · v${p.modelVersion}'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const DisclaimerBanner(expanded: true),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('open-how-it-works'),
                onPressed: () => HowItWorksPage.open(context),
                icon: const Icon(Icons.route_outlined, size: 18),
                label: Text(l.howLink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small labelled value, e.g. "Inference: 7.9 ms".
class MetricChip extends StatelessWidget {
  const MetricChip({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: cs.primary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$label: $value',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}
