import 'package:flutter/material.dart';

import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/tile_quality.dart';
import 'formatters.dart';

/// Shown above a result when the tile itself looks wrong. It warns; it never
/// hides the result.
class QualityBanner extends StatelessWidget {
  const QualityBanner({
    super.key,
    required this.tile,
    this.modelSaysBackground = false,
  });
  final RgbTile tile;
  final bool modelSaysBackground;

  @override
  Widget build(BuildContext context) {
    final issues = TileQuality.check(tile, background: modelSaysBackground);
    if (issues.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final severe =
        issues.contains(QualityIssue.notHe) ||
        issues.contains(QualityIssue.grayscale);
    String text(QualityIssue i) => switch (i) {
      QualityIssue.notHe => l.qualityNotHe,
      QualityIssue.grayscale => l.qualityGrayscale,
      QualityIssue.blurry => l.qualityBlurry,
      QualityIssue.tooDark => l.qualityDark,
      QualityIssue.washedOut => l.qualityWashedOut,
    };
    final bg = severe ? cs.errorContainer : cs.secondaryContainer;
    final fg = severe ? cs.onErrorContainer : cs.onSecondaryContainer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: Key(severe ? 'quality-severe' : 'quality-warning'),
        color: bg,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                severe
                    ? Icons.report_gmailerrorred_rounded
                    : Icons.tune_rounded,
                color: fg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      severe ? l.qualitySevereTitle : l.qualityTitle,
                      style: tt.titleSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final i in issues)
                      Text(
                        '• ${text(i)}',
                        style: tt.bodySmall?.copyWith(color: fg),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
