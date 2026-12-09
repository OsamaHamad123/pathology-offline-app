import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/class_activation_map.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../../../app/design/design.dart';
import 'tile_image.dart';

/// A tile with its class activation map for [classIndex] drawn on top.
/// The 8×8 map is bilinearly upsampled and coloured with a perceptually
/// ordered ramp; weak areas stay transparent so the tissue shows through.
class CamTile extends StatelessWidget {
  const CamTile({
    super.key,
    required this.tile,
    required this.cam,
    required this.classIndex,
    required this.showMap,
    this.size = 220,
    this.radius = AppRadius.lg,
    this.semanticLabel,
  });

  final RgbTile tile;
  final ClassActivationMap? cam;
  final int classIndex;
  final bool showMap;
  final double size;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cam = this.cam;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              TileImage(tile: tile, size: size, radius: 0),
              if (cam != null)
                AnimatedOpacity(
                  opacity: showMap ? 1 : 0,
                  duration: AppMotion.d(context, AppMotion.base),
                  child: CustomPaint(
                    painter: CamPainter(cam.normalised(classIndex), cam.size),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints a normalised [n]×[n] map (values 0..1) over the whole canvas.
class CamPainter extends CustomPainter {
  CamPainter(this.values, this.n);

  final List<double> values;
  final int n;

  static const _sub = 6; // sub-cells per map cell, for a smooth look

  @override
  void paint(Canvas canvas, Size size) {
    final steps = n * _sub;
    final w = size.width / steps, h = size.height / steps;
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < steps; i++) {
      for (var j = 0; j < steps; j++) {
        final v = camSample(values, n, (i + 0.5) / _sub, (j + 0.5) / _sub);
        // Weak areas fade out, so the strongest evidence stands out.
        if (v < 0.15) continue;
        paint.color = heatColor(v).withValues(alpha: heatAlpha(v));
        // Exact shared edges: overlapping translucent squares would draw
        // darker seams.
        canvas.drawRect(
          Rect.fromLTRB(j * w, i * h, (j + 1) * w, (i + 1) * h),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CamPainter old) => old.values != values || old.n != n;
}

/// Bilinear sample of a normalised [n]×[n] map at continuous map coordinates
/// (row [r], column [c]; cell centres at i + 0.5).
double camSample(List<double> values, int n, double r, double c) {
  final y = (r - 0.5).clamp(0.0, n - 1.0);
  final x = (c - 0.5).clamp(0.0, n - 1.0);
  final y0 = y.floor(), x0 = x.floor();
  final y1 = math.min(y0 + 1, n - 1), x1 = math.min(x0 + 1, n - 1);
  final fy = y - y0, fx = x - x0;
  double v(int yy, int xx) => values[yy * n + xx];
  return v(y0, x0) * (1 - fy) * (1 - fx) +
      v(y0, x1) * (1 - fy) * fx +
      v(y1, x0) * fy * (1 - fx) +
      v(y1, x1) * fy * fx;
}

/// Blue -> teal -> green -> yellow (viridis-like). None of these colours
/// occur in H&E (pink and purple), so the map stays readable on tissue.
Color heatColor(double v) {
  const stops = [
    Color(0xFF3B528B),
    Color(0xFF21918C),
    Color(0xFF5EC962),
    Color(0xFFFDE725),
  ];
  final t = v.clamp(0.0, 1.0) * (stops.length - 1);
  final i = t.floor().clamp(0, stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], t - i)!;
}

/// Weak evidence is see-through, strong evidence nearly opaque.
double heatAlpha(double v) => v < 0.15 ? 0 : 0.2 + 0.6 * v;

/// A small legend: weak -> strong.
class HeatLegend extends StatelessWidget {
  const HeatLegend({super.key, required this.weak, required this.strong});
  final String weak, strong;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return Row(
      children: [
        Text(weak, style: style),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              // Follows the reading direction, like the labels around it.
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  for (var i = 0; i <= 4; i++)
                    heatColor(i / 4).withValues(alpha: heatAlpha(i / 4)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(strong, style: style),
      ],
    );
  }
}
