import 'package:flutter/material.dart';

import '../../domain/entities/prediction.dart';
import 'class_colors.dart';
import 'formatters.dart';

/// All class probabilities, highest first, with the abstain threshold drawn
/// as a vertical line so the decision is visible, not just stated.
class ProbabilityBars extends StatelessWidget {
  const ProbabilityBars({
    super.key,
    required this.prediction,
    required this.classes,
    this.limit,
  });

  final Prediction prediction;
  final List<String> classes;

  /// Show only the top [limit] classes; null shows all.
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final top = prediction.topIndex;
    return Column(
      children: [
        for (final i in prediction.ranking.take(limit ?? classes.length))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Semantics(
              label:
                  '${className(context, classes[i])}: '
                  '${formatPercent(context, prediction.probabilities[i])}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: classColor(classes[i]),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          className(context, classes[i]),
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: i == top
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      Text(
                        formatPercent(context, prediction.probabilities[i]),
                        style: tt.bodyMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _Bar(
                    value: prediction.probabilities[i],
                    threshold: prediction.threshold,
                    color: i == top
                        ? (prediction.abstained ? cs.tertiary : cs.primary)
                        : cs.outline,
                    track: cs.surfaceContainerHighest,
                    marker: cs.onSurface,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.value,
    required this.threshold,
    required this.color,
    required this.track,
    required this.marker,
  });

  final double value, threshold;
  final Color color, track, marker;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final markerPos = w * threshold.clamp(0, 1);
        return SizedBox(
          height: 10,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: value.clamp(0, 1)),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Container(
                    width: w * v,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: rtl ? null : markerPos - 1,
                right: rtl ? markerPos - 1 : null,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  color: marker.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
