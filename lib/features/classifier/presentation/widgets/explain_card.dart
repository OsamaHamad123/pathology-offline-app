import 'package:flutter/material.dart';

import '../../domain/entities/prediction.dart';
import '../../domain/entities/rgb_tile.dart';
import 'cam_overlay.dart';
import 'class_colors.dart';
import 'formatters.dart';

/// "Where did the evidence come from?": the tile with its class activation
/// map, for the top class (and the runner-up when the model abstained).
class ExplainCard extends StatefulWidget {
  const ExplainCard({
    super.key,
    required this.tile,
    required this.prediction,
    required this.classes,
    this.heroTag,
  });

  final RgbTile tile;
  final Prediction prediction;
  final List<String> classes;
  final Object? heroTag;

  @override
  State<ExplainCard> createState() => _ExplainCardState();
}

class _ExplainCardState extends State<ExplainCard> {
  bool _show = true;
  late int _class = widget.prediction.topIndex;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = widget.prediction;
    final cam = p.cam;
    final choices = p.abstained ? p.ranking.take(2).toList() : [p.topIndex];
    final name = className(context, widget.classes[_class]);
    Widget image = CamTile(
      tile: widget.tile,
      cam: cam,
      classIndex: _class,
      showMap: _show && cam != null,
      size: 240,
      semanticLabel: cam == null ? l.inputTile : l.explainSemantics(name),
    );
    if (widget.heroTag case final tag?) image = Hero(tag: tag, child: image);

    return Card(
      key: const Key('explain-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.explainTitle, style: tt.titleMedium)),
                if (cam != null)
                  Switch(
                    key: const Key('explain-toggle'),
                    value: _show,
                    onChanged: (v) => setState(() => _show = v),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Center(child: image),
            if (cam != null) ...[
              const SizedBox(height: 12),
              if (choices.length > 1)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in choices)
                      ChoiceChip(
                        key: Key('explain-class-$c'),
                        avatar: CircleAvatar(
                          backgroundColor: classColor(widget.classes[c]),
                          radius: 6,
                        ),
                        label: Text(
                          '${className(context, widget.classes[c])} · '
                          '${formatPercent(context, p.probabilities[c])}',
                        ),
                        selected: _class == c,
                        onSelected: (_) => setState(() => _class = c),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              HeatLegend(weak: l.heatWeak, strong: l.heatStrong),
              const SizedBox(height: 8),
              Text(
                l.explainBody(name),
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ] else
              Text(
                l.explainUnavailable,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}
