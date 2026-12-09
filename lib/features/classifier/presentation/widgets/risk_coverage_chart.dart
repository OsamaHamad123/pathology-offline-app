import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

import 'package:intl/intl.dart' hide TextDirection;

import '../../domain/entities/model_card.dart';
import 'formatters.dart';

/// Coverage (x) against selective accuracy (y), one measured point per
/// threshold, with the shipped threshold marked and the chosen one
/// highlighted. The axes always run left to right, like any plot, also in
/// right-to-left languages.
class RiskCoveragePainter extends CustomPainter {
  RiskCoveragePainter({
    required this.curve,
    required this.selected,
    required this.line,
    required this.grid,
    required this.marker,
    required this.shippedColor,
    required this.labelStyle,
    required this.percent,
  });

  final RiskCoverageCurve curve;
  final int selected;
  final Color line, grid, marker, shippedColor;
  final TextStyle labelStyle;
  final String Function(double) percent;

  static const _padLeft = 44.0, _padBottom = 22.0, _padTop = 8.0;
  static const _padRight = 10.0;

  /// Axis ranges: from a round step below the data up to 100%.
  (double, double) _range(Iterable<double> v, double step) {
    final lo = v.reduce(math.min);
    return ((lo / step).floor() * step, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      for (final p in curve.points)
        if (p.selectiveAccuracy != null) (p.coverage, p.selectiveAccuracy!),
    ];
    if (pts.length < 2) return;
    final (x0, x1) = _range(pts.map((p) => p.$1), 0.1);
    final (y0, y1) = _range(pts.map((p) => p.$2), 0.01);
    final plot = Rect.fromLTRB(
      _padLeft,
      _padTop,
      size.width - _padRight,
      size.height - _padBottom,
    );
    Offset at(double x, double y) => Offset(
      plot.left + (x - x0) / (x1 - x0) * plot.width,
      plot.bottom - (y - y0) / (y1 - y0) * plot.height,
    );

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    void label(String s, Offset o, {bool right = false, bool top = false}) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(right ? o.dx - tp.width : o.dx - tp.width / 2, o.dy) -
            (top ? Offset(0, tp.height / 2) : Offset.zero),
      );
    }

    // Grid lines on round values (every 10% across, every 1% up), with
    // at most about six labels per axis.
    void ticks(double lo, double hi, double step, bool vertical) {
      final n = ((hi - lo) / step).round();
      final every = (n / 5).ceil().clamp(1, n == 0 ? 1 : n);
      for (var i = 0; i <= n; i += every) {
        final v = lo + step * i;
        if (vertical) {
          final px = at(v, y0).dx;
          canvas.drawLine(
            Offset(px, plot.top),
            Offset(px, plot.bottom),
            gridPaint,
          );
          label(percent(v), Offset(px, plot.bottom + 4));
        } else {
          final py = at(x0, v).dy;
          canvas.drawLine(
            Offset(plot.left, py),
            Offset(plot.right, py),
            gridPaint,
          );
          label(percent(v), Offset(plot.left - 4, py), right: true, top: true);
        }
      }
    }

    ticks(x0, x1, 0.1, true);
    ticks(y0, y1, 0.01, false);

    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = at(pts[i].$1, pts[i].$2);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    Offset? pos(RiskCoveragePoint p) => p.selectiveAccuracy == null
        ? null
        : at(p.coverage, p.selectiveAccuracy!);

    // Shipped threshold: dashed guide and an open ring.
    if (pos(curve.shipped) case final s?) {
      final dash = Paint()
        ..color = shippedColor
        ..strokeWidth = 1.5;
      for (var y = plot.top; y < plot.bottom; y += 8) {
        canvas.drawLine(
          Offset(s.dx, y),
          Offset(s.dx, math.min(y + 4, plot.bottom)),
          dash,
        );
      }
      canvas.drawCircle(
        s,
        8,
        Paint()
          ..color = shippedColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    // The chosen threshold: a filled dot.
    if (pos(curve.points[selected]) case final c?) {
      canvas.drawCircle(c, 6, Paint()..color = marker);
      canvas.drawCircle(
        c,
        6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(RiskCoveragePainter old) =>
      old.selected != selected ||
      old.curve != curve ||
      old.line != line ||
      old.labelStyle != labelStyle;
}

/// The threshold slider with the coverage/accuracy chart and read-outs.
class RiskCoverageExplorer extends StatefulWidget {
  const RiskCoverageExplorer({super.key, required this.curve});

  final RiskCoverageCurve curve;

  @override
  State<RiskCoverageExplorer> createState() => _RiskCoverageExplorerState();
}

class _RiskCoverageExplorerState extends State<RiskCoverageExplorer> {
  late int _i = widget.curve.shippedIndex;

  @override
  void didUpdateWidget(RiskCoverageExplorer old) {
    super.didUpdateWidget(old);
    if (old.curve != widget.curve) _i = widget.curve.shippedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tk = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final curve = widget.curve;
    final p = curve.points[_i];
    final locale = Localizations.localeOf(context).toLanguageTag();
    final count = NumberFormat.decimalPattern(locale);
    String pct(double v) => formatPercent(context, v);
    final acc = p.selectiveAccuracy == null ? '–' : pct(p.selectiveAccuracy!);
    final isShipped = _i == curve.shippedIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: l.howChartSemantics(pct(p.threshold), pct(p.coverage), acc),
          image: true,
          excludeSemantics: true,
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('risk-coverage-chart'),
              painter: RiskCoveragePainter(
                curve: curve,
                selected: _i,
                line: tk.hematoxylin,
                grid: tk.hairline,
                marker: tk.signal,
                shippedColor: tk.textPrimary,
                labelStyle: tt.labelSmall!.copyWith(color: tk.textMuted),
                percent: (v) => NumberFormat.percentPattern(locale).format(v),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _Legend(
              color: tk.hematoxylin,
              text: '${l.howAxisCoverage} → ${l.howAxisAccuracy} ↑',
              line: true,
            ),
            _Legend(color: tk.textPrimary, text: l.howShipped, ring: true),
          ],
        ),
        const SizedBox(height: 8),
        Slider(
          key: const Key('threshold-slider'),
          value: _i.toDouble(),
          min: 0,
          max: (curve.points.length - 1).toDouble(),
          divisions: curve.points.length - 1,
          label: pct(p.threshold),
          semanticFormatterCallback: (_) =>
              '${l.howThresholdLabel} ${pct(p.threshold)}',
          onChanged: (v) => setState(() => _i = v.round()),
        ),
        _Readout(
          label: l.howThresholdLabel,
          value: isShipped
              ? '${pct(p.threshold)} · ${l.howShipped}'
              : pct(p.threshold),
          valueKey: const Key('readout-threshold'),
        ),
        _Readout(
          label: l.howCoverage,
          value: l.howCoverageValue(
            pct(p.coverage),
            count.format(p.answered),
            count.format(curve.testTiles),
          ),
          valueKey: const Key('readout-coverage'),
        ),
        _Readout(
          label: l.howSelectiveAccuracy,
          value: acc,
          valueKey: const Key('readout-accuracy'),
        ),
        if (!isShipped)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('reset-threshold'),
              onPressed: () => setState(() => _i = curve.shippedIndex),
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l.howResetShipped),
            ),
          ),
      ],
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.label,
    required this.value,
    required this.valueKey,
  });
  final String label, value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Wrap(
        spacing: 8,
        children: [
          Text(label, style: tt.labelLarge),
          Text(
            value,
            key: valueKey,
            style: tt.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.text,
    this.line = false,
    this.ring = false,
  });
  final Color color;
  final String text;
  final bool line, ring;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: line ? 18 : 12,
        height: line ? 3 : 12,
        decoration: BoxDecoration(
          color: line ? color : null,
          shape: ring ? BoxShape.circle : BoxShape.rectangle,
          border: ring ? Border.all(color: color, width: 2) : null,
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.labelSmall),
      ),
    ],
  );
}
