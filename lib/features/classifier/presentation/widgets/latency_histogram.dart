import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

import 'formatters.dart';

/// Overlaid histograms of run times, one translucent colour per series, on a
/// shared millisecond axis (time grows left to right in both languages, like
/// any number line).
class LatencyHistogram extends StatelessWidget {
  const LatencyHistogram({
    super.key,
    required this.series,
    required this.colors,
    required this.semanticLabel,
    this.bins = 24,
    this.height = 140,
  });

  /// Run times per series, in milliseconds.
  final List<List<double>> series;
  final List<Color> colors;
  final String semanticLabel;
  final int bins;
  final double height;

  @override
  Widget build(BuildContext context) {
    final all = [for (final s in series) ...s];
    if (all.isEmpty) return SizedBox(height: height);
    final lo = all.reduce(math.min), hi = all.reduce(math.max);
    final style = Theme.of(context).textTheme.labelSmall;
    String fmt(double ms) =>
        formatMs(context, Duration(microseconds: (ms * 1000).round()));
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: HistogramPainter(
                  series: series,
                  colors: colors,
                  lo: lo,
                  hi: hi,
                  bins: bins,
                  axis: AppTokens.of(context).hairline,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(fmt(lo), style: style),
                const Spacer(),
                Text(fmt(hi), style: style),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HistogramPainter extends CustomPainter {
  HistogramPainter({
    required this.series,
    required this.colors,
    required this.lo,
    required this.hi,
    required this.bins,
    required this.axis,
  });

  final List<List<double>> series;
  final List<Color> colors;
  final double lo, hi;
  final int bins;
  final Color axis;

  /// Counts per bin for [values] over [lo]..[hi]; the top edge is inclusive.
  static List<int> histogram(List<double> values, double lo, double hi, int n) {
    final counts = List<int>.filled(n, 0);
    final span = hi - lo;
    for (final v in values) {
      final i = span <= 0 ? 0 : ((v - lo) / span * n).floor().clamp(0, n - 1);
      counts[i]++;
    }
    return counts;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final hists = [for (final s in series) histogram(s, lo, hi, bins)];
    final peak = hists.expand((h) => h).fold<int>(1, math.max);
    final w = size.width / bins;
    for (var k = 0; k < hists.length; k++) {
      final paint = Paint()..color = colors[k].withValues(alpha: 0.55);
      for (var i = 0; i < bins; i++) {
        final h = hists[k][i] / peak * size.height;
        if (h <= 0) continue;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(i * w + 1, size.height - h, w - 2, h),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          paint,
        );
      }
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = axis
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(HistogramPainter old) =>
      old.series != series || old.lo != lo || old.hi != hi;
}
