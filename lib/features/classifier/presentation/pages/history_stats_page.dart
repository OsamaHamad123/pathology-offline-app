import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/design/design.dart';
import '../cubit/history_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/formatters.dart';

/// Simple counts over the saved results: how often the model answered, and
/// which classes it named. These describe what was photographed, not the
/// model's accuracy (there are no true labels for user photos).
class HistoryStatsPage extends StatelessWidget {
  const HistoryStatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final t = AppTokens.of(context);
    final entries = context.watch<HistoryCubit>().state.entries;
    final model = context.watch<ModelCubit>().state;
    final classes = model is ModelReady ? model.info.classes : const <String>[];
    final total = entries.length;
    final uncertain = entries.where((e) => e.prediction.abstained).length;
    final counts = <int, int>{};
    var confSum = 0.0;
    for (final e in entries) {
      confSum += e.prediction.confidence;
      if (!e.prediction.abstained) {
        counts.update(e.prediction.topIndex, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final maxCount = counts.values.fold<int>(1, (a, b) => a > b ? a : b);
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: Text(l.statsTitle)),
      body: SafeArea(
        child: ListView(
          key: const Key('stats-list'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.x2,
            AppSpace.gutter,
            AppSpace.x8,
          ),
          children: [
            MetricGrid(
              children: [
                MetricTile(label: l.statsTotal, value: formatCount(total)),
                MetricTile(
                  label: l.statsAnswered,
                  value: formatPercent(
                    context,
                    total == 0 ? 0 : 1 - uncertain / total,
                  ),
                ),
                MetricTile(
                  label: l.statsMeanConfidence,
                  value: formatPercent(
                    context,
                    total == 0 ? 0 : confSum / total,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.x4),
            SectionCard(
              title: l.statsByClass,
              child: Column(
                children: [
                  for (final MapEntry(key: c, value: n) in sorted)
                    if (c < classes.length)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.x2,
                        ),
                        child: Row(
                          children: [
                            ClassSwatch(color: classColor(classes[c])),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              flex: 5,
                              child: Text(
                                className(context, classes[c]),
                                style: tt.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              flex: 4,
                              child: _Bar(
                                value: n / maxCount,
                                color: classColor(classes[c]),
                                track: t.surfaceSunken,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x3),
                            Text('$n', style: AppType.monoBody),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            if (uncertain > 0) ...[
              const SizedBox(height: AppSpace.x4),
              StatusNote(
                title: l.statsUncertain(uncertain),
                verdict: Verdict.uncertain,
              ),
            ],
            const SizedBox(height: AppSpace.x4),
            Text(
              l.statsNote,
              style: tt.bodySmall?.copyWith(color: t.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 6 px class-colour bar on a sunken track.
class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color, required this.track});
  final double value;
  final Color color, track;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: SizedBox(
      height: 6,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: track)),
          Positioned.fill(
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: color),
            ),
          ),
        ],
      ),
    ),
  );
}
