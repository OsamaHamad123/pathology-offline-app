import 'package:flutter/material.dart';

import '../../domain/entities/prediction.dart';
import 'confidence_gauge.dart';
import 'formatters.dart';

/// The headline: either the most likely class, or an explicit abstention,
/// next to a gauge that shows the confidence against the threshold.
class VerdictCard extends StatelessWidget {
  const VerdictCard({
    super.key,
    required this.prediction,
    required this.classes,
  });

  final Prediction prediction;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final abstained = prediction.abstained;
    final top = className(context, classes[prediction.topIndex]);
    final conf = formatPercent(context, prediction.confidence);
    final bg = abstained ? cs.tertiaryContainer : cs.primaryContainer;
    final fg = abstained ? cs.onTertiaryContainer : cs.onPrimaryContainer;
    final accent = abstained ? cs.tertiary : cs.primary;

    return Card(
      key: Key(abstained ? 'verdict-uncertain' : 'verdict-confident'),
      color: bg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            abstained
                                ? Icons.help_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: fg,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              abstained
                                  ? l.verdictAbstains
                                  : l.verdictConfident,
                              style: tt.labelLarge?.copyWith(color: fg),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        abstained ? l.verdictUncertain : top,
                        style: (abstained ? tt.titleLarge : tt.headlineSmall)
                            ?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConfidenceGauge(
                  value: prediction.confidence,
                  threshold: prediction.threshold,
                  color: accent,
                  size: 104,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              abstained
                  ? l.verdictUncertainBody(
                      conf,
                      formatPercent(context, prediction.threshold),
                    )
                  : l.confidenceLabel(conf),
              style: tt.bodyMedium?.copyWith(color: fg),
            ),
            if (abstained) ...[
              const SizedBox(height: 6),
              Text(
                l.bestGuess(top, conf),
                style: tt.bodySmall?.copyWith(color: fg.withValues(alpha: 0.8)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
