import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../app/di.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../../domain/services/latency_stats.dart';
import '../cubit/benchmark_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/formatters.dart';
import '../widgets/latency_histogram.dart';

/// Times the model on this phone, live: nothing shown here is a stored
/// number.
class BenchmarkPage extends StatelessWidget {
  const BenchmarkPage({super.key, required this.model, this.cubit});
  final ModelInfo model;

  /// For tests; the app builds one from the service locator.
  final BenchmarkCubit? cubit;

  static Future<void> open(BuildContext context, ModelInfo model) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BenchmarkPage(model: model)),
      );

  @override
  Widget build(BuildContext context) {
    final c = cubit;
    return c != null
        ? BlocProvider.value(
            value: c,
            child: _BenchmarkView(model: model),
          )
        : BlocProvider(
            create: (_) => BenchmarkCubit(sl(), sl(), sl()),
            child: _BenchmarkView(model: model),
          );
  }
}

class _BenchmarkView extends StatefulWidget {
  const _BenchmarkView({required this.model});
  final ModelInfo model;

  @override
  State<_BenchmarkView> createState() => _BenchmarkViewState();
}

class _BenchmarkViewState extends State<_BenchmarkView> {
  late final BenchmarkCubit _cubit = context.read<BenchmarkCubit>();

  List<ModelVariant> get _variants => [
    for (final v in ModelVariant.values)
      if (widget.model.variantBytes.containsKey(v)) v,
  ];

  @override
  void dispose() {
    // Leaving the page stops the run; the cubit then reloads the variant
    // the app was using.
    _cubit.cancel();
    super.dispose();
  }

  void _start() {
    final m = context.read<ModelCubit>().state;
    final current = m is ModelReady ? m.info.variant : widget.model.variant;
    _cubit.run(variants: _variants, restore: current);
  }

  Color _color(BuildContext context, ModelVariant v) {
    final tk = AppTokens.of(context);
    return v == ModelVariant.fp32 ? tk.hematoxylin : tk.signal;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final tk = AppTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.benchmarkTitle)),
      body: SafeArea(
        child: BlocBuilder<BenchmarkCubit, BenchmarkState>(
          builder: (context, s) {
            final stats = s.stats;
            final speedup = s.speedup;
            final locale = Localizations.localeOf(context).toLanguageTag();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                FutureBuilder<int>(
                  future: _sampleCount,
                  builder: (context, snap) => Text(
                    l.benchmarkIntro(snap.data ?? s.tiles),
                    style: tt.bodyMedium,
                  ),
                ),
                const SizedBox(height: 16),
                Text(l.benchmarkRuns, style: tt.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  key: const Key('benchmark-runs'),
                  segments: [
                    for (final n in const [50, 100, 200])
                      ButtonSegment(
                        value: n,
                        label: Text(
                          NumberFormat.decimalPattern(locale).format(n),
                        ),
                      ),
                  ],
                  selected: {s.runs},
                  onSelectionChanged: s.busy
                      ? null
                      : (v) => _cubit.setRuns(v.first),
                ),
                const SizedBox(height: 16),
                if (s.busy)
                  OutlinedButton.icon(
                    key: const Key('benchmark-cancel'),
                    onPressed: _cubit.cancel,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(l.benchmarkCancel),
                  )
                else
                  FilledButton.icon(
                    key: const Key('benchmark-start'),
                    onPressed: _variants.isEmpty ? null : _start,
                    icon: const Icon(Icons.speed_rounded),
                    label: Text(
                      s.phase == BenchmarkPhase.idle
                          ? l.benchmarkStart
                          : l.benchmarkAgain,
                    ),
                  ),
                const SizedBox(height: 12),
                if (s.busy) _Progress(state: s),
                if (s.phase == BenchmarkPhase.cancelled)
                  Text(l.benchmarkCancelled, style: tt.bodyMedium),
                if (s.phase == BenchmarkPhase.failed)
                  Text(
                    l.benchmarkFailed,
                    style: tt.bodyMedium?.copyWith(color: tk.warning),
                  ),
                if (stats.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: tk.hematoxylin,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.benchmarkMeasured,
                          key: const Key('benchmark-measured'),
                          style: tt.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    l.benchmarkDevice(
                      ltr(Platform.operatingSystem),
                      Platform.numberOfProcessors,
                    ),
                    style: tt.bodySmall?.copyWith(color: tk.textMuted),
                  ),
                  const SizedBox(height: 8),
                  for (final v in _variants)
                    if (stats[v] != null)
                      _VariantCard(
                        variant: v,
                        stats: stats[v]!,
                        color: _color(context, v),
                      ),
                  if (speedup != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l.benchmarkSpeedup(
                          NumberFormat('0.00', locale).format(speedup),
                        ),
                        key: const Key('benchmark-speedup'),
                        style: tt.titleMedium,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(l.benchmarkChartTitle, style: tt.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final v in stats.keys)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 5,
                              backgroundColor: _color(context, v),
                            ),
                            const SizedBox(width: 6),
                            Text(ltr(v.name), style: tt.labelMedium),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LatencyHistogram(
                    key: const Key('benchmark-histogram'),
                    series: [
                      for (final v in stats.keys)
                        [
                          for (final d in s.samples[v]!)
                            d.inMicroseconds / 1000,
                        ],
                    ],
                    colors: [for (final v in stats.keys) _color(context, v)],
                    semanticLabel: l.benchmarkChartSemantics(
                      stats.keys.map((v) => v.name).join(', '),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.benchmarkNote,
                    style: tt.bodySmall?.copyWith(color: tk.textMuted),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  late final Future<int> _sampleCount = _cubit.sampleCount();
}

class _Progress extends StatelessWidget {
  const _Progress({required this.state});
  final BenchmarkState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final v = ltr(state.variant?.name ?? '');
    final warm = state.phase == BenchmarkPhase.warmup;
    final text = warm
        ? l.benchmarkWarmup(v)
        : l.benchmarkProgress(v, state.done, state.runs);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            key: const Key('benchmark-progress'),
            value: warm ? null : state.done / state.runs,
          ),
          const SizedBox(height: 6),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.variant,
    required this.stats,
    required this.color,
  });
  final ModelVariant variant;
  final LatencyStats stats;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    Widget metric(String label, Duration d) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: tt.labelSmall),
          Text(
            formatMs(context, d),
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return Card(
      key: Key('benchmark-${variant.name}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 6, backgroundColor: color),
                const SizedBox(width: 8),
                Text(ltr(variant.name), style: tt.titleSmall),
                const Spacer(),
                Text(l.benchmarkRunsDone(stats.count), style: tt.labelSmall),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                metric(l.benchmarkMedian, stats.median),
                metric(l.benchmarkP90, stats.p90),
                metric(l.benchmarkMin, stats.min),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
