import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../app/di.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/pipeline_trace.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/entities/rgb_tile.dart';
import '../cubit/how_it_works_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/cam_overlay.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/pipeline_visuals.dart';
import '../widgets/probability_bars.dart';
import '../widgets/risk_coverage_chart.dart';
import '../widgets/tile_image.dart';

/// A step-by-step walkthrough of one real tile through the whole pipeline,
/// with the actual intermediates computed on the phone, and a threshold
/// explorer built on the measured test-set curve.
class HowItWorksPage extends StatelessWidget {
  const HowItWorksPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const HowItWorksPage()));

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            HowItWorksCubit(loadMosaic: sl(), extractTile: sl(), trace: sl()),
      ),
      BlocProvider(create: (_) => ModelCardCubit(sl())..load()),
    ],
    child: const _HowView(),
  );
}

class _HowView extends StatefulWidget {
  const _HowView();

  @override
  State<_HowView> createState() => _HowViewState();
}

class _HowViewState extends State<_HowView> {
  @override
  void initState() {
    super.initState();
    if (context.read<ModelCubit>().state case ModelReady(:final info)) {
      context.read<HowItWorksCubit>().start(info);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocListener<ModelCubit, ModelState>(
      // Also follows a switch between fp32 and int8.
      listener: (context, s) {
        if (s is ModelReady) context.read<HowItWorksCubit>().start(s.info);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.howTitle)),
        body: SafeArea(
          child: BlocBuilder<ModelCubit, ModelState>(
            builder: (context, model) => switch (model) {
              ModelReady(:final info) => _Walkthrough(info: info),
              ModelFailed() => _Message(l.howFailed),
              ModelLoading() => _Message(l.howModelLoading, busy: true),
            },
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.busy = false});
  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
          ],
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _Walkthrough extends StatelessWidget {
  const _Walkthrough({required this.info});
  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<HowItWorksCubit, HowState>(
      builder: (context, s) {
        final steps = switch (s) {
          HowReady() => _steps(context, s),
          HowFailed() => [_Message(l.howFailed)],
          HowLoading() => [
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        };
        return ListView(
          key: const Key('how-list'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            const DisclaimerBanner(),
            const SizedBox(height: 12),
            Text(l.howIntro, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            ...steps,
            const _TradeoffCard(),
          ],
        );
      },
    );
  }

  List<Widget> _steps(BuildContext context, HowReady s) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final trace = s.trace;
    final classes = info.classes;
    final size = info.inputSize;
    final dec = NumberFormat('0.00', locale);
    final tFmt = NumberFormat.decimalPattern(locale).format(trace.temperature);
    final top = trace.topIndex;
    final mosaic = s.mosaic;
    var n = 0;
    _Step step(String title, List<Widget> children, {Key? key}) =>
        _Step(key: key, number: ++n, title: title, children: children);

    final (lo, hi) = trace.inputRange;
    final prediction = Prediction(
      probabilities: trace.probabilities,
      threshold: trace.threshold,
      inferenceTime: Duration.zero,
      totalTime: Duration.zero,
      variant: info.variant,
      modelVersion: info.version,
    );
    final ranking = trace.ranking;
    final camClasses = trace.abstained ? ranking.take(2) : [top];

    return [
      step(l.howStepPhoto, key: const Key('how-step-photo'), [
        Text(
          l.howStepPhotoBody(
            mosaic.grid * mosaic.grid,
            mosaic.grid,
            mosaic.image.width,
            mosaic.image.height,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: _MosaicPicker(
            state: s,
            classes: classes,
            onSelect: (i) => context.read<HowItWorksCubit>().select(i),
          ),
        ),
      ]),
      step(l.howStepCrop, [
        _TileRow(
          tile: s.tile,
          size: 96,
          children: [
            Text(l.howStepCropBody(s.cropPixels)),
            const SizedBox(height: 6),
            Text(
              l.howTrueLabel(className(context, classes[s.trueLabel])),
              key: const Key('how-true-label'),
              style: tt.labelLarge,
            ),
          ],
        ),
      ]),
      step(l.howStepResize(size), [
        _TileRow(
          tile: s.tile,
          size: 128,
          children: [Text(l.howStepResizeBody(size))],
        ),
      ]),
      step(l.howStepNormalise, [
        Text(l.howStepNormaliseBody),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (c, name) in [
              (0, l.howChannelRed),
              (1, l.howChannelGreen),
              (2, l.howChannelBlue),
            ])
              Semantics(
                label: l.howChannelSemantics(name),
                image: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TileImage(
                      tile: channelAsGrey(trace.channel(c), trace.inputSize),
                      size: 84,
                      radius: 8,
                    ),
                    const SizedBox(height: 4),
                    ExcludeSemantics(child: Text(name, style: tt.labelMedium)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.howNormaliseRange(
            ltr(NumberFormat('+0.000;−0.000', locale).format(lo)),
            ltr(NumberFormat('+0.000;−0.000', locale).format(hi)),
          ),
          key: const Key('how-input-range'),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ]),
      step(l.howStepCnn, [
        Text(
          l.howStepCnnBody(
            NumberFormat.decimalPattern(locale).format(info.parameters),
          ),
        ),
        const SizedBox(height: 12),
        CnnSchematic(
          inputSize: size,
          classes: classes.length,
          camSize: trace.cam?.size,
        ),
      ]),
      step(l.howStepLogits, [
        Text(l.howStepLogitsBody),
        const SizedBox(height: 12),
        LogitBars(logits: trace.logits, classes: classes),
      ]),
      step(l.howStepTemperature, [
        Text(l.howStepTemperatureBody(ltr(tFmt))),
        const SizedBox(height: 8),
        for (final i in ranking.take(3))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              '${className(context, classes[i])}: ${ltr('${dec.format(trace.logits[i])} / $tFmt = ${dec.format(trace.logits[i] / trace.temperature)}')}',
              style: tt.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ]),
      step(l.howStepSoftmax, [
        Text(l.howStepSoftmaxBody),
        const SizedBox(height: 12),
        TemperatureComparison(trace: trace, classes: classes),
      ]),
      step(l.howStepThreshold, key: const Key('how-step-threshold'), [
        Text(l.howStepThresholdBody(formatPercent(context, trace.threshold))),
        const SizedBox(height: 8),
        ProbabilityBars(prediction: prediction, classes: classes, limit: 3),
        const SizedBox(height: 8),
        _Verdict(trace: trace, classes: classes),
      ]),
      if (trace.cam case final cam?)
        step(l.howStepEvidence, [
          Text(l.howStepEvidenceBody(cam.size)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final c in camClasses)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CamTile(
                      tile: s.tile,
                      cam: cam,
                      classIndex: c,
                      showMap: true,
                      size: 132,
                      semanticLabel: l.explainSemantics(
                        className(context, classes[c]),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(className(context, classes[c]), style: tt.labelMedium),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          HeatLegend(weak: l.heatWeak, strong: l.heatStrong),
        ]),
    ];
  }
}

/// A channel of the NCHW tensor (values -0.5..0.5) shown as a grey tile.
RgbTile channelAsGrey(Float32List values, int size) {
  final rgb = Uint8List(size * size * 3);
  for (var i = 0; i < size * size; i++) {
    final g = ((values[i] + 0.5) * 255).round().clamp(0, 255);
    rgb[3 * i] = g;
    rgb[3 * i + 1] = g;
    rgb[3 * i + 2] = g;
  }
  return RgbTile(size: size, rgb: rgb);
}

class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.number,
    required this.title,
    required this.children,
  });
  final int number;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: cs.primary,
                    child: Text(
                      NumberFormat.decimalPattern(locale).format(number),
                      style: tt.labelLarge?.copyWith(color: cs.onPrimary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(title, style: tt.titleMedium)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow({
    required this.tile,
    required this.size,
    required this.children,
  });
  final RgbTile tile;
  final double size;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    runSpacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      TileImage(tile: tile, size: size),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ],
  );
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.trace, required this.classes});
  final PipelineTrace trace;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final p = formatPercent(context, trace.confidence);
    final abstained = trace.abstained;
    return Container(
      key: Key(abstained ? 'how-abstain' : 'how-answer'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: abstained ? cs.tertiaryContainer : cs.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            abstained ? Icons.help_outline_rounded : Icons.check_circle_outline,
            color: abstained ? cs.onTertiaryContainer : cs.onPrimaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              abstained
                  ? l.howAbstain(p)
                  : l.howAnswer(className(context, classes[trace.topIndex]), p),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// The demo mosaic with a frame on the followed tile; every tile can be
/// tapped (and reached by a screen reader) to follow it instead.
class _MosaicPicker extends StatelessWidget {
  const _MosaicPicker({
    required this.state,
    required this.classes,
    required this.onSelect,
  });
  final HowReady state;
  final List<String> classes;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final g = state.mosaic.grid;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          // The photo is not mirrored in right-to-left layouts, so neither
          // is the grid of tap targets on top of it.
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  state.mosaic.image.bytes,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
                GridView.count(
                  crossAxisCount: g,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < g * g; i++)
                      Semantics(
                        button: true,
                        selected: i == state.cell,
                        label: l.howCellSemantics(
                          i + 1,
                          g * g,
                          className(context, classes[state.mosaic.labels[i]]),
                        ),
                        excludeSemantics: true,
                        child: GestureDetector(
                          key: Key('how-cell-$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              border: i == state.cell
                                  ? Border.all(color: cs.primary, width: 3)
                                  : Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.25,
                                      ),
                                      width: 0.5,
                                    ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TradeoffCard extends StatelessWidget {
  const _TradeoffCard();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return BlocBuilder<ModelCardCubit, ModelCardState>(
      builder: (context, s) => Card(
        key: const Key('how-tradeoff'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(l.howTradeoffTitle, style: tt.titleMedium),
              ),
              const SizedBox(height: 8),
              switch (s) {
                ModelCardLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                ModelCardFailed() => Text(l.cardFailed),
                ModelCardReady(:final data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.howTradeoffBody(
                        NumberFormat.decimalPattern(locale)
                            .format(data.curve.testTiles),
                        data.curve.variant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    RiskCoverageExplorer(curve: data.curve),
                    const SizedBox(height: 8),
                    Text(l.howTradeoffNote, style: tt.bodySmall),
                  ],
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
