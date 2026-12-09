import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/history_entry.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/probability_bars.dart';
import '../widgets/tile_image.dart';
import '../widgets/verdict_card.dart';

class ResultPage extends StatelessWidget {
  const ResultPage({super.key, required this.entry, required this.classes});

  final HistoryEntry entry;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = entry.prediction;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(title: Text(l.resultTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            VerdictCard(prediction: p, classes: classes),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Hero(
                          tag: 'tile-${entry.id}',
                          child: TileImage(tile: entry.tile, size: 96),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.inputTile, style: tt.labelLarge),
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
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Metric(
                          icon: Icons.bolt_rounded,
                          label: l.latencyInference,
                          value: formatMs(context, p.inferenceTime),
                        ),
                        _Metric(
                          icon: Icons.timer_outlined,
                          label: l.latencyTotal,
                          value: formatMs(context, p.totalTime),
                        ),
                        _Metric(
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
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(l.probabilities, style: tt.titleMedium),
                        ),
                        Container(
                          width: 2,
                          height: 14,
                          color: cs.onSurface.withValues(alpha: 0.55),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${l.thresholdMarker} ${formatPercent(context, p.threshold)}',
                          style: tt.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ProbabilityBars(prediction: p, classes: classes),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(expanded: true),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: cs.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '$label: $value',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
