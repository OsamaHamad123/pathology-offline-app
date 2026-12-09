import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/design/design.dart';
import '../../domain/entities/atlas_entry.dart';
import '../cubit/atlas_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/formatters.dart';

/// The nine tissue classes, with real example tiles and how the shipped model
/// does on each. With [focus], shows only those classes (side-by-side compare).
class AtlasPage extends StatelessWidget {
  const AtlasPage({super.key, this.focus, this.standalone = false});

  final List<String>? focus;

  /// Pushed as its own route (has a back button) rather than a tab.
  final bool standalone;

  static Future<void> open(BuildContext context, List<String> focus) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AtlasPage(focus: focus, standalone: true),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final body = BlocBuilder<AtlasCubit, List<AtlasEntry>?>(
      builder: (context, all) {
        if (all == null) {
          return EmptyState(title: l.working, variant: EmptyVariant.loading);
        }
        final entries = focus == null
            ? all
            : [for (final f in focus!) ...all.where((e) => e.name == f)];
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.x2,
            AppSpace.gutter,
            AppSpace.x8,
          ),
          children: [
            Text(
              focus == null ? l.atlasIntro : l.atlasCompareIntro,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppTokens.of(context).textSecondary),
            ),
            const SizedBox(height: AppSpace.x4),
            for (final e in entries) _AtlasCard(entry: e),
          ],
        );
      },
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(focus == null ? l.atlasTitle : l.atlasCompareTitle),
        automaticallyImplyLeading: standalone,
      ),
      body: SafeArea(child: body),
    );
  }
}

class _AtlasCard extends StatelessWidget {
  const _AtlasCard({required this.entry});
  final AtlasEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final e = entry;
    return Padding(
      key: Key('atlas-${e.name}'),
      padding: const EdgeInsets.only(bottom: AppSpace.stack),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClassSwatch(color: classColor(e.name), size: 14),
                const SizedBox(width: AppSpace.x2 + 2),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      className(context, e.name),
                      style: tt.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              classInfo(context, e.name),
              style: tt.bodyMedium?.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: AppSpace.x3),
            Row(
              children: [
                for (final (i, a) in e.examples.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpace.x2),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image.asset(
                          a,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.none,
                          semanticLabel: l.atlasExample(
                            className(context, e.name),
                            i + 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.x3),
            MetricGrid(
              children: [
                MetricTile(
                  size: MetricSize.compact,
                  label: l.atlasRecallLabel,
                  value: formatPercent(context, e.testRecall),
                ),
                MetricTile(
                  size: MetricSize.compact,
                  label: l.atlasTestTiles,
                  value: formatCount(e.testTiles),
                ),
              ],
            ),
            if (e.confusedRate > 0) ...[
              const SizedBox(height: AppSpace.x2),
              Text(
                l.atlasConfused(
                  className(context, e.confusedWith),
                  formatPercent(context, e.confusedRate),
                ),
                style: tt.bodySmall?.copyWith(color: t.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
