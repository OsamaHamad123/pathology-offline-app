import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/tile_quality.dart';
import '../../../../l10n/app_localizations.dart';
import 'formatters.dart';

/// One sentence per problem, for the note and the PDF report.
String qualityText(AppLocalizations l, QualityIssue i) => switch (i) {
  QualityIssue.notHe => l.qualityNotHe,
  QualityIssue.grayscale => l.qualityGrayscale,
  QualityIssue.blurry => l.qualityBlurry,
  QualityIssue.tooDark => l.qualityDark,
  QualityIssue.washedOut => l.qualityWashedOut,
};

/// Severe issues mean the picture is probably not H&E tissue at all.
bool isSevereQuality(List<QualityIssue> issues) =>
    issues.contains(QualityIssue.notHe) ||
    issues.contains(QualityIssue.grayscale);

/// A warning [StatusNote] when the tile itself looks wrong. It warns; it
/// never hides the result.
class QualityBanner extends StatelessWidget {
  const QualityBanner({
    super.key,
    required this.tile,
    this.modelSaysBackground = false,
    this.padding = const EdgeInsets.only(bottom: AppSpace.x3),
  });
  final RgbTile tile;
  final bool modelSaysBackground;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final issues = TileQuality.check(tile, background: modelSaysBackground);
    if (issues.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final severe = isSevereQuality(issues);
    return Padding(
      padding: padding,
      child: StatusNote(
        key: Key(severe ? 'quality-severe' : 'quality-warning'),
        title: severe ? l.qualitySevereTitle : l.qualityTitle,
        lines: [for (final i in issues) qualityText(l, i)],
        icon: severe ? Icons.report_gmailerrorred_rounded : null,
      ),
    );
  }
}
