import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
          return const Center(child: CircularProgressIndicator());
        }
        final entries = focus == null
            ? all
            : [for (final f in focus!) ...all.where((e) => e.name == f)];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              focus == null ? l.atlasIntro : l.atlasCompareIntro,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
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
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final e = entry;
    return Card(
      key: Key('atlas-${e.name}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 7, backgroundColor: classColor(e.name)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    className(context, e.name),
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(classInfo(context, e.name), style: tt.bodyMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, a) in e.examples.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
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
            const SizedBox(height: 12),
            Text(
              l.atlasRecall(formatPercent(context, e.testRecall), e.testTiles),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (e.confusedRate > 0)
              Text(
                l.atlasConfused(
                  className(context, e.confusedWith),
                  formatPercent(context, e.confusedRate),
                ),
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}
