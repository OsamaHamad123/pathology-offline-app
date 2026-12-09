import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/entities/rgb_tile.dart';
import 'formatters.dart';
import 'probability_bars.dart';
import 'quality_banner.dart';

/// The always-visible top of the result sheet: status pill and confidence,
/// the class name (or the abstention), why it abstained, and the
/// segmented probability bar.
class ResultSheetHeader extends StatelessWidget {
  const ResultSheetHeader({
    super.key,
    required this.prediction,
    required this.classes,
    this.animate = true,
  });

  final Prediction prediction;
  final List<String> classes;

  /// Count-up and bar growth on first show (off in live mode).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final t = AppTokens.of(context);
    final abstained = prediction.abstained;
    final top = className(context, classes[prediction.topIndex]);
    return Column(
      key: Key(abstained ? 'verdict-uncertain' : 'verdict-confident'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusPill(
                  label: abstained ? l.uncertainShort : l.pillConfident,
                  tone: abstained ? PillTone.uncertain : PillTone.confident,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x2),
            ConfidenceReadout(
              value: prediction.confidence,
              threshold: prediction.threshold,
              size: ReadoutSize.compact,
              showLabels: false,
              animate: animate,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x2),
        Semantics(
          header: true,
          liveRegion: !animate,
          child: Text(
            abstained ? l.verdictUncertain : top,
            style: abstained ? tt.titleLarge : tt.headlineSmall,
          ),
        ),
        if (abstained) ...[
          const SizedBox(height: AppSpace.x1),
          Text(
            whyUncertain(context, prediction, classes),
            key: const Key('why-uncertain'),
            style: tt.bodyMedium?.copyWith(color: t.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpace.x3),
        probabilityBarFor(context, prediction, classes, animate: animate),
      ],
    );
  }
}

/// "Torn between A (45%) and B (40%)" or "No class is convincing …".
String whyUncertain(
  BuildContext context,
  Prediction prediction,
  List<String> classes,
) {
  final l = context.l10n;
  final r = prediction.ranking;
  String name(int i) => className(context, classes[i]);
  String pct(int i) => formatPercent(context, prediction.probabilities[i]);
  return prediction.isCloseCall
      ? l.whyTorn(name(r[0]), pct(r[0]), name(r[1]), pct(r[1]))
      : l.whyWeak(name(r[0]), pct(r[0]));
}

/// Everything in the result sheet: the header (peek), the top three
/// classes and the actions (half), then the other classes, quality notes,
/// timings, input details and the disclaimer (full).
class ResultSheetBody extends StatelessWidget {
  const ResultSheetBody({
    super.key,
    required this.prediction,
    required this.classes,
    this.tile,
    this.meta,
    this.onShare,
    this.onCompare,
    this.onHowItWorks,
  });

  final Prediction prediction;
  final List<String> classes;

  /// The input, checked for quality problems.
  final RgbTile? tile;

  /// "64×64 · Sample · 9 Dec 2026 10:30".
  final String? meta;
  final VoidCallback? onShare;

  /// Opens the atlas on the given classes (the top two when abstaining).
  final void Function(List<String> classes)? onCompare;
  final VoidCallback? onHowItWorks;

  static const topN = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final t = AppTokens.of(context);
    final p = prediction;
    final abstained = p.abstained;
    final top = className(context, classes[p.topIndex]);
    final tile = this.tile;
    final compare = onCompare;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.viewerGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ResultSheetHeader(prediction: p, classes: classes),
          const SizedBox(height: AppSpace.x5),
          if (tile != null)
            QualityBanner(
              tile: tile,
              modelSaysBackground: classes[p.topIndex] == 'background',
            ),
          ProbabilityBars(
            prediction: p,
            classes: classes,
            limit: topN,
            showBar: false,
          ),
          if (onShare != null || compare != null) ...[
            const SizedBox(height: AppSpace.x4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (onShare != null)
                  PrimaryButton(
                    label: l.reportShare,
                    icon: Icons.ios_share_rounded,
                    onPressed: onShare,
                    buttonKey: const Key('share-report'),
                  ),
                if (onShare != null && compare != null)
                  const SizedBox(height: AppSpace.x2),
                if (compare != null)
                  SecondaryButton(
                    label: abstained ? l.compareInAtlas : l.openAtlas(top),
                    icon: Icons.menu_book_outlined,
                    buttonKey: const Key('compare-atlas'),
                    onPressed: () => compare([
                      for (final i in p.ranking.take(abstained ? 2 : 1))
                        classes[i],
                    ]),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.x6),
          Divider(color: ViewerColors.hairline),
          const SizedBox(height: AppSpace.x3),
          Text(
            l.probabilities,
            style: tt.labelLarge?.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: AppSpace.x1),
          ProbabilityBars(
            prediction: p,
            classes: classes,
            skip: topN,
            showBar: false,
          ),
          const SizedBox(height: AppSpace.x5),
          MetricGrid(
            children: [
              MetricTile(
                size: MetricSize.compact,
                label: l.latencyInference,
                value: formatMs(context, p.inferenceTime),
              ),
              MetricTile(
                size: MetricSize.compact,
                label: l.latencyTotal,
                value: formatMs(context, p.totalTime),
              ),
              MetricTile(
                size: MetricSize.compact,
                label: l.variantLabel,
                value: '${p.variant.name} · v${p.modelVersion}',
              ),
            ],
          ),
          if (meta != null) ...[
            const SizedBox(height: AppSpace.x4),
            Text(
              meta!,
              style: AppType.monoCaption.copyWith(color: t.textMuted),
            ),
          ],
          const SizedBox(height: AppSpace.x5),
          const Disclaimer(variant: DisclaimerVariant.inline),
          if (onHowItWorks != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TertiaryButton(
                label: l.howLink,
                icon: Icons.route_outlined,
                onPressed: onHowItWorks,
                buttonKey: const Key('open-how-it-works'),
              ),
            ),
        ],
      ),
    );
  }
}
