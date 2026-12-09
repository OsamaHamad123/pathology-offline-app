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
    this.onCompare,
  });

  final Prediction prediction;
  final List<String> classes;

  /// Opens the atlas on the given classes (the top two when abstaining).
  final void Function(List<String> classes)? onCompare;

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
                _why(context),
                key: const Key('why-uncertain'),
                style: tt.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (onCompare != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('compare-atlas'),
                  style: TextButton.styleFrom(
                    foregroundColor: fg,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => onCompare!([
                    for (final i in prediction.ranking.take(abstained ? 2 : 1))
                      classes[i],
                  ]),
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(abstained ? l.compareInAtlas : l.openAtlas(top)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _why(BuildContext context) {
    final l = context.l10n;
    final r = prediction.ranking;
    String name(int i) => className(context, classes[i]);
    String pct(int i) => formatPercent(context, prediction.probabilities[i]);
    return prediction.isCloseCall
        ? l.whyTorn(name(r[0]), pct(r[0]), name(r[1]), pct(r[1]))
        : l.whyWeak(name(r[0]), pct(r[0]));
  }
}
