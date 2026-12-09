import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/prediction.dart';
import 'class_colors.dart';
import 'formatters.dart';

/// The ranked class probabilities as one segmented bar (threshold tick in
/// eosin) for [prediction].
ProbabilityBar probabilityBarFor(
  BuildContext context,
  Prediction prediction,
  List<String> classes, {
  bool animate = true,
}) => ProbabilityBar(
  animate: animate,
  threshold: prediction.threshold,
  thresholdLabel:
      '${context.l10n.thresholdMarker} '
      '${formatPercent(context, prediction.threshold)}',
  segments: [
    for (final i in prediction.ranking)
      if (i < classes.length)
        ProbabilitySegment(
          value: prediction.probabilities[i],
          color: classColor(classes[i]),
          label: className(context, classes[i]),
          valueText: formatPercent(context, prediction.probabilities[i]),
        ),
  ],
);

/// Class probabilities, highest first: the segmented bar (optional) and one
/// row per class with its swatch and value.
class ProbabilityBars extends StatelessWidget {
  const ProbabilityBars({
    super.key,
    required this.prediction,
    required this.classes,
    this.limit,
    this.skip = 0,
    this.showBar = true,
    this.animate = true,
  });

  final Prediction prediction;
  final List<String> classes;

  /// Show only [limit] rows; null shows all.
  final int? limit;

  /// Rows to leave out at the top (already shown elsewhere).
  final int skip;
  final bool showBar;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final top = prediction.topIndex;
    final rows = prediction.ranking
        .skip(skip)
        .take(limit ?? classes.length)
        .where((i) => i < classes.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBar) ...[
          probabilityBarFor(context, prediction, classes, animate: animate),
          const SizedBox(height: AppSpace.x3),
        ],
        for (final i in rows)
          ProbabilityRow(
            color: classColor(classes[i]),
            label: className(context, classes[i]),
            valueText: formatPercent(context, prediction.probabilities[i]),
            top: i == top,
          ),
      ],
    );
  }
}
