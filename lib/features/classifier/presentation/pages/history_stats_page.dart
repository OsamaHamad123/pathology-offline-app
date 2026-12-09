import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
    final cs = Theme.of(context).colorScheme;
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

    Widget stat(String label, String value) => Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(label, style: tt.bodySmall),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.statsTitle)),
      body: SafeArea(
        child: ListView(
          key: const Key('stats-list'),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                stat(l.statsTotal, '$total'),
                stat(
                  l.statsAnswered,
                  formatPercent(
                    context,
                    total == 0 ? 0 : 1 - uncertain / total,
                  ),
                ),
                stat(
                  l.statsMeanConfidence,
                  formatPercent(context, total == 0 ? 0 : confSum / total),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l.statsByClass, style: tt.titleMedium),
            const SizedBox(height: 8),
            for (final MapEntry(key: c, value: n) in sorted)
              if (c < classes.length)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(className(context, classes[c])),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: n / maxCount,
                            minHeight: 12,
                            color: classColor(classes[c]),
                            backgroundColor: cs.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('$n'),
                    ],
                  ),
                ),
            if (uncertain > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(l.statsUncertain(uncertain)),
              ),
            const SizedBox(height: 16),
            Text(
              l.statsNote,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
