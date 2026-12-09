import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../domain/entities/pipeline_trace.dart';
import 'class_colors.dart';
import 'formatters.dart';

/// A feature-map stack drawn as offset slabs: the square's side follows the
/// spatial size, the number of slabs the channel count (log scale).
class TensorGlyphPainter extends CustomPainter {
  TensorGlyphPainter({
    required this.spatial,
    required this.maxSpatial,
    required this.channels,
    required this.fill,
    required this.edge,
    this.flat = false,
  });

  final int spatial, maxSpatial, channels;
  final Color fill, edge;

  /// A vector (after pooling): drawn as a thin bar.
  final bool flat;

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fillPaint = Paint()..color = fill;
    if (flat) {
      final h = math.min(size.height, 6 + 3.0 * math.log(channels) / math.ln2);
      final r = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: 8,
        height: h,
      );
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, edgePaint);
      return;
    }
    final slabs = math.max(1, (math.log(channels) / math.ln2).round() - 1);
    const step = 2.5;
    final room = math.min(size.width, size.height) - step * (slabs - 1);
    final side = math.max(6.0, room * math.sqrt(spatial / maxSpatial));
    final total = side + step * (slabs - 1);
    final origin = Offset((size.width - total) / 2, (size.height - total) / 2);
    for (var i = slabs - 1; i >= 0; i--) {
      final r =
          (origin + Offset(step * i, step * (slabs - 1 - i))) &
          Size(side, side);
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, edgePaint);
    }
  }

  @override
  bool shouldRepaint(TensorGlyphPainter old) =>
      old.spatial != spatial ||
      old.channels != channels ||
      old.fill != fill ||
      old.flat != flat;
}

/// The SmallCNN as a top-to-bottom schematic, one row per stage, with the
/// tensor shape each stage produces. Vertical, so it reads the same in
/// both directions and fits narrow screens at large text sizes.
class CnnSchematic extends StatelessWidget {
  const CnnSchematic({
    super.key,
    required this.inputSize,
    required this.classes,
    required this.camSize,
  });

  final int inputSize, classes;
  final int? camSize;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final sizes = SmallCnnPlan.sizes(inputSize);
    final ch = SmallCnnPlan.blockChannels;
    String shape(List<int> d) => ltr(d.join(' × '));
    final rows = <(String, String, int, int, bool)>[
      (l.howLayerInput, shape([3, inputSize, inputSize]), inputSize, 3, false),
      for (var i = 0; i < ch.length; i++)
        (
          l.howLayerBlock(i + 1),
          shape([ch[i], sizes[i], sizes[i]]),
          sizes[i],
          ch[i],
          false,
        ),
      (l.howLayerPool, shape([ch.last]), 1, ch.last, true),
      (l.howLayerLinear, shape([classes]), 1, classes, true),
    ];
    Widget row((String, String, int, int, bool) r, {bool branch = false}) {
      final (title, dims, spatial, channels, flat) = r;
      return Semantics(
        label: '$title, $dims',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 48,
                child: CustomPaint(
                  painter: TensorGlyphPainter(
                    spatial: spatial,
                    maxSpatial: inputSize,
                    channels: channels,
                    fill: branch ? cs.tertiaryContainer : cs.primaryContainer,
                    edge: branch ? cs.tertiary : cs.primary,
                    flat: flat,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.bodyMedium),
                    Text(
                      dims,
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final arrow = Padding(
      padding: const EdgeInsetsDirectional.only(start: 20),
      child: Icon(
        Icons.arrow_downward_rounded,
        size: 16,
        color: cs.onSurfaceVariant,
      ),
    );
    return Column(
      key: const Key('cnn-schematic'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) arrow,
          row(rows[i]),
        ],
        if (camSize case final n?) ...[
          const Divider(height: 20),
          row((
            l.howLayerCam,
            shape([classes, n, n]),
            n,
            classes,
            false,
          ), branch: true),
        ],
      ],
    );
  }
}

/// One horizontal bar per class for the raw logits, from a zero line, so
/// negative and positive scores read at a glance. Highest first.
class LogitBars extends StatelessWidget {
  const LogitBars({super.key, required this.logits, required this.classes});

  final List<double> logits;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final f = NumberFormat('+0.00;−0.00', locale);
    final order = List<int>.generate(logits.length, (i) => i)
      ..sort((a, b) => logits[b].compareTo(logits[a]));
    final maxAbs = logits.map((v) => v.abs()).fold<double>(1e-9, math.max);
    return Column(
      key: const Key('logit-bars'),
      children: [
        for (final i in order)
          Semantics(
            label: '${className(context, classes[i])}: ${f.format(logits[i])}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      className(context, classes[i]),
                      style: tt.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: SizedBox(
                      height: 12,
                      child: CustomPaint(
                        painter: _DivergingBarPainter(
                          value: logits[i] / maxAbs,
                          positive: classColor(classes[i]),
                          negative: cs.outline,
                          axis: cs.onSurfaceVariant,
                          rtl: Directionality.of(context) == TextDirection.rtl,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 52,
                    child: Text(
                      ltr(f.format(logits[i])),
                      textAlign: TextAlign.end,
                      style: tt.labelMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DivergingBarPainter extends CustomPainter {
  _DivergingBarPainter({
    required this.value,
    required this.positive,
    required this.negative,
    required this.axis,
    required this.rtl,
  });

  /// -1..1, scaled by the largest |logit|.
  final double value;
  final Color positive, negative, axis;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    // In right-to-left layouts "more" grows toward the start (left).
    final dir = rtl ? -1.0 : 1.0;
    final end = mid + dir * value.clamp(-1.0, 1.0) * mid;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          math.min(mid, end),
          1,
          math.max(mid, end),
          size.height - 1,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = value >= 0 ? positive : negative,
    );
    canvas.drawLine(
      Offset(mid, 0),
      Offset(mid, size.height),
      Paint()
        ..color = axis
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_DivergingBarPainter old) =>
      old.value != value || old.rtl != rtl || old.positive != positive;
}

/// Top classes with two bars each: softmax without and with temperature.
class TemperatureComparison extends StatelessWidget {
  const TemperatureComparison({
    super.key,
    required this.trace,
    required this.classes,
    this.top = 3,
  });

  final PipelineTrace trace;
  final List<String> classes;
  final int top;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final t = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(trace.temperature);
    Widget bar(double v, Color c, String label) => Semantics(
      label: '$label: ${formatPercent(context, v)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 56,
              child: Text(
                formatPercent(context, v),
                textAlign: TextAlign.end,
                style: tt.labelMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final withT = l.howWithT(ltr(t));
    return Column(
      key: const Key('temperature-comparison'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _Key(color: cs.outline, text: l.howWithoutT),
            _Key(color: cs.primary, text: withT),
          ],
        ),
        const SizedBox(height: 8),
        for (final i in trace.ranking.take(top)) ...[
          Text(className(context, classes[i]), style: tt.bodyMedium),
          bar(trace.plainProbabilities[i], cs.outline, l.howWithoutT),
          bar(trace.probabilities[i], cs.primary, withT),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.labelSmall),
      ),
    ],
  );
}
