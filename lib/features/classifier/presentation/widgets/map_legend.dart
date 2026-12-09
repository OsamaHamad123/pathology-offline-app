import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';
import 'class_colors.dart';
import 'formatters.dart';
import 'map_canvas.dart';

/// Legend of a tissue map: one entry per class present, then uncertain and
/// not tissue, each with its count and share of the area. Tapping a class
/// highlights its cells on the map.
class MapLegend extends StatelessWidget {
  const MapLegend({
    super.key,
    required this.classes,
    required this.counts,
    required this.uncertain,
    required this.total,
    this.notTissue = 0,
    this.highlight,
    this.onTap,
  });

  final List<String> classes;
  final Map<int, int> counts;
  final int uncertain;
  final int total;
  final int notTissue;
  final int? highlight;
  final void Function(int classIndex)? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    Widget item(Widget swatch, String label, int n, {int? c, Key? key}) {
      final on = c != null && highlight == c;
      final share = formatPercent(context, total == 0 ? 0 : n / total);
      final chip = AnimatedContainer(
        duration: AppMotion.d(context, AppMotion.fast),
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x3,
          vertical: AppSpace.x1 + 2,
        ),
        decoration: BoxDecoration(
          color: on ? t.ink : t.surface,
          border: Border.all(color: on ? t.ink : t.hairline),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            swatch,
            const SizedBox(width: AppSpace.x2),
            Flexible(
              child: Text(
                '$label · $n ($share)',
                style: tt.labelMedium?.copyWith(
                  color: on ? t.onInk : t.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
      if (c == null || onTap == null) {
        return KeyedSubtree(key: key, child: chip);
      }
      return Semantics(
        selected: on,
        button: true,
        child: InkWell(
          key: Key('legend-$c'),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () => onTap!(c),
          child: chip,
        ),
      );
    }

    return Wrap(
      key: const Key('map-legend'),
      spacing: AppSpace.x2,
      runSpacing: AppSpace.x2,
      children: [
        for (var c = 0; c < classes.length; c++)
          if ((counts[c] ?? 0) > 0)
            item(
              ClassSwatch(color: classColor(classes[c]), size: 12),
              className(context, classes[c]),
              counts[c]!,
              c: c,
            ),
        if (uncertain > 0)
          item(
            SizedBox.square(
              dimension: 12,
              child: CustomPaint(painter: HatchSwatch(t.uncertain)),
            ),
            context.l10n.uncertainShort,
            uncertain,
          ),
        if (notTissue > 0)
          item(
            const NotTissueSwatch(key: Key('legend-not-tissue')),
            context.l10n.mapNotTissue,
            notTissue,
          ),
      ],
    );
  }
}

/// The slate, crossed-out square used for "not tissue" on the map.
class NotTissueSwatch extends StatelessWidget {
  const NotTissueSwatch({super.key, this.size = 12});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: notTissueColor,
      borderRadius: BorderRadius.circular(2),
    ),
    child: Icon(Icons.close_rounded, size: size * 0.85, color: Colors.white),
  );
}

/// The hatched square used for "uncertain" on the map.
class HatchSwatch extends CustomPainter {
  HatchSwatch(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color,
    );
    for (var d = -size.height; d < size.width; d += 4) {
      canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(HatchSwatch o) => o.color != color;
}

/// Title row of a map sheet: the heading and a neutral status pill.
class MapSheetTitle extends StatelessWidget {
  const MapSheetTitle({super.key, required this.title, this.pill, this.sub});
  final String title;
  final Widget? pill;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: tt.titleLarge),
              ),
            ),
            if (pill != null) ...[const SizedBox(width: AppSpace.x2), pill!],
          ],
        ),
        if (sub != null) ...[
          const SizedBox(height: AppSpace.x1),
          Text(sub!, style: tt.bodySmall?.copyWith(color: t.textMuted)),
        ],
      ],
    );
  }
}
