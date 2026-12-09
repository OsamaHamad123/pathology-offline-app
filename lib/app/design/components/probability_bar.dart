import 'package:flutter/material.dart';

import '../layout.dart';
import '../motion.dart';
import '../tokens.dart';
import '../type.dart';
import 'class_swatch.dart';

/// One class's share of a [ProbabilityBar].
class ProbabilitySegment {
  const ProbabilitySegment({
    required this.value,
    required this.color,
    required this.label,
    required this.valueText,
  });

  final double value;
  final Color color;
  final String label;

  /// Formatted value for screen readers ("45.0%").
  final String valueText;
}

/// All class probabilities as one segmented bar, highest first from the
/// start edge, in class colours, with the threshold as an eosin tick. If
/// the first segment reaches past the tick, the model answered.
class ProbabilityBar extends StatelessWidget {
  const ProbabilityBar({
    super.key,
    required this.segments,
    required this.threshold,
    required this.thresholdLabel,
    this.otherLabel = 'other',
    this.animate = true,
  });

  /// In ranking order, highest first. Values below 1% merge into "other".
  final List<ProbabilitySegment> segments;
  final double threshold;

  /// Read after the segments ("threshold 89.8%").
  final String thresholdLabel;
  final String otherLabel;

  /// Grow on first show (off in live mode and under reduced motion).
  final bool animate;

  static const _height = 8.0;
  static const _tick = 16.0;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final main = [
      for (final s in segments)
        if (s.value >= 0.01) s,
    ];
    final other = segments
        .where((s) => s.value < 0.01)
        .fold<double>(0, (a, s) => a + s.value);
    final semantics = [
      for (final s in main) '${s.label} ${s.valueText}',
      if (other > 0) otherLabel,
    ].join(', ');
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final duration = animate
        ? AppMotion.d(context, AppMotion.deliberate)
        : Duration.zero;
    return Semantics(
      label: '$semantics; $thresholdLabel',
      excludeSemantics: true,
      child: SizedBox(
        height: _tick,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: duration == Duration.zero ? 1 : 0, end: 1),
          duration: duration,
          curve: AppMotion.enter,
          builder: (context, grow, _) => CustomPaint(
            painter: _BarPainter(
              values: [for (final s in main) s.value * grow],
              colors: [for (final s in main) s.color],
              other: other * grow,
              otherColor: ViewerColors.grabber,
              track: t.hairline,
              threshold: threshold,
              tick: t.signal,
              rtl: rtl,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.values,
    required this.colors,
    required this.other,
    required this.otherColor,
    required this.track,
    required this.threshold,
    required this.tick,
    required this.rtl,
  });

  final List<double> values;
  final List<Color> colors;
  final double other;
  final Color otherColor, track, tick;
  final double threshold;
  final bool rtl;

  static const _gap = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const h = ProbabilityBar._height;
    final top = (size.height - h) / 2;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, top, w, h),
      const Radius.circular(AppRadius.xs),
    );
    canvas.save();
    canvas.clipRRect(bar);
    canvas.drawRRect(bar, Paint()..color = track);
    var x = 0.0;
    void seg(double v, Color c) {
      final len = v * w;
      if (len <= 0) return;
      // A hairline gap after each segment, inside its own width.
      final visible = len > _gap * 2 ? len - _gap : len;
      final left = rtl ? w - x - visible : x;
      canvas.drawRect(Rect.fromLTWH(left, top, visible, h), Paint()..color = c);
      x += len;
    }

    for (var i = 0; i < values.length; i++) {
      seg(values[i], colors[i]);
    }
    seg(other, otherColor);
    canvas.restore();
    final tx = (rtl ? 1 - threshold : threshold).clamp(0.0, 1.0) * w;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(tx - 1, 0, 2, size.height),
        const Radius.circular(1),
      ),
      Paint()..color = tick,
    );
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.values != values ||
      o.other != other ||
      o.threshold != threshold ||
      o.track != track ||
      o.rtl != rtl;
}

/// One line under a [ProbabilityBar]: swatch, class name, value.
class ProbabilityRow extends StatelessWidget {
  const ProbabilityRow({
    super.key,
    required this.color,
    required this.label,
    required this.valueText,
    this.top = false,
  });

  final Color color;
  final String label;
  final String valueText;

  /// The highest class: name in semibold.
  final bool top;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    return Semantics(
      label: '$label: $valueText',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.x1 + 2),
        child: Row(
          children: [
            ClassSwatch(color: color, size: 10, square: true),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Text(
                label,
                style: tt.bodyLarge?.copyWith(
                  fontWeight: top ? FontWeight.w600 : FontWeight.w400,
                  color: top ? t.textPrimary : t.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            Text(
              valueText,
              textDirection: TextDirection.ltr,
              style: AppType.monoBody.copyWith(
                color: top ? t.textPrimary : t.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
