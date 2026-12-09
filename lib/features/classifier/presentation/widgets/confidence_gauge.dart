import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'formatters.dart';

/// A 270° ring: how confident the model is, with a tick at the abstain
/// threshold. Below the tick the app abstains.
class ConfidenceGauge extends StatelessWidget {
  const ConfidenceGauge({
    super.key,
    required this.value,
    required this.threshold,
    required this.color,
    this.size = 112,
    this.duration = const Duration(milliseconds: 700),
  });

  final double value, threshold;
  final Color color;
  final double size;

  /// How long the ring takes to reach a new value (zero: no animation).
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      label:
          '${context.l10n.gaugeLabel} ${formatPercent(context, value)}, '
          '${context.l10n.thresholdMarker} ${formatPercent(context, threshold)}',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _GaugePainter(
              value: v,
              threshold: threshold,
              color: color,
              track: cs.onSurface.withValues(alpha: 0.12),
              tick: cs.onSurface,
            ),
            child: Padding(
              padding: EdgeInsets.all(size * 0.16),
              // Large text sizes shrink to fit inside the ring.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatPercent(context, v),
                      style: tt.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(context.l10n.gaugeLabel, style: tt.labelSmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.value,
    required this.threshold,
    required this.color,
    required this.track,
    required this.tick,
  });

  final double value, threshold;
  final Color color, track, tick;

  static const _start = math.pi * 0.75; // bottom left
  static const _sweep = math.pi * 1.5; // 270°

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.09;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2 + 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _start, _sweep, false, base..color = track);
    if (value > 0) {
      canvas.drawArc(
        arcRect,
        _start,
        _sweep * value,
        false,
        base..color = color,
      );
    }
    // Threshold tick, drawn across the ring.
    final a = _start + _sweep * threshold.clamp(0, 1);
    final c = rect.center;
    final r = arcRect.width / 2;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c + dir * (r - stroke * 0.9),
      c + dir * (r + stroke * 0.9),
      Paint()
        ..color = tick
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter o) =>
      o.value != value ||
      o.threshold != threshold ||
      o.color != color ||
      o.track != track;
}
