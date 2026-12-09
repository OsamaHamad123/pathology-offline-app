import 'package:flutter/material.dart';

import '../../domain/entities/prediction.dart';
import 'formatters.dart';

/// The headline: either the most likely class, or an explicit abstention.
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
    final top = className(context, classes[prediction.topIndex]);
    final conf = formatPercent(context, prediction.confidence);

    if (prediction.abstained) {
      return Card(
        key: const Key('verdict-uncertain'),
        color: cs.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: cs.onTertiaryContainer,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.verdictUncertain,
                      style: tt.titleMedium?.copyWith(
                        color: cs.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l.verdictUncertainBody(
                  conf,
                  formatPercent(context, prediction.threshold),
                ),
                style: tt.bodyMedium?.copyWith(color: cs.onTertiaryContainer),
              ),
              const SizedBox(height: 6),
              Text(
                l.bestGuess(top, conf),
                style: tt.bodySmall?.copyWith(
                  color: cs.onTertiaryContainer.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      key: const Key('verdict-confident'),
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: cs.onPrimaryContainer,
              size: 32,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.verdictConfident,
                    style: tt.labelLarge?.copyWith(
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    top,
                    style: tt.headlineSmall?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l.confidenceLabel(conf),
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
